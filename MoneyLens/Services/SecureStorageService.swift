import CryptoKit
import Foundation
import Security

enum SecureStorageService {
    private static let keyTag = "com.moneylens.file-encryption-key".data(using: .utf8)!
    private static let header = "MLENC1".data(using: .utf8)!

    static func encrypt(_ plaintext: Data) throws -> Data {
        let key = try loadOrCreateKey()
        let sealed = try AES.GCM.seal(plaintext, using: key)
        guard let combined = sealed.combined else { throw SecureStorageError.encryptionFailed }
        return header + combined
    }

    static func decryptIfNeeded(_ data: Data) throws -> Data {
        guard data.starts(with: header) else {
            // Backward compatibility: treat older files as plaintext JSON.
            return data
        }

        let encrypted = data.dropFirst(header.count)
        let box = try AES.GCM.SealedBox(combined: encrypted)
        let key = try loadOrCreateKey()
        return try AES.GCM.open(box, using: key)
    }

    private static func loadOrCreateKey() throws -> SymmetricKey {
        if let existing = try readKeyData() {
            return SymmetricKey(data: existing)
        }

        let key = SymmetricKey(size: .bits256)
        let keyData = Data(key.withUnsafeBytes { Data($0) })
        try saveKeyData(keyData)
        return key
    }

    private static func readKeyData() throws -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: "moneylens-file-key",
            kSecAttrService as String: "MoneyLens",
            kSecAttrApplicationTag as String: keyTag,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = item as? Data else {
            throw SecureStorageError.keychainReadFailed(status)
        }
        return data
    }

    private static func saveKeyData(_ data: Data) throws {
        let attrs: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: "moneylens-file-key",
            kSecAttrService as String: "MoneyLens",
            kSecAttrApplicationTag as String: keyTag,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            kSecValueData as String: data
        ]

        let status = SecItemAdd(attrs as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw SecureStorageError.keychainWriteFailed(status)
        }
    }
}

enum SecureStorageError: LocalizedError {
    case encryptionFailed
    case keychainReadFailed(OSStatus)
    case keychainWriteFailed(OSStatus)

    var errorDescription: String? {
        switch self {
        case .encryptionFailed:
            return "Encryption failed."
        case .keychainReadFailed(let status):
            return "Keychain read failed (\(status))."
        case .keychainWriteFailed(let status):
            return "Keychain write failed (\(status))."
        }
    }
}

