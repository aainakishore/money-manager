import Foundation
import CryptoKit
import CommonCrypto
import Security

/// Versioned portable transaction backup. The device Keychain key is NOT used.
public enum PortableBackup {
    private static let magic = Data("MLBK2".utf8)
    private static let saltSize = 16
    private static let rounds: UInt32 = 600_000
    private static let keySize = 32
    public static let maximumBytes = 50 * 1024 * 1024

    public enum Failure: LocalizedError {
        case weakPassword, invalidFormat, authentication, legacyNotAllowed
        case keyDerivation, randomFailure, oversized, invalidRecords, storage
        public var errorDescription: String? {
            switch self {
            case .weakPassword: return "Choose a passphrase of at least 12 characters."
            case .invalidFormat: return "Invalid or unsupported backup format."
            case .authentication: return "Incorrect passphrase or damaged backup."
            case .legacyNotAllowed: return "This is not a v2 encrypted backup. Enable legacy import only for a trusted old MoneyLens file."
            case .keyDerivation: return "Could not derive the backup key."
            case .randomFailure: return "Could not generate a secure random salt."
            case .oversized: return "Backup exceeds the 50 MB limit."
            case .invalidRecords: return "Backup contains invalid records or conflicting duplicate IDs."
            case .storage: return "Could not persist the restored transactions. Existing data was not replaced."
            }
        }
    }

    public static func isVersion2(_ data: Data) -> Bool { data.starts(with: magic) }

    public static func seal(_ plaintext: Data, passphrase: String) throws -> Data {
        guard passphrase.count >= 12, !passphrase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw Failure.weakPassword }
        guard plaintext.count <= maximumBytes - 49 else { throw Failure.oversized }
        var salt = Data(count: saltSize)
        let status = salt.withUnsafeMutableBytes { bytes in
            SecRandomCopyBytes(kSecRandomDefault, saltSize, bytes.baseAddress!)
        }
        guard status == errSecSuccess else { throw Failure.randomFailure }
        let header = magic + salt
        let key = try deriveKey(passphrase: passphrase, salt: salt)
        let box = try AES.GCM.seal(plaintext, using: key, authenticating: header)
        guard let combined = box.combined else { throw Failure.invalidFormat }
        return header + combined
    }

    public static func open(_ data: Data, passphrase: String, allowLegacy: Bool = false) throws -> Data {
        guard data.count <= maximumBytes else { throw Failure.oversized }
        guard isVersion2(data) else {
            guard allowLegacy else { throw Failure.legacyNotAllowed }
            // Historical export used repeating-key XOR, or plaintext for an empty passphrase.
            // Read-only migration. Never create a legacy backup.
            let key = Array(passphrase.utf8)
            guard !key.isEmpty else { return data }
            return Data(data.enumerated().map { index, byte in byte ^ key[index % key.count] })
        }
        let headerSize = magic.count + saltSize
        guard data.count >= headerSize + 28 else { throw Failure.invalidFormat }
        let header = Data(data.prefix(headerSize))
        let salt = Data(header.suffix(saltSize))
        let key = try deriveKey(passphrase: passphrase, salt: salt)
        do {
            let box = try AES.GCM.SealedBox(combined: Data(data.dropFirst(headerSize)))
            return try AES.GCM.open(box, using: key, authenticating: header)
        } catch { throw Failure.authentication }
    }

    private static func deriveKey(passphrase: String, salt: Data) throws -> SymmetricKey {
        let passwordLength = passphrase.utf8.count
        var derived = [UInt8](repeating: 0, count: keySize)
        let status = passphrase.withCString { password in
            salt.withUnsafeBytes { saltBuffer in
                derived.withUnsafeMutableBufferPointer { output in
                    CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2), password, passwordLength,
                        saltBuffer.bindMemory(to: UInt8.self).baseAddress, salt.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), rounds,
                        output.baseAddress, keySize
                    )
                }
            }
        }
        guard status == kCCSuccess else { throw Failure.keyDerivation }
        defer { for index in derived.indices { derived[index] = 0 } }
        return SymmetricKey(data: Data(derived))
    }

    /// Validate before preview or restore. Identity, never similarity, controls merges.
    public static func decodeTransactions(_ plaintext: Data) throws -> [SpendTransaction] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let rows = try decoder.decode([SpendTransaction].self, from: plaintext)
        return try uniqueValidated(rows)
    }

    public static func merge(existing: [SpendTransaction], incoming: [SpendTransaction]) throws -> [SpendTransaction] {
        let incoming = try uniqueValidated(incoming)
        // Preserve current copies of same-ID transactions (including locally corrected edits).
        var seen = Set(existing.map(\.id))
        var result = existing
        for row in incoming where seen.insert(row.id).inserted { result.append(row) }
        return result.sorted { $0.date > $1.date }
    }

    private static func uniqueValidated(_ rows: [SpendTransaction]) throws -> [SpendTransaction] {
        var seen: [UUID: SpendTransaction] = [:]
        var result: [SpendTransaction] = []
        for row in rows {
            guard !row.amount.isNaN, row.amount >= 0,
                  !row.merchant.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  row.currencyCode.count == 3,
                  row.date.timeIntervalSinceReferenceDate.isFinite,
                  row.confidence.isFinite,
                  row.items.allSatisfy({ $0.quantity > 0 && !$0.unitPrice.isNaN && $0.unitPrice >= 0 }),
                  Set(row.items.map(\.id)).count == row.items.count else { throw Failure.invalidRecords }
            if let previous = seen[row.id] {
                guard previous == row else { throw Failure.invalidRecords }
            } else {
                seen[row.id] = row
                result.append(row)
            }
        }
        return result
    }
}
