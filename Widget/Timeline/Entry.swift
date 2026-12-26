import AppKit
import WidgetKit

/// One moment of a widget: everything a design may draw.
struct Entry: TimelineEntry {
    var date: Date
    var state: NowPlaying
    var artwork: NSImage?
    var hostIsRunning = true
    /// Nil until a Spotify account is connected.
    var library: Library?
    var covers: [String: NSImage] = [:]
    /// The album of the current song, if its track list is known.
    var album: Album?
    var collections: Collections?
    var details: SongDetails?
    var catalog: Catalog?
    var diary: Diary?
    var design = Design.cover
    /// As chosen in Edit Widget; `colourNow` resolves day and night.
    var colour = ColourMode.match
    var colourNow: ColourMode { colour.resolved(at: date) }
    /// The finished design as a picture; see `DesignView.snapshot`.
    var snapshot: NSImage?

    var isStopped: Bool { state.status == .stopped }
    var isPlaying: Bool { state.status == .playing }
    var progress: Double { state.progress(at: date) }
    var palette: Palette { (state.palette ?? .neutral).adjusted(to: colourNow) }
    /// Nil while unknown, or when the account has not allowed it.
    var isLiked: Bool? { details?.trackID == state.trackID ? details?.isLiked : nil }

    func cover(of item: Library.Item) -> NSImage? { item.artworkFile.flatMap { covers[$0] } }

    /// False when ready to add, nil when no playlist is chosen.
    var isAdded: Bool? { details?.trackID == state.trackID ? details?.isAdded : nil }

    /// Shown in the widget gallery when nothing is playing.
    static let sample = Entry(
        date: .now,
        state: NowPlaying(status: .paused, title: "Song title", artist: "Artist", album: "Album", position: 70, duration: 200),
        library: Library(
            albums: (1...Library.albumCount).map { .init(uri: "a\($0)", title: "Album", artist: "Artist") },
            tracks: (1...Library.trackCount).map { .init(uri: "t\($0)", title: "Song", artist: "Artist") })
    )
}
