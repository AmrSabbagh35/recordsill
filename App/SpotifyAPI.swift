import CryptoKit
import Foundation

/// The few Spotify Web API calls this app needs. Login uses PKCE, the OAuth
/// flow for apps that cannot keep a client secret.
enum SpotifyAPI {
    static let redirectURI = "spotifywidget://callback"
    private static let libraryScopes = ["user-library-read"]
    /// Needed for likes, playlists, recently played, the queue and top lists.
    static let extraScopes = ["user-library-modify", "playlist-read-private", "user-read-recently-played",
                              "user-read-currently-playing", "user-read-playback-state", "user-top-read"]
    /// Needed only to add songs to playlists.
    static let playlistScopes = ["playlist-modify-private", "playlist-modify-public"]

    enum Failure: LocalizedError {
        case loginExpired
        case keychainRefused
        case http(Int, String?)

        var errorDescription: String? {
            switch self {
            case .loginExpired: "Spotify login expired. Connect again."
            case .keychainRefused: "macOS did not allow access to your saved Spotify login. Reopen this app and choose Always Allow."
            case .http(403, let message): "Spotify refused access: \(message ?? "check Premium and the app's user list")."
            case .http(429, _): "Spotify asked us to slow down. Trying again later."
            case .http(let code, let message): "Spotify error \(code)\(message.map { ": \($0)" } ?? "")."
            }
        }
    }

    struct Tokens: Decodable {
        let access_token: String
        let refresh_token: String?
        let expires_in: Double
        let scope: String?
    }

    // MARK: Login

    static func randomString() -> String {
        Data((0..<48).map { _ in UInt8.random(in: .min ... .max) }).base64URL
    }

    static func authorizeURL(clientID: String, verifier: String, state: String) -> URL {
        var parts = URLComponents(string: "https://accounts.spotify.com/authorize")!
        parts.queryItems = [
            "client_id": clientID, "response_type": "code", "redirect_uri": redirectURI,
            "scope": (libraryScopes + extraScopes + playlistScopes).joined(separator: " "), "state": state, "code_challenge_method": "S256",
            "code_challenge": Data(SHA256.hash(data: Data(verifier.utf8))).base64URL,
        ].map(URLQueryItem.init)
        return parts.url!
    }

    static func tokens(clientID: String, code: String, verifier: String) async throws -> Tokens {
        try await requestTokens(["grant_type": "authorization_code", "code": code, "redirect_uri": redirectURI,
                                 "client_id": clientID, "code_verifier": verifier])
    }

    static func tokens(clientID: String, refreshToken: String) async throws -> Tokens {
        try await requestTokens(["grant_type": "refresh_token", "refresh_token": refreshToken, "client_id": clientID])
    }

    private static func requestTokens(_ fields: [String: String]) async throws -> Tokens {
        var request = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        request.httpBody = Data(fields.map { "\($0)=\($1.addingPercentEncoding(withAllowedCharacters: allowed)!)" }
            .joined(separator: "&").utf8)
        return try await send(request)
    }

    // MARK: Library

    static func savedAlbums(limit: Int = Library.albumCount, token: String) async throws -> [RemoteItem] {
        struct Entry: Decodable { let album: RemoteItem? }
        let page: Page<Entry> = try await get("me/albums?limit=\(limit)", token: token)
        return page.items.compactMap(\.album)
    }

    static func likedTracks(limit: Int = Library.trackCount, token: String) async throws -> [RemoteItem] {
        struct Entry: Decodable { let track: RemoteItem? }
        let page: Page<Entry> = try await get("me/tracks?limit=\(limit)", token: token)
        return page.items.compactMap(\.track)
    }

    // MARK: Collections

    static func playlists(token: String) async throws -> [RemoteItem] {
        let page: Page<RemoteItem?> = try await get("me/playlists?limit=50", token: token)
        return page.items.compactMap { $0 }
    }

    struct Play { let album: RemoteItem; let date: Date }

    /// The last 50 songs played on any device, newest first.
    static func recentPlays(token: String) async throws -> [Play] {
        struct Track: Decodable { let album: RemoteItem? }
        struct Entry: Decodable { let track: Track?; let played_at: String }
        let page: Page<Entry> = try await get("me/player/recently-played?limit=50", token: token)
        let precise = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
        return page.items.compactMap { entry in
            guard let album = entry.track?.album,
                  let date = (try? precise.parse(entry.played_at)) ?? (try? Date.ISO8601FormatStyle().parse(entry.played_at)) else { return nil }
            return Play(album: album, date: date)
        }
    }

    static func userID(token: String) async throws -> String {
        struct User: Decodable { let id: String }
        let user: User = try await get("me", token: token)
        return user.id
    }

    /// What the current song is playing from.
    static func context(token: String) async throws -> String? {
        struct Context: Decodable { let uri: String }
        struct Player: Decodable { let context: Context? }
        let body = try await data(for: request("me/player/currently-playing", token: token))
        // Nothing playing is an empty answer rather than an error.
        return body.isEmpty ? nil : try JSONDecoder().decode(Player.self, from: body).context?.uri
    }

