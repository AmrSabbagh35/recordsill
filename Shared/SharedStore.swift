import Foundation

/// A folder both processes can reach. The widget is sandboxed, so its
/// entitlements grant read-only access to exactly the standard path.
struct SharedStore: Sendable {
    let directory: URL

    static let standard: SharedStore = {
        // Inside a sandbox the usual home APIs return the container, so ask
        // the user database for the real home folder.
        let home = getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        return SharedStore(
            directory: URL(fileURLWithPath: home)
                .appendingPathComponent("Library/Application Support/SpotifyWidget", isDirectory: true))
    }()

    private enum File: String {
        case state = "now-playing.json"
        case library = "library.json"
        case album = "album.json"
        case collections = "collections.json"
        case details = "song.json"
        case catalog = "catalog.json"
        case diary = "diary.json"
    }

    func loadState() -> NowPlaying? { read(.state) }
    func saveState(_ state: NowPlaying) throws { try write(state, to: .state) }

    func loadLibrary() -> Library? { read(.library) }
    func saveLibrary(_ library: Library) throws { try write(library, to: .library) }

    func loadAlbum() -> Album? { read(.album) }
    func saveAlbum(_ album: Album) throws { try write(album, to: .album) }

    func loadCollections() -> Collections? { read(.collections) }
    func saveCollections(_ collections: Collections) throws { try write(collections, to: .collections) }

    func loadDetails() -> SongDetails? { read(.details) }
    func saveDetails(_ details: SongDetails) throws { try write(details, to: .details) }

    func loadCatalog() -> Catalog? { read(.catalog) }
    func saveCatalog(_ catalog: Catalog) throws { try write(catalog, to: .catalog) }

    func loadDiary() -> Diary? { read(.diary) }
    func saveDiary(_ diary: Diary) throws { try write(diary, to: .diary) }

    /// Where a cover named in one of the files is kept.
    func artworkURL(_ file: String) -> URL { directory.appendingPathComponent(file) }

    /// Every cover file some widget may still show.
    var artworkInUse: Set<String> {
        var files = (loadLibrary()?.artworkFiles ?? []).union(loadCollections()?.artworkFiles ?? [])
        files.formUnion(loadCatalog()?.artworkFiles ?? [])
        files.formUnion(loadDiary()?.artworkFiles ?? [])
        return files
    }

    /// The current album, if the song is on it.
    func albumContaining(_ uri: String) -> Album? {
        loadAlbum().flatMap { album in album.tracks.contains { $0.uri == uri } ? album : nil }
    }

    /// Whether some widget may show this song, album, playlist or artist.
    func shows(_ uri: String) -> Bool {
        if loadLibrary()?.contains(uri: uri) == true || albumContaining(uri) != nil { return true }
        if let collections = loadCollections(), collections.all.contains(where: { $0.uri == uri }) { return true }
        if let catalog = loadCatalog(), (catalog.pickable + catalog.tracks).contains(where: { $0.uri == uri }) { return true }
        if let diary = loadDiary(), diary.days.values.joined().contains(where: { $0.uri == uri }) { return true }
        return loadDetails()?.queue?.contains { $0.uri == uri } == true
    }

    /// Forgets everything that came from the user's account.
    func removeAccountData(keepingDiary: Bool) {
        let files: [File] = [.library, .album, .collections, .details, .catalog] + (keepingDiary ? [] : [.diary])
        for file in files { try? FileManager.default.removeItem(at: url(of: file)) }
    }

    private func url(of file: File) -> URL { directory.appendingPathComponent(file.rawValue) }

    private func read<T: Decodable>(_ file: File) -> T? {
        guard let data = try? Data(contentsOf: url(of: file)) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private func write(_ value: some Encodable, to file: File) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(value).write(to: url(of: file), options: .atomic)
    }
}
