import Foundation

/// Lists from the user's account beyond saved music. A nil list was not
/// available, either because access was not granted or Spotify refused it.
struct Collections: Codable, Equatable {
    static let count = 8

    var playlists: [Library.Item]?
    /// Albums, most recent first, without repeats.
    var recent: [Library.Item]?
    /// Over about the last four weeks.
    var topArtists: [Library.Item]?
    var topTracks: [Library.Item]?

    var all: [Library.Item] { [playlists, recent, topArtists, topTracks].flatMap { $0 ?? [] } }
    var artworkFiles: Set<String> { Set(all.compactMap(\.artworkFile)) }
}

/// What the account knows about the current song.
struct SongDetails: Codable, Equatable {
    var trackID: String
    var isLiked: Bool?
    var queue: [Library.Item]?
}
