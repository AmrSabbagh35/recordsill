import CryptoKit
import Foundation

/// Login uses PKCE, the OAuth flow for apps that cannot keep a client secret.
extension SpotifyAPI {
    static let redirectURI = "spotifywidget://callback"
    private static let libraryScopes = ["user-library-read"]
    /// Needed for likes, playlists, recently played, the queue and top lists.
    static let extraScopes = [
        "user-library-modify", "playlist-read-private", "user-read-recently-played",
        "user-read-currently-playing", "user-read-playback-state", "user-top-read",
    ]
    /// Needed only to add songs to playlists.
    static let playlistScopes = ["playlist-modify-private", "playlist-modify-public"]

    struct Tokens: Decodable {
        let accessToken: String
        let refreshToken: String?
        let expiresIn: Double
        let scope: String?
    }

    static func randomString() -> String {
        Data((0..<48).map { _ in UInt8.random(in: .min ... .max) }).base64URL
    }

    static func authorizeURL(clientID: String, verifier: String, state: String) -> URL {
        var parts = URLComponents(string: "https://accounts.spotify.com/authorize")!
        parts.queryItems = [
            "client_id": clientID,
            "response_type": "code",
            "redirect_uri": redirectURI,
            "scope": (libraryScopes + extraScopes + playlistScopes).joined(separator: " "),
            "state": state,
            "code_challenge_method": "S256",
            "code_challenge": Data(SHA256.hash(data: Data(verifier.utf8))).base64URL,
        ].map(URLQueryItem.init)
        return parts.url!
    }

    func tokens(clientID: String, code: String, verifier: String) async throws -> Tokens {
        try await requestTokens([
            "grant_type": "authorization_code", "code": code, "redirect_uri": Self.redirectURI,
            "client_id": clientID, "code_verifier": verifier,
        ])
    }

    func tokens(clientID: String, refreshToken: String) async throws -> Tokens {
        try await requestTokens(["grant_type": "refresh_token", "refresh_token": refreshToken, "client_id": clientID])
    }

    private func requestTokens(_ fields: [String: String]) async throws -> Tokens {
        var request = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        let body = fields.map { "\($0)=\($1.addingPercentEncoding(withAllowedCharacters: allowed)!)" }.joined(separator: "&")
        request.httpBody = Data(body.utf8)
        return try await decoded(from: request)
    }
}

extension Data {
    fileprivate var base64URL: String {
        base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
