import Foundation

/// Every track of the album the current song is from, written by the host app.
struct Album: Codable, Equatable {
    struct Track: Codable, Equatable, Identifiable {
        var uri: String
        var title: String
        var duration: Double
        var id: String { uri }
    }

    var uri: String
    var title: String
    var artist: String
    var tracks: [Track]
    /// How many pages the user has moved away from the page with the current
    /// song. Widgets cannot scroll, so long albums are shown in pages.
    var pageShift = 0

    /// Spotify sometimes plays another edition's copy of a song, so its ID may
    /// be missing from the album; its title still matches.
    func index(of state: NowPlaying) -> Int? {
        tracks.firstIndex { $0.uri == state.trackID }
            ?? (title == state.album ? tracks.firstIndex { $0.title == state.title } : nil)
    }

    func matches(_ state: NowPlaying) -> Bool { state.status != .stopped && index(of: state) != nil }
}
