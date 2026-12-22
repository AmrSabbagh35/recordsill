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

    /// Replaces the item instead of updating it. macOS ties an item to the exact
    /// build that created it, and this app has no Apple certificate, so each
    /// version counts as a new app. An item it made itself opens without a prompt.
    static func save(_ token: String) -> Bool {
        delete()
        return SecItemAdd(query.merging([kSecValueData: Data(token.utf8)]) { $1 } as CFDictionary, nil) == errSecSuccess
    }

    /// `SecItemDelete` refuses items made by an earlier version of the app
    /// (errSecInvalidOwnerEdit), so this uses the older call, which does not.
    static func delete() {
        var item: CFTypeRef?
        let request = query.merging([kSecReturnRef: true]) { $1 }
        guard SecItemCopyMatching(request as CFDictionary, &item) == errSecSuccess, let item else { return }
        SecKeychainItemDelete(item as! SecKeychainItem)
    }
}
