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


/// Portable synchronization envelope. A missing transaction is a deletion tombstone.
/// Revisions are random UUIDs, not clock timestamps. Ancestry establishes causality.
public struct SyncRecord: Codable, Hashable, Identifiable {
    public var id: UUID
    public var revision: String
    public var ancestors: [String]
    public var transaction: SpendTransaction?

    public init(id: UUID, revision: String = UUID().uuidString.lowercased(), ancestors: [String] = [], transaction: SpendTransaction?) {
        self.id = id
        self.revision = revision
        self.ancestors = ancestors
        self.transaction = transaction
    }

    // Preserve precise Decimal values while passing through JavaScript's numeric representation.
    // The web client retains this serialized payload unchanged until the record is edited.
    private enum CodingKeys: String, CodingKey { case id, revision, ancestors, transactionJSON }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        revision = try c.decode(String.self, forKey: .revision)
        ancestors = try c.decode([String].self, forKey: .ancestors)
        guard c.contains(.transactionJSON) else { throw SyncLedger.Failure.invalid }
        if let payload = try c.decodeIfPresent(String.self, forKey: .transactionJSON) {
            let json = JSONDecoder()
            json.dateDecodingStrategy = .iso8601
            transaction = try json.decode(SpendTransaction.self, from: Data(payload.utf8))
        } else { transaction = nil }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(revision, forKey: .revision)
        try c.encode(ancestors, forKey: .ancestors)
        if let transaction {
            let json = JSONEncoder()
            json.dateEncodingStrategy = .iso8601
            json.outputFormatting = [.sortedKeys]
            try c.encode(String(decoding: json.encode(transaction), as: UTF8.self), forKey: .transactionJSON)
        } else { try c.encodeNil(forKey: .transactionJSON) }
    }
}

public enum SyncConflictPolicy {
    case reject, keepLocal, keepIncoming
}

public struct SyncLedger: Codable, Hashable {
    public var format = "moneylens-sync-1"
    public var records: [SyncRecord] = []
    public var transactions: [SpendTransaction] { records.compactMap(\.transaction).sorted { $0.date > $1.date } }

    public enum Failure: LocalizedError {
        case invalid, conflict, limit
        public var errorDescription: String? {
            switch self {
            case .invalid: return "Invalid or unsupported synchronization data."
            case .conflict: return "Concurrent changes detected. Choose a conflict policy after reviewing the preview."
            case .limit: return "Synchronization history limit exceeded. No data was changed."
            }
        }
    }

    public static func bootstrap(_ transactions: [SpendTransaction]) -> SyncLedger {
        SyncLedger(records: transactions.map { SyncRecord(id: $0.id, transaction: $0) })
    }

    public func validated() throws -> SyncLedger {
        guard format == "moneylens-sync-1", records.count <= 100_000,
              Set(records.map(\.id)).count == records.count else { throw Failure.invalid }
        for row in records {
            guard UUID(uuidString: row.revision) != nil, row.revision == row.revision.lowercased(),
                  row.ancestors.count <= 2_000, Set(row.ancestors).count == row.ancestors.count,
                  !row.ancestors.contains(row.revision),
                  row.ancestors.allSatisfy({ UUID(uuidString: $0) != nil && $0 == $0.lowercased() }),
                  row.transaction == nil || row.transaction?.id == row.id else { throw Failure.invalid }
        }
        _ = try PortableBackup.merge(existing: [], incoming: transactions)
        return self
    }

    public static func decode(_ data: Data) throws -> SyncLedger {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(SyncLedger.self, from: data).validated()
    }

    public func encoded() throws -> Data {
        _ = try validated()
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(self)
    }

    /// Record local additions, edits and deletions, preserving unchanged revisions.
    public func updating(_ next: [SpendTransaction]) throws -> SyncLedger {
        guard Set(next.map(\.id)).count == next.count else { throw Failure.invalid }
        let rows = Dictionary(uniqueKeysWithValues: next.map { ($0.id, $0) })
        let prior = Dictionary(uniqueKeysWithValues: records.map { ($0.id, $0) })
        var result = records.map { old -> SyncRecord in
            let updated = rows[old.id]
            guard old.transaction != updated else { return old }
            return SyncRecord(id: old.id, ancestors: Array(Set(old.ancestors + [old.revision])).sorted(), transaction: updated)
        }
        result += next.filter { prior[$0.id] == nil }.map { SyncRecord(id: $0.id, transaction: $0) }
        return try SyncLedger(records: result).validated()
    }

    public func conflicts(with incoming: SyncLedger) throws -> [UUID] {
        _ = try validated()
        _ = try incoming.validated()
        let local = Dictionary(uniqueKeysWithValues: records.map { ($0.id, $0) })
        return try incoming.records.compactMap { remote in
            guard let current = local[remote.id] else { return nil }
            if current.revision == remote.revision {
                guard current.transaction == remote.transaction, Set(current.ancestors) == Set(remote.ancestors) else { throw Failure.invalid }
                return nil
            }
            let remoteNewer = remote.ancestors.contains(current.revision)
            let localNewer = current.ancestors.contains(remote.revision)
            guard !(remoteNewer && localNewer) else { throw Failure.invalid }
            return remoteNewer || localNewer ? nil : remote.id
        }
    }

    /// A resolution descends from both versions, so either old file becomes stale.
    public func merged(with incoming: SyncLedger, policy: SyncConflictPolicy = .reject) throws -> SyncLedger {
        let conflicts = Set(try conflicts(with: incoming))
        if !conflicts.isEmpty, case .reject = policy { throw Failure.conflict }
        var result = Dictionary(uniqueKeysWithValues: records.map { ($0.id, $0) })
        for remote in incoming.records {
            guard let local = result[remote.id] else { result[remote.id] = remote; continue }
            if conflicts.contains(remote.id) {
                let chosen: SpendTransaction?
                switch policy {
                case .keepLocal: chosen = local.transaction
                case .keepIncoming: chosen = remote.transaction
                case .reject: throw Failure.conflict
                }
                let history = Set(local.ancestors + remote.ancestors + [local.revision, remote.revision])
                result[remote.id] = SyncRecord(id: remote.id, ancestors: history.sorted(), transaction: chosen)
            } else if remote.ancestors.contains(local.revision) {
                guard Set(local.ancestors).isSubset(of: Set(remote.ancestors)) else { throw Failure.invalid }
                result[remote.id] = remote
            } else if local.ancestors.contains(remote.revision) {
                guard Set(remote.ancestors).isSubset(of: Set(local.ancestors)) else { throw Failure.invalid }
            }
        }
        return try SyncLedger(records: Array(result.values)).validated()
    }
}