    static func add(_ uri: String, toPlaylist playlist: String, token: String) async throws {
        guard let id = id(in: playlist, type: "playlist") else { return }
        var request = request("playlists/\(id)/items", token: token)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["uris": [uri]])
        _ = try await data(for: request)
    }

    // MARK: Search

    static func search(_ text: String, token: String) async throws -> [RemoteItem] {
        struct Results: Decodable { let tracks: Page<RemoteItem?>?; let albums: Page<RemoteItem?>? }
        let results: Results = try await get("search?q=\(escaped(text))&type=track,album&limit=6", token: token)
        return ((results.tracks?.items ?? []) + (results.albums?.items ?? [])).compactMap { $0 }
    }

    static func top(_ kind: String, token: String) async throws -> [RemoteItem] {
        let page: Page<RemoteItem> = try await get("me/top/\(kind)?time_range=short_term&limit=\(Collections.count)", token: token)
        return page.items
    }

    static func queue(token: String) async throws -> [RemoteItem] {
        struct Queue: Decodable { let queue: [RemoteItem] }
        let result: Queue = try await get("me/player/queue", token: token)
        return Array(result.queue.prefix(Collections.count))
    }

    // MARK: Likes

    static func isLiked(_ uri: String, token: String) async throws -> Bool {
        let result: [Bool] = try await get("me/library/contains?uris=\(escaped(uri))", token: token)
        return result.first ?? false
    }

    static func setLiked(_ liked: Bool, _ uri: String, token: String) async throws {
        var request = request("me/library?uris=\(escaped(uri))", token: token)
        request.httpMethod = liked ? "PUT" : "DELETE"
        _ = try await data(for: request)
    }

    private static func escaped(_ text: String) -> String {
        text.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
    }

    // MARK: Album of the current song

    static func album(ofTrack uri: String, token: String) async throws -> Album? {
        struct TrackDetails: Decodable {
            struct Album: Decodable { let uri: String; let name: String; let artists: [RemoteItem.Artist]? }
            let album: Album
        }
        struct Entry: Decodable { let uri: String; let name: String; let duration_ms: Double }
        struct AlbumPage: Decodable { let items: [Entry]; let next: String? }

        // Podcasts and local files have no album to list.
        guard let trackID = id(in: uri, type: "track") else { return nil }
        let details: TrackDetails = try await get("tracks/\(trackID)", token: token)
        guard let albumID = id(in: details.album.uri, type: "album") else { return nil }
        var tracks: [Album.Track] = []
        for offset in stride(from: 0, to: 300, by: 50) {
            let page: AlbumPage = try await get("albums/\(albumID)/tracks?limit=50&offset=\(offset)", token: token)
            tracks += page.items.map { Album.Track(uri: $0.uri, title: $0.name, duration: $0.duration_ms / 1000) }
            if page.next == nil { break }
        }
        return Album(uri: details.album.uri, title: details.album.name,
                     artist: (details.album.artists ?? []).map(\.name).joined(separator: ", "), tracks: tracks)
    }

    private static func id(in uri: String, type: String) -> String? {
        let parts = uri.split(separator: ":")
        guard parts.count == 3, parts[1] == type, parts[2].allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }) else { return nil }
        return String(parts[2])
    }

    /// An album or a track; a track's cover comes from its album.
    struct RemoteItem: Decodable {
        struct Artist: Decodable { let name: String }
        struct Image: Decodable { let url: URL; let width: Int? }
        struct Album: Decodable { let images: [Image]? }
        struct Owner: Decodable { let id: String?; let display_name: String? }

        let uri: String
        let name: String
        let artists: [Artist]?
        let images: [Image]?
        let album: Album?
        let owner: Owner?

        /// Who made it: a playlist has an owner instead of artists.
        var artistNames: String { artists?.map(\.name).joined(separator: ", ") ?? owner?.display_name ?? "" }
        /// Smallest cover that is still sharp in the widget.
        var coverURL: URL? {
            let all = (images ?? album?.images ?? []).sorted { $0.width ?? 0 < $1.width ?? 0 }
            return (all.first { $0.width ?? 0 >= 150 } ?? all.last)?.url
        }
    }

    private struct Page<Item: Decodable>: Decodable { let items: [Item] }

    private static func get<T: Decodable>(_ path: String, token: String) async throws -> T {
        try await send(request(path, token: token))
    }

    private static func request(_ path: String, token: String) -> URLRequest {
        var request = URLRequest(url: URL(string: "https://api.spotify.com/v1/\(path)")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return request
    }

    private static func send<T: Decodable>(_ request: URLRequest) async throws -> T {
        try await JSONDecoder().decode(T.self, from: data(for: request))
    }

    private static func data(for request: URLRequest) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(for: request)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else {
            // API errors are {"error": {"message"}}, login errors {"error", "error_description"}.
            let body = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            if body?["error"] as? String == "invalid_grant" || code == 401 { throw Failure.loginExpired }
            throw Failure.http(code, (body?["error"] as? [String: Any])?["message"] as? String ?? body?["error_description"] as? String)
        }
        return data
    }
}

private extension Data {
    var base64URL: String {
        base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
