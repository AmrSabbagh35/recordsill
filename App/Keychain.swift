import Foundation
import Security

/// Stores the Spotify refresh token in the login keychain.
enum Keychain {
    private static let query: [CFString: Any] = [
        kSecClass: kSecClassGenericPassword,
        kSecAttrService: Identifiers.hostApp,
        kSecAttrAccount: "spotify-refresh-token",
    ]

    enum Answer {
        case token(String), missing
        /// The user said no, or the keychain is locked. The login is still there.
        case refused
    }

    static func load() -> Answer {
        var result: CFTypeRef?
        let request = query.merging([kSecReturnData: true]) { $1 }
        let status = SecItemCopyMatching(request as CFDictionary, &result)
        if status == errSecItemNotFound { return .missing }
        guard status == errSecSuccess, let data = result as? Data, let token = String(data: data, encoding: .utf8) else { return .refused }
        return .token(token)
    }

    @discardableResult
    static func save(_ token: String) -> Bool {
        let value = [kSecValueData: Data(token.utf8)] as CFDictionary
        let status = SecItemUpdate(query as CFDictionary, value)
        guard status == errSecItemNotFound else { return status == errSecSuccess }
        return SecItemAdd(query.merging([kSecValueData: Data(token.utf8)]) { $1 } as CFDictionary, nil) == errSecSuccess
    }

    static func delete() { SecItemDelete(query as CFDictionary) }
}
