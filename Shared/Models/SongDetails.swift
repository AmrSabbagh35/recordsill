import Foundation

/// What the account knows about the current song.
struct SongDetails: Codable, Equatable {
    var trackID: String
    var isLiked: Bool?
    /// Whether it went into the chosen playlist; nil when none is chosen.
    var isAdded: Bool?
    /// The playlist, album or artist it is playing from.
    var contextURI: String?
    var queue: [Library.Item]?
}
