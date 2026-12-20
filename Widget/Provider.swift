import AppKit
import OSLog
import WidgetKit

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
    var design = Design.cover
    var colour = ColourMode.match
    /// The finished design as a picture; see `DesignView.snapshot`.
    var snapshot: NSImage?

    var isStopped: Bool { state.status == .stopped }
    var isPlaying: Bool { state.status == .playing }
    var progress: Double { state.progress(at: date) }
    var palette: Palette { (state.palette ?? .neutral).adjusted(to: colour) }
    /// Nil while unknown, or when the account has not allowed it.
    var isLiked: Bool? { details?.trackID == state.trackID ? details?.isLiked : nil }

    func cover(of item: Library.Item) -> NSImage? { item.artworkFile.flatMap { covers[$0] } }

    /// Loads only the covers the design draws, because widgets have little memory.
    static func current(for design: Design) -> Entry {
        let state = SharedStore.load() ?? .stopped
        let library = SharedStore.loadLibrary()
        let collections = SharedStore.loadCollections()
        let items: [Library.Item] = switch design {
        case .shelf, .spines: (library?.albums ?? []) + (library?.tracks ?? [])
        case .playlists: collections?.playlists ?? []
        case .recent: collections?.recent ?? []
        case .stats: collections?.topArtists ?? []
        default: []
        }
        func image(_ file: String) -> NSImage? {
            NSImage(contentsOf: SharedStore.directory.appendingPathComponent(file))
        }
        return Entry(
            date: .now,
            state: state,
            artwork: state.artworkFile.flatMap(image),
            hostIsRunning: !NSRunningApplication.runningApplications(withBundleIdentifier: Identifiers.hostApp).isEmpty,
            library: library,
            covers: Set(items.compactMap(\.artworkFile)).reduce(into: [:]) { $0[$1] = image($1) },
            album: SharedStore.loadAlbum().flatMap { $0.matches(state) ? $0 : nil },
            collections: collections,
            details: SharedStore.loadDetails()
        )
    }

    /// Shown in the widget gallery when nothing is playing.
    static let sample = Entry(
        date: .now,
        state: NowPlaying(status: .paused, title: "Song title", artist: "Artist", album: "Album", position: 70, duration: 200),
        library: Library(
            albums: (1...Library.albumCount).map { .init(uri: "a\($0)", title: "Album", artist: "Artist") },
            tracks: (1...Library.trackCount).map { .init(uri: "t\($0)", title: "Song", artist: "Artist") })
    )
}

struct Provider<Intent: DesignIntent>: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> Entry { .sample }

    func snapshot(for configuration: Intent, in context: Context) async -> Entry {
        await EntryBuilder.snapshot(configuration.design, configuration.colour, family: context.family, size: context.displaySize, isPreview: context.isPreview)
    }

    func timeline(for configuration: Intent, in context: Context) async -> Timeline<Entry> {
        await EntryBuilder.timeline(configuration.design, configuration.colour, family: context.family, size: context.displaySize)
    }
}

enum EntryBuilder {
    private static let log = Logger(subsystem: Identifiers.hostApp, category: "widget")

    static func snapshot(_ design: Design, _ colour: ColourMode = .match, family: WidgetFamily, size: CGSize, isPreview: Bool) async -> Entry {
        var entry = Entry.current(for: design)
        entry.colour = colour
        if isPreview {
            // The gallery should always show the design, even with nothing playing.
            if entry.isStopped { entry.state = Entry.sample.state }
            entry.library = entry.library ?? Entry.sample.library
            entry.hostIsRunning = true
        }
        return await finish(entry, design, family, size)
    }

    static func timeline(_ design: Design, _ colour: ColourMode = .match, family: WidgetFamily, size: CGSize) async -> Timeline<Entry> {
        var start = Entry.current(for: design)
        start.colour = colour
        let first = await finish(start, design, family, size)
        var entries = [first]
        // Extra entries belong to the same timeline, so they cost no reloads.
        // Each holds a picture, and widgets have little memory, so keep them few.
        if design.followsProgress, let interval = first.state.playingInterval {
            let step = max(30, (first.state.duration ?? 0) / 6)
            var date = first.date.addingTimeInterval(step)
            while date < interval.upperBound, entries.count < 7 {
                var next = first
                next.date = date
                entries.append(await finish(next, design, family, size))
                date += step
            }
        }
        log.notice("Timeline: \(design.rawValue, privacy: .public) \(family.description, privacy: .public), \(first.state.status.rawValue, privacy: .public), picture: \(first.snapshot != nil), host: \(first.hostIsRunning), library: \(first.library != nil), entries: \(entries.count)")
        // .never: the host app asks for a reload whenever something changes.
        return Timeline(entries: entries, policy: .never)
    }

    private static func finish(_ entry: Entry, _ design: Design, _ family: WidgetFamily, _ size: CGSize) async -> Entry {
        var entry = entry
        entry.design = design
        let ready = entry
        entry.snapshot = await MainActor.run {
            autoreleasepool { DesignView.snapshot(design, family: family, entry: ready, size: size) }
        }
        return entry
    }
}
