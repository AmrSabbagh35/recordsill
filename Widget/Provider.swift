import AppKit
import ImageIO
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

    /// Loads only the covers the design draws, because widgets have little memory.
    static func current(for design: Design, pinned ids: [String] = []) -> Entry {
        let state = SharedStore.load() ?? .stopped
        var library = SharedStore.loadLibrary()
        var collections = SharedStore.loadCollections()
        var catalog = SharedStore.loadCatalog()
        let diary = design == .diary ? SharedStore.loadDiary() : nil
        // Favourites chosen for this widget take the place of the newest items.
        let pinned = ids.compactMap { id in catalog?.pickable.first { $0.uri == id } }
        if !pinned.isEmpty {
            switch design {
            case .shelf, .spines: library?.albums = Array(pinned.prefix(Library.albumCount))
            case .playlists, .radio: collections?.playlists = Array(pinned.prefix(Collections.count))
            case .mosaic: catalog?.albums = pinned
            default: break
            }
        }
        let items: [Library.Item] = switch design {
        case .shelf, .spines: (library?.albums ?? []) + (library?.tracks ?? [])
        case .playlists: collections?.playlists ?? []
        case .recent, .film: collections?.recent ?? []
        case .mosaic: Array((catalog?.albums ?? library?.albums ?? []).prefix(36))
        case .stats: collections?.topArtists ?? []
        default: []
        }
        func image(_ file: String) -> NSImage? {
            NSImage(contentsOf: SharedStore.directory.appendingPathComponent(file))
        }
        /// A smaller copy, for designs that show dozens of covers.
        func thumbnail(_ file: String) -> NSImage? {
            guard let source = CGImageSourceCreateWithURL(SharedStore.directory.appendingPathComponent(file) as CFURL, nil),
                  let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                      kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 120,
                  ] as CFDictionary) else { return nil }
            return NSImage(cgImage: image, size: .zero)
        }
        let files = Set(items.compactMap(\.artworkFile)).union(diary?.artworkFiles(near: .now) ?? [])
        let isDense = design == .mosaic || design == .diary
        return Entry(
            date: .now,
            state: state,
            artwork: state.artworkFile.flatMap(image),
            hostIsRunning: !NSRunningApplication.runningApplications(withBundleIdentifier: Identifiers.hostApp).isEmpty,
            library: library,
            covers: files.reduce(into: [:]) { $0[$1] = isDense ? thumbnail($1) : image($1) },
            album: SharedStore.loadAlbum().flatMap { $0.matches(state) ? $0 : nil },
            collections: collections,
            details: SharedStore.loadDetails(),
            catalog: catalog,
            diary: diary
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
        await EntryBuilder.snapshot(configuration.design, configuration.colour, pinned: configuration.pinnedIDs, family: context.family, size: context.displaySize, isPreview: context.isPreview)
    }

    func timeline(for configuration: Intent, in context: Context) async -> Timeline<Entry> {
        await EntryBuilder.timeline(configuration.design, configuration.colour, pinned: configuration.pinnedIDs, family: context.family, size: context.displaySize)
    }
}

enum EntryBuilder {
    private static let log = Logger(subsystem: Identifiers.hostApp, category: "widget")

    static func snapshot(_ design: Design, _ colour: ColourMode = .match, pinned: [String] = [], family: WidgetFamily, size: CGSize, isPreview: Bool) async -> Entry {
        var entry = Entry.current(for: design, pinned: pinned)
        entry.colour = colour
        if isPreview {
            // The gallery should always show the design, even with nothing playing.
            if entry.isStopped { entry.state = Entry.sample.state }
            entry.library = entry.library ?? Entry.sample.library
            entry.hostIsRunning = true
        }
        return await finish(entry, design, family, size)
    }

    static func timeline(_ design: Design, _ colour: ColourMode = .match, pinned: [String] = [], family: WidgetFamily, size: CGSize) async -> Timeline<Entry> {
        var start = Entry.current(for: design, pinned: pinned)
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
        // Day and night colours: one entry drawn for the moment they swap, and
        // a reload then, so the next swap is planned from fresh data.
        let change = colour.nextChange(after: first.date)
        if let change {
            var next = entries.last { $0.date <= change } ?? first
            next.date = change
            entries.append(await finish(next, design, family, size))
            entries.sort { $0.date < $1.date }
        }
        log.notice("Timeline: \(design.rawValue, privacy: .public) \(family.description, privacy: .public), \(first.state.status.rawValue, privacy: .public), picture: \(first.snapshot != nil), host: \(first.hostIsRunning), library: \(first.library != nil), entries: \(entries.count)")
        // The host app asks for a reload whenever something changes, so only
        // designs that show the date need one of their own.
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: .now))!
        let reload = [design.showsDate ? tomorrow : nil, change].compactMap { $0 }.min()
        return Timeline(entries: entries, policy: reload.map { .after($0) } ?? .never)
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
