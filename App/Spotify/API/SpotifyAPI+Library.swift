import Foundation

/// What the user has saved, made and listened to.
extension SpotifyAPI {
    func userID(token: String) async throws -> String {
        struct User: Decodable { let id: String }
        let user: User = try await get("me", token: token)
        return user.id
    }

    func savedAlbums(limit: Int = Library.albumCount, token: String) async throws -> [RemoteItem] {
        struct Entry: Decodable { let album: RemoteItem? }
        let page: Page<Entry> = try await get("me/albums?limit=\(limit)", token: token)
        return page.items.compactMap(\.album)
    }

    func likedTracks(limit: Int = Library.trackCount, token: String) async throws -> [RemoteItem] {
        struct Entry: Decodable { let track: RemoteItem? }
        let page: Page<Entry> = try await get("me/tracks?limit=\(limit)", token: token)
        return page.items.compactMap(\.track)
    }

    func playlists(token: String) async throws -> [RemoteItem] {
        let page: Page<RemoteItem?> = try await get("me/playlists?limit=50", token: token)
        return page.items.compactMap { $0 }
    }

    enum TopList: String { case artists, tracks }

    /// Over about the last four weeks.
    func top(_ list: TopList, token: String) async throws -> [RemoteItem] {
        let page: Page<RemoteItem> = try await get(
            "me/top/\(list.rawValue)?time_range=short_term&limit=\(Collections.count)", token: token)
        return page.items
    }

    struct Play {
        let album: RemoteItem
        let date: Date
    }

    /// The last 50 songs played on any device, newest first.
    func recentPlays(token: String) async throws -> [Play] {
        struct Track: Decodable { let album: RemoteItem? }
        struct Entry: Decodable {
            let track: Track?
            let playedAt: String
        }
        let page: Page<Entry> = try await get("me/player/recently-played?limit=50", token: token)
        let precise = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
        return page.items.compactMap { entry in
            guard let album = entry.track?.album,
                let date = (try? precise.parse(entry.playedAt)) ?? (try? Date.ISO8601FormatStyle().parse(entry.playedAt))
            else { return nil }
            return Play(album: album, date: date)
        }
    }

    func search(_ text: String, token: String) async throws -> [RemoteItem] {
        struct Results: Decodable {
            let tracks: Page<RemoteItem?>?
            let albums: Page<RemoteItem?>?
        }
        let results: Results = try await get("search?q=\(Self.escaped(text))&type=track,album&limit=6", token: token)
        return ((results.tracks?.items ?? []) + (results.albums?.items ?? [])).compactMap { $0 }
    }
}
