import Foundation
import Security

/// Keeps the TV's pairing token in the macOS Keychain as a generic password
/// (service = `service`, account = `account`, data = token).
///
/// Calls can block while macOS asks the person to allow access (expected
/// after a rebuild, since the ad-hoc signature changes).
struct KeychainStore {
    struct Error: Swift.Error, Equatable {
        let status: OSStatus
    }

    static let defaultService = "com.carloseduardo.TVRemote"

    var service = KeychainStore.defaultService
    var account = "tv-token"

    /// Replaces any saved token with this one.
    func save(_ token: String) throws {
        try delete()
        let item: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrLabel as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: Data(token.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlocked,
        ]
        let status = SecItemAdd(item as CFDictionary, nil)
        guard status == errSecSuccess else { throw Error(status: status) }
    }

    /// The saved token, or `nil` when there is none.
    func read() throws -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecMatchLimit as String: kSecMatchLimitOne,
            kSecReturnData as String: true,
        ]
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data, let token = String(data: data, encoding: .utf8)
        else { throw Error(status: status == errSecSuccess ? errSecDecode : status) }
        return token
    }

    /// Removes the saved token; does nothing when there is none.
    func delete() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw Error(status: status) }
    }
}
