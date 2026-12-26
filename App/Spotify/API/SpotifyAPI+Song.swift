import Foundation

/// What Spotify knows about the current song, and what can be done with it.
extension SpotifyAPI {
    func isLiked(_ uri: String, token: String) async throws -> Bool {
        let result: [Bool] = try await get("me/library/contains?uris=\(Self.escaped(uri))", token: token)
        return result.first ?? false
    }

    func setLiked(_ liked: Bool, _ uri: String, token: String) async throws {
        var request = request("me/library?uris=\(Self.escaped(uri))", token: token)
        request.httpMethod = liked ? "PUT" : "DELETE"
        _ = try await data(for: request)
    }

    func add(_ uri: String, toPlaylist playlist: String, token: String) async throws {
        guard let id = Self.id(in: playlist, type: "playlist") else { return }
        var request = request("playlists/\(id)/items", token: token)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["uris": [uri]])
        _ = try await data(for: request)
    }

    func queue(token: String) async throws -> [RemoteItem] {
        struct Queue: Decodable { let queue: [RemoteItem] }
        let result: Queue = try await get("me/player/queue", token: token)
        return Array(result.queue.prefix(Collections.count))
    }

    /// What the current song is playing from.
    func context(token: String) async throws -> String? {
        struct Context: Decodable { let uri: String }
        struct Player: Decodable { let context: Context? }
        let body = try await data(for: request("me/player/currently-playing", token: token))
        // Nothing playing is an empty answer rather than an error.
        guard !body.isEmpty else { return nil }
        let player: Player = try Self.decode(body)
        return player.context?.uri
    }

    /// Nil for podcasts and local files, which have no album to list.
    func album(ofTrack uri: String, token: String) async throws -> Album? {
        struct TrackDetails: Decodable {
            struct Album: Decodable {
                let uri: String
                let name: String
                let artists: [RemoteItem.Artist]?
            }
            let album: Album
        }
        struct Entry: Decodable {
            let uri: String
            let name: String
            let durationMs: Double
        }
        struct AlbumPage: Decodable {
            let items: [Entry]
            let next: String?
        }

        guard let trackID = Self.id(in: uri, type: "track") else { return nil }
        let details: TrackDetails = try await get("tracks/\(trackID)", token: token)
        guard let albumID = Self.id(in: details.album.uri, type: "album") else { return nil }
        var tracks: [Album.Track] = []
        for offset in stride(from: 0, to: 300, by: 50) {
            let page: AlbumPage = try await get("albums/\(albumID)/tracks?limit=50&offset=\(offset)", token: token)
            tracks += page.items.map { Album.Track(uri: $0.uri, title: $0.name, duration: $0.durationMs / 1000) }
            if page.next == nil { break }
        }
        return Album(
            uri: details.album.uri, title: details.album.name,
            artist: (details.album.artists ?? []).map(\.name).joined(separator: ", "), tracks: tracks)
    }
}
