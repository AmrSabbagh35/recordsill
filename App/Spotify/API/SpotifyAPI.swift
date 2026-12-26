import Foundation
import OSLog

/// The few Spotify Web API calls this app needs.
struct SpotifyAPI: Sendable {
    typealias Transport = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    /// Carries out a request. Tests answer it themselves.
    var transport: Transport = { try await URLSession.shared.data(for: $0) }

    enum Failure: LocalizedError {
        case loginExpired
        case keychainRefused
        case http(Int, String?)

        var errorDescription: String? {
            switch self {
            case .loginExpired: "Spotify login expired. Connect again."
            case .keychainRefused: "macOS did not allow access to your saved Spotify login. Reopen this app and choose Allow."
            case .http(403, let message): "Spotify refused access: \(message ?? "check Premium and the app's user list")."
            case .http(429, _): "Spotify asked us to slow down. Trying again later."
            case .http(let code, let message): "Spotify error \(code)\(message.map { ": \($0)" } ?? "")."
            }
        }
    }

    /// An album or a track; a track's cover comes from its album.
    struct RemoteItem: Decodable {
        struct Artist: Decodable { let name: String }
        struct Image: Decodable {
            let url: URL
            let width: Int?
        }
        struct Album: Decodable { let images: [Image]? }
        struct Owner: Decodable {
            let id: String?
            let displayName: String?
        }

        let uri: String
        let name: String
        let artists: [Artist]?
        let images: [Image]?
        let album: Album?
        let owner: Owner?

        /// Who made it: a playlist has an owner instead of artists.
        var artistNames: String { artists?.map(\.name).joined(separator: ", ") ?? owner?.displayName ?? "" }
        /// Smallest cover that is still sharp in the widget.
        var coverURL: URL? {
            let all = (images ?? album?.images ?? []).sorted { $0.width ?? 0 < $1.width ?? 0 }
            return (all.first { $0.width ?? 0 >= 150 } ?? all.last)?.url
        }
        /// Without its cover, for lists that show none.
        var plainItem: Library.Item { .init(uri: uri, title: name, artist: artistNames) }
    }

    /// Nil when Spotify refuses one feature, so the others still work.
    static func ifAvailable<T>(_ name: String, _ load: () async throws -> T) async throws -> T? {
        let log = Logger(subsystem: Identifiers.hostApp, category: "account")
        do {
            return try await load()
        } catch let error as Failure {
            if case .loginExpired = error { throw error }
            log.error("No \(name, privacy: .public): \(error.localizedDescription, privacy: .public)")
            return nil
        } catch let error as DecodingError {
            log.error("Unexpected answer for \(name, privacy: .public): \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    // MARK: Requests

    struct Page<Item: Decodable>: Decodable { let items: [Item] }

    func get<T: Decodable>(_ path: String, token: String) async throws -> T {
        try await decoded(from: request(path, token: token))
    }

    func request(_ path: String, token: String) -> URLRequest {
        var request = URLRequest(url: URL(string: "https://api.spotify.com/v1/\(path)")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return request
    }

    func decoded<T: Decodable>(from request: URLRequest) async throws -> T {
        try await Self.decode(data(for: request))
    }

    static func decode<T: Decodable>(_ data: Data) throws -> T {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(T.self, from: data)
    }

    func data(for request: URLRequest) async throws -> Data {
        let (data, response) = try await transport(request)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else {
            // API errors are {"error": {"message"}}, login errors {"error", "error_description"}.
            let body = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            if body?["error"] as? String == "invalid_grant" || code == 401 { throw Failure.loginExpired }
            let message = (body?["error"] as? [String: Any])?["message"] ?? body?["error_description"]
            throw Failure.http(code, message as? String)
        }
        return data
    }

    static func escaped(_ text: String) -> String {
        text.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
    }

    /// The last part of an address such as `spotify:track:…`, if it is of that type.
    static func id(in uri: String, type: String) -> String? {
        let parts = uri.split(separator: ":")
        guard parts.count == 3, parts[1] == type, parts[2].allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }) else {
            return nil
        }
        return String(parts[2])
    }
}
