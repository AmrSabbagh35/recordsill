import Foundation

/// The playback snapshot the host app writes and the widget reads.
struct NowPlaying: Codable, Equatable {
    enum Status: String, Codable { case playing, paused, stopped }

    var status: Status
    var trackID = ""
    var title = ""
    var artist = ""
    var album = ""
    /// File name inside `SharedStore.directory`.
    var artworkFile: String?
    /// Colours taken from the artwork.
    var palette: Palette?
    /// Seconds into the track at the moment `asOf`.
    var position: Double?
    var duration: Double?
    var asOf: Date?
    var isShuffling: Bool?
    var isRepeating: Bool?
    /// 0...100
    var volume: Int?

    static let stopped = NowPlaying(status: .stopped)

    /// When the track would have started had it played without a pause.
    private var startDate: Date? {
        guard let position, let asOf else { return nil }
        return asOf.addingTimeInterval(-position)
    }

    /// Start and expected end, available only while playing.
    var playingInterval: ClosedRange<Date>? {
        guard status == .playing, let startDate, let duration, duration > 1 else { return nil }
        return startDate...startDate.addingTimeInterval(duration)
    }

    /// How much of the track has played at `date`, in 0...1.
    func progress(at date: Date) -> Double {
        guard let position, let duration, duration > 1 else { return 0 }
        let elapsed = playingInterval.map { date.timeIntervalSince($0.lowerBound) } ?? position
        return min(max(elapsed / duration, 0), 1)
    }

    /// True when the widgets would look the same. Position moves on its own
    /// while playing, so only a jump such as a seek counts as a change.
    func looksSame(as other: NowPlaying) -> Bool {
        func withoutTime(_ state: NowPlaying) -> NowPlaying {
            var copy = state
            copy.position = nil
            copy.asOf = nil
            copy.volume = nil
            return copy
        }
        guard withoutTime(self) == withoutTime(other) else { return false }
        // Spotify often reports a volume one lower than the one it was given.
        guard abs((volume ?? 0) - (other.volume ?? 0)) < 2 else { return false }
        if status == .playing, let a = startDate, let b = other.startDate { return abs(a.timeIntervalSince(b)) < 2 }
        return abs((position ?? 0) - (other.position ?? 0)) < 2
    }
}

/// Two colours from a cover, as RGB in 0...1.
struct Palette: Codable, Equatable {
    /// Dark enough for white text.
    var base: [Double]
    /// The cover's most vivid colour, light enough to read on `base`.
    var accent: [Double]

    static let neutral = Palette(base: [0.12, 0.13, 0.14], accent: [0.91, 0.88, 0.82])

    /// WCAG contrast ratio between two colours.
    static func contrast(_ a: [Double], _ b: [Double]) -> Double {
        func luminance(_ rgb: [Double]) -> Double {
            let linear = rgb.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
            return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
        }
        let (x, y) = (luminance(a), luminance(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }
}

/// A folder both processes can reach. The widget is sandboxed, so its
/// entitlements grant read-only access to exactly this path.
enum SharedStore {
    static let directory: URL = {
        // Inside a sandbox the usual home APIs return the container, so ask
        // the user database for the real home folder.
        let home = getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        return URL(fileURLWithPath: home)
            .appendingPathComponent("Library/Application Support/SpotifyWidget", isDirectory: true)
    }()

    private static let stateURL = directory.appendingPathComponent("now-playing.json")
    private static let libraryURL = directory.appendingPathComponent("library.json")
    private static let albumURL = directory.appendingPathComponent("album.json")
    private static let collectionsURL = directory.appendingPathComponent("collections.json")
    private static let detailsURL = directory.appendingPathComponent("song.json")
    private static let catalogURL = directory.appendingPathComponent("catalog.json")
    private static let diaryURL = directory.appendingPathComponent("diary.json")

    static func load() -> NowPlaying? { read(stateURL) }
    static func save(_ state: NowPlaying) throws { try write(state, to: stateURL) }

    static func loadLibrary() -> Library? { read(libraryURL) }
    static func saveLibrary(_ library: Library) throws { try write(library, to: libraryURL) }

    static func loadAlbum() -> Album? { read(albumURL) }
    static func saveAlbum(_ album: Album) throws { try write(album, to: albumURL) }

    static func loadCollections() -> Collections? { read(collectionsURL) }
    static func saveCollections(_ collections: Collections) throws { try write(collections, to: collectionsURL) }

    static func loadDetails() -> SongDetails? { read(detailsURL) }
    static func saveDetails(_ details: SongDetails) throws { try write(details, to: detailsURL) }

    static func loadCatalog() -> Catalog? { read(catalogURL) }
    static func saveCatalog(_ catalog: Catalog) throws { try write(catalog, to: catalogURL) }

    static func loadDiary() -> Diary? { read(diaryURL) }
    static func saveDiary(_ diary: Diary) throws { try write(diary, to: diaryURL) }

    /// Every cover file some widget may still show.
    static var artworkInUse: Set<String> {
        var files = (loadLibrary()?.artworkFiles ?? []).union(loadCollections()?.artworkFiles ?? [])
        files.formUnion(loadCatalog()?.artworkFiles ?? [])
        files.formUnion(loadDiary()?.artworkFiles ?? [])
        return files
    }

    /// Forgets everything that came from the user's account.
    static func removeAccountData(keepingDiary: Bool) {
        for url in [libraryURL, albumURL, collectionsURL, detailsURL, catalogURL] + (keepingDiary ? [] : [diaryURL]) { try? FileManager.default.removeItem(at: url) }
    }

    private static func read<T: Decodable>(_ url: URL) -> T? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private static func write(_ value: some Encodable, to url: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(value).write(to: url, options: .atomic)
    }
}

/// Commands from the widget's buttons. They travel as distributed
/// notifications, which a sandboxed process may post if they carry no payload,
/// so each command has its own name.
enum PlaybackCommand: String, CaseIterable {
    case playPause, next, previous, shuffle, `repeat`, volumeUp, volumeDown, like, addToPlaylist

    var notification: Notification.Name { .init("dev.amr.spotifywidget.command.\(rawValue)") }
}

/// Asks the host app to play one library item. The item's URI travels as the
/// notification's object string, the only payload the sandbox allows.
enum PlayItemRequest {
    static let notification = Notification.Name("dev.amr.spotifywidget.play-item")
}

/// Turns the pages of a long track list.
enum PageRequest: String, CaseIterable {
    case next, previous

    var notification: Notification.Name { .init("dev.amr.spotifywidget.page.\(rawValue)") }
}

enum Identifiers {
    static let hostApp = "dev.amr.spotifywidget"
    static let spotify = "com.spotify.client"
}
