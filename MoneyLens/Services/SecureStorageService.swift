import CryptoKit
import Foundation
import Security

enum SecureStorageService {
    private static let header = Data("MLENC1".utf8)

    // Generic password items are identified by service and account.
    // kSecAttrApplicationTag belongs to key items, not generic passwords.
    private static var identity: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: "moneylens-file-key",
            kSecAttrService as String: "MoneyLens"
        ]
    }

    static func encrypt(_ plaintext: Data) throws -> Data {
        let key = try loadOrCreateKey()
        let sealed = try AES.GCM.seal(plaintext, using: key)
        guard let combined = sealed.combined else { throw SecureStorageError.encryptionFailed }
        return header + combined
    }

    static func decryptIfNeeded(_ data: Data) throws -> Data {
        guard data.starts(with: header) else { return data }
        // Never generate a replacement key when opening existing encrypted data.
        guard let existing = try readKeyData() else { throw SecureStorageError.missingKey }
        let box = try AES.GCM.SealedBox(combined: Data(data.dropFirst(header.count)))
        return try AES.GCM.open(box, using: SymmetricKey(data: existing))
    }

    private static func loadOrCreateKey() throws -> SymmetricKey {
        if let existing = try readKeyData() { return SymmetricKey(data: existing) }
        let key = SymmetricKey(size: .bits256)
        let data = key.withUnsafeBytes { Data($0) }
        var attrs = identity
        attrs[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        attrs[kSecValueData as String] = data
        let status = SecItemAdd(attrs as CFDictionary, nil)
        if status == errSecDuplicateItem {
            // Another caller may have created the key. Never replace it.
            guard let existing = try readKeyData() else { throw SecureStorageError.keychainWriteFailed(status) }
            return SymmetricKey(data: existing)
        }
        guard status == errSecSuccess else { throw SecureStorageError.keychainWriteFailed(status) }
        return key
    }

    private static func readKeyData() throws -> Data? {
        var query = identity
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw SecureStorageError.keychainReadFailed(status) }
        guard let data = item as? Data, data.count == 32 else { throw SecureStorageError.invalidKey }
        return data
    }
}

enum SecureStorageError: LocalizedError {
    case encryptionFailed, missingKey, invalidKey
    case keychainReadFailed(OSStatus)
    case keychainWriteFailed(OSStatus)

    var errorDescription: String? {
        switch self {
        case .encryptionFailed: return "Encryption failed."
        case .missingKey: return "The existing encrypted file's Keychain key is missing. Do not delete or reset the app."
        case .invalidKey: return "The existing Keychain key has an invalid size. It was not replaced."
        case .keychainReadFailed(let status): return "Keychain read failed (\(status))."
        case .keychainWriteFailed(let status): return "Keychain write failed (\(status))."
        }
    }
}
