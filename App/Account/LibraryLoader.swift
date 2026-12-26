import Foundation
import OSLog

/// Loads the user's lists from Spotify and saves them for the widgets.
@MainActor
struct LibraryLoader {
    struct Snapshot {
        var library: Library
        /// The rest is nil without the extra access.
        var collections: Collections?
        var plays: [SpotifyAPI.Play]?
        var playlists: [SpotifyAPI.RemoteItem]?
    }

    let services: AccountServices
    private var api: SpotifyAPI { services.api }
    private var store: SharedStore { services.store }
    private let log = Logger(subsystem: Identifiers.hostApp, category: "account")

    init(_ services: AccountServices) { self.services = services }

    // MARK: Library

    func load(token: String, hasExtraAccess: Bool) async throws -> Snapshot {
        let api = api
        async let albums = api.savedAlbums(token: token)
        async let tracks = api.likedTracks(token: token)
        var snapshot = try await Snapshot(library: Library(albums: download(albums), tracks: download(tracks)))
        guard hasExtraAccess else { return snapshot }
        snapshot.plays = try await SpotifyAPI.ifAvailable("recently played") { try await api.recentPlays(token: token) }
        snapshot.playlists = try await SpotifyAPI.ifAvailable("playlists") { try await api.playlists(token: token) }
        snapshot.collections = try await collections(plays: snapshot.plays, playlists: snapshot.playlists, token: token)
        return snapshot
    }

    private func collections(
        plays: [SpotifyAPI.Play]?, playlists: [SpotifyAPI.RemoteItem]?, token: String
    ) async throws -> Collections {
        let api = api
        async let artists = SpotifyAPI.ifAvailable("top artists") { try await api.top(.artists, token: token) }
        async let tracks = SpotifyAPI.ifAvailable("top tracks") { try await api.top(.tracks, token: token) }
        var seen: Set<String> = []
        let recent = plays?.map(\.album).filter { seen.insert($0.uri).inserted }.prefix(Collections.count)
        return try await Collections(
            playlists: downloadIfKnown(playlists.map { Array($0.prefix(Collections.count)) }),
            recent: downloadIfKnown(recent.map(Array.init)),
            topArtists: downloadIfKnown(artists),
            topTracks: downloadIfKnown(tracks))
    }

    func save(_ snapshot: Snapshot) throws {
        let (library, collections) = (snapshot.library, snapshot.collections)
        log.notice(
            """
            Synced \(library.albums.count) albums, \(library.tracks.count) tracks, \
            \(collections?.playlists?.count ?? -1) playlists, \(collections?.recent?.count ?? -1) recent, \
            \(collections?.topArtists?.count ?? -1) top artists, \(collections?.topTracks?.count ?? -1) top tracks
            """)
        guard library != store.loadLibrary() || collections != store.loadCollections() else { return }
        try store.saveLibrary(library)
        if let collections { try store.saveCollections(collections) }
        services.reloadWidgets()
    }

    // MARK: Catalog

    /// The playlists the user made, which are the ones songs can be added to.
    func ownPlaylists(among playlists: [SpotifyAPI.RemoteItem], token: String) async throws -> [Library.Item] {
        guard let userID = try await SpotifyAPI.ifAvailable("profile", { try await api.userID(token: token) }) else { return [] }
        return playlists.filter { $0.owner?.id == userID }.map { .init(uri: $0.uri, title: $0.name, artist: "") }
    }

    /// Loads covers for everything that can be picked. The first time takes a
    /// while, so it is saved apart from the library.
    func loadCatalog(playlists: [SpotifyAPI.RemoteItem]?, token: String) async throws -> Catalog {
        let api = api
        async let albums = SpotifyAPI.ifAvailable("all albums") { try await api.savedAlbums(limit: 50, token: token) }
        async let tracks = SpotifyAPI.ifAvailable("liked songs") { try await api.likedTracks(limit: 20, token: token) }
        let old = store.loadCatalog() ?? Catalog()
        return try await Catalog(
            albums: downloadIfKnown(albums) ?? old.albums,
            playlists: downloadIfKnown(playlists) ?? old.playlists,
            tracks: tracks?.map(\.plainItem) ?? old.tracks)
    }

    func save(_ catalog: Catalog) throws {
        guard catalog != store.loadCatalog() else { return }
        try store.saveCatalog(catalog)
        log.notice("Catalog: \(catalog.albums.count) albums, \(catalog.playlists.count) playlists, \(catalog.tracks.count) songs")
        services.reloadShortcuts()
        services.reloadWidgets()
    }

    // MARK: Diary

    /// The diary with the plays Spotify has reported since last time.
    func loadDiary(adding plays: [SpotifyAPI.Play]) async -> Diary {
        var diary = store.loadDiary() ?? Diary()
        let new = plays.filter { $0.date > diary.lastPlay ?? .distantPast }.sorted { $0.date < $1.date }
        var albums: [String: Library.Item] = [:]
        for play in new {
            if albums[play.album.uri] == nil { albums[play.album.uri] = await download(play.album) }
            guard let album = albums[play.album.uri] else { continue }
            diary.add(Diary.Entry(album, plays: 1), at: play.date)
        }
        return diary
    }

    func save(_ diary: Diary) throws {
        guard diary != store.loadDiary() else { return }
        try store.saveDiary(diary)
        log.notice("Diary: \(diary.days.count) days")
    }

    // MARK: Covers

    private func downloadIfKnown(_ remote: [SpotifyAPI.RemoteItem]?) async -> [Library.Item]? {
        guard let remote else { return nil }
        return await download(remote)
    }

    private func download(_ remote: [SpotifyAPI.RemoteItem]) async -> [Library.Item] {
        var result: [Library.Item] = []
        for item in remote { result.append(await download(item)) }
        return result
    }

    private func download(_ remote: SpotifyAPI.RemoteItem) async -> Library.Item {
        var item = remote.plainItem
        if let url = remote.coverURL, let artwork = await services.artwork(url) {
            item.artworkFile = artwork.file
            item.palette = artwork.palette
        }
        return item
    }
}
