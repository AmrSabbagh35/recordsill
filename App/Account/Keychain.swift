import Foundation
import Security

/// Somewhere safe to keep the login between runs of the app.
protocol TokenStore: Sendable {
    func load() -> SavedToken
    func save(_ token: String) -> Bool
    func delete()
}

enum SavedToken: Equatable {
    case token(String)
    case missing
    /// The user said no, or the keychain is locked. The login is still there.
    case refused
}

/// Stores the Spotify refresh token in the login keychain.
struct Keychain: TokenStore {
    var service = Identifiers.hostApp

    private var query: [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: "spotify-refresh-token",
        ]
    }

    func load() -> SavedToken {
        var result: CFTypeRef?
        let request = query.merging([kSecReturnData: true]) { $1 }
        let status = SecItemCopyMatching(request as CFDictionary, &result)
        if status == errSecItemNotFound { return .missing }
        guard status == errSecSuccess, let data = result as? Data, let token = String(data: data, encoding: .utf8) else {
            return .refused
        }
        return .token(token)
    }

    /// Replaces the item instead of updating it. macOS ties an item to the exact
    /// build that created it, and this app has no Apple certificate, so each
    /// version counts as a new app. An item it made itself opens without a prompt.
    func save(_ token: String) -> Bool {
        delete()
        let item = query.merging([kSecValueData: Data(token.utf8)]) { $1 }
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    /// `SecItemDelete` refuses items made by an earlier version of the app
    /// (errSecInvalidOwnerEdit), so this uses the older call, which does not.
    func delete() {
        var item: CFTypeRef?
        let request = query.merging([kSecReturnRef: true]) { $1 }
        guard SecItemCopyMatching(request as CFDictionary, &item) == errSecSuccess, let item else { return }
        SecKeychainItemDelete(item as! SecKeychainItem)
    }
}
