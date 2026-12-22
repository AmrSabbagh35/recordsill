import AppKit
import OSLog
import WidgetKit

/// Owns the Spotify login and keeps the widget's library section up to date.
@MainActor
final class SpotifyAccount: ObservableObject {
    enum Status: Equatable { case disconnected, waitingForBrowser, connected }

    @Published var clientID = UserDefaults.standard.string(forKey: "clientID") ?? "" {
        didSet { UserDefaults.standard.set(clientID, forKey: "clientID") }
    }
    @Published private(set) var status = Status.disconnected
    @Published private(set) var message: String?
    @Published private(set) var isSyncing = false

    private let log = Logger(subsystem: Identifiers.hostApp, category: "account")
    private var login: (verifier: String, state: String)?
    private var access: (token: String, expires: Date)?
    /// Kept in memory, because reading the keychain can make macOS ask the user.
    private var refreshToken: String?
    /// Whether this run of the app has put `refreshToken` in the keychain.
    private var refreshTokenIsSaved = false
    /// Shared by everything that needs access at once, so macOS asks only once.
    private var renewal: Task<String, Error>?
    /// Counts logins and disconnects, so a slow refresh of an older login cannot
    /// replace a newer one or bring back a removed one.
    private var loginCount = 0
    /// Set once the user refuses, so that macOS does not ask again on every song.
    private var keychainWasRefused = false
    private var timer: Timer?
    private var current = NowPlaying.stopped
    private var detailsTask: Task<Void, Never>?
    /// Whether the current song is liked; nil while unknown.
    @Published private(set) var isLiked: Bool?
    @Published private(set) var diaryDays = SharedStore.loadDiary()?.days.count ?? 0
    @Published private var playlistsOwned: [Library.Item] = []
    /// Where the widget's add button puts songs.
    @Published var quickPlaylist = UserDefaults.standard.string(forKey: "quickPlaylist") {
        didSet {
            UserDefaults.standard.set(quickPlaylist, forKey: "quickPlaylist")
            lastAdded = nil
            songChanged(to: current, force: true)
        }
    }
    @Published private(set) var canEditPlaylists = UserDefaults.standard.bool(forKey: "canEditPlaylists") {
        didSet { UserDefaults.standard.set(canEditPlaylists, forKey: "canEditPlaylists") }
    }
    /// The last song added, so that adding twice takes a deliberate choice.
    @Published private(set) var lastAdded: String?
    /// The album of the current song, for the menu bar player.
    @Published private(set) var album: Album?
    @Published private var hasExtraAccess = UserDefaults.standard.bool(forKey: "hasExtraAccess") {
        didSet { UserDefaults.standard.set(hasExtraAccess, forKey: "hasExtraAccess") }
    }

    /// Spotify client IDs are 32 hexadecimal characters.
    var clientIDIsValid: Bool { clientID.wholeMatch(of: /[0-9a-fA-F]{32}/) != nil }

    func start() {
        if SharedStore.loadLibrary() != nil { status = .connected }
        sync()
        timer = .scheduledTimer(withTimeInterval: 30 * 60, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.sync() }
        }
    }

    func connect() {
        guard clientIDIsValid else { return }
        let login = (verifier: SpotifyAPI.randomString(), state: SpotifyAPI.randomString())
        self.login = login
        message = nil
        status = .waitingForBrowser
        NSWorkspace.shared.open(SpotifyAPI.authorizeURL(clientID: clientID, verifier: login.verifier, state: login.state))
    }

    /// Handles `spotifywidget://callback?code=…&state=…` from the browser.
    func finishLogin(with url: URL) {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func value(_ name: String) -> String? { items.first { $0.name == name }?.value }
        // The state must match the login we started, or someone else sent this.
        guard let login, value("state") == login.state else { return }
        self.login = nil
        guard let code = value("code") else {
            // Cancelling a reconnect leaves the earlier login working.
            status = SharedStore.loadLibrary() == nil ? .disconnected : .connected
            message = "Spotify login was cancelled."
            return
        }
        Task {
            do {
                let tokens = try await SpotifyAPI.tokens(clientID: clientID, code: code, verifier: login.verifier)
                loginCount += 1
                keychainWasRefused = false
                try await store(tokens)
                status = .connected
                sync()
            } catch {
                status = SharedStore.loadLibrary() == nil ? .disconnected : .connected
                message = error.localizedDescription
            }
        }
    }

    /// The diary cannot be loaded again, so it only goes when the user disconnects.
    func disconnect(keepingDiary: Bool = false) {
        Keychain.delete()
        access = nil
        refreshToken = nil
        loginCount += 1
        hasExtraAccess = false
        canEditPlaylists = false
        quickPlaylist = nil
        playlistsOwned = []
        if !keepingDiary { diaryDays = 0 }
        isLiked = nil
        album = nil
        status = .disconnected
        message = nil
        SharedStore.removeAccountData(keepingDiary: keepingDiary)
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Playlists the user made, which songs can be added to.
    var ownPlaylists: [Library.Item] { playlistsOwned }

    func clearDiary() {
        // Keeps the time of the last play, so old plays are not imported again.
        guard let last = SharedStore.loadDiary()?.lastPlay else { return }
        try? SharedStore.saveDiary(Diary(lastPlay: last))
        diaryDays = 0
        WidgetCenter.shared.reloadAllTimelines()
    }

    func search(_ text: String) async throws -> [Library.Item] {
        guard status == .connected else { return [] }
        return try await SpotifyAPI.search(text, token: accessToken()).map { .init(uri: $0.uri, title: $0.name, artist: $0.artistNames) }
    }

    /// Adds the current song, to the chosen playlist unless told otherwise.
    func addCurrentSong(to playlist: String? = nil) {
        guard status == .connected, canEditPlaylists, current.status != .stopped, current.trackID.hasPrefix("spotify:track:"),
              let target = playlist ?? quickPlaylist else { return }
        let song = current.trackID
        // A second press of the widget's button should not add it twice.
        if playlist == nil, SharedStore.loadDetails().map({ $0.trackID == song && $0.isAdded == true }) == true { return }
        Task {
            do {
                try await SpotifyAPI.add(song, toPlaylist: target, token: accessToken())
                log.notice("Added the song to a playlist")
                lastAdded = song
                if target == quickPlaylist, var details = SharedStore.loadDetails(), details.trackID == song {
                    details.isAdded = true
                    try SharedStore.saveDetails(details)
                    WidgetCenter.shared.reloadAllTimelines()
                }
            } catch {
                log.error("Could not add to the playlist: \(error.localizedDescription, privacy: .public)")
                message = error.localizedDescription
            }
        }
    }

    /// Loads covers for everything that can be picked. The first time takes a
    /// while, so it runs after the main sync and saves once at the end.
    private func updateCatalog(playlists: [SpotifyAPI.RemoteItem]?, token: String) async throws {
        async let albums = available("all albums") { try await SpotifyAPI.savedAlbums(limit: 50, token: token) }
        async let tracks = available("liked songs") { try await SpotifyAPI.likedTracks(limit: 20, token: token) }
        async let user = available("profile") { try await SpotifyAPI.userID(token: token) }
        let old = SharedStore.loadCatalog() ?? Catalog()
        let userID = try await user
        playlistsOwned = (playlists ?? []).filter { $0.owner?.id != nil && $0.owner?.id == userID }
            .map { .init(uri: $0.uri, title: $0.name, artist: "") }
        let plainTracks = try await tracks?.map { Library.Item(uri: $0.uri, title: $0.name, artist: $0.artistNames) }
        let catalog = try await Catalog(albums: items(from: albums) ?? old.albums, playlists: items(from: playlists) ?? old.playlists,
                                        tracks: plainTracks ?? old.tracks)
        guard status == .connected, catalog != old else { return }
        try SharedStore.saveCatalog(catalog)
        log.notice("Catalog: \(catalog.albums.count) albums, \(catalog.playlists.count) playlists, \(catalog.tracks.count) songs")
        MusicShortcuts.updateAppShortcutParameters()
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Writes plays Spotify has reported since last time into the diary.
    private func updateDiary(with plays: [SpotifyAPI.Play]) async throws {
        var diary = SharedStore.loadDiary() ?? Diary()
        let new = plays.filter { $0.date > diary.lastPlay ?? .distantPast }.sorted { $0.date < $1.date }
        guard !new.isEmpty else { diaryDays = diary.days.count; return }
        var albums: [String: Library.Item] = [:]
        for play in new {
            if albums[play.album.uri] == nil { albums[play.album.uri] = await download([play.album]).first }
            guard let item = albums[play.album.uri] else { continue }
            diary.add(.init(uri: item.uri, title: item.title, artist: item.artist, artworkFile: item.artworkFile, palette: item.palette, plays: 1), at: play.date)
        }
        try SharedStore.saveDiary(diary)
        diaryDays = diary.days.count
        log.notice("Diary: \(new.count) new plays, \(diary.days.count) days")
    }

    /// Signs in from before the extra features lack the access they need.
    var needsReconnect: Bool { status == .connected && !hasExtraAccess }

    func sync() {
        guard status == .connected, !isSyncing else { return }
        isSyncing = true
        Task {
            defer { isSyncing = false }
            do {
                let token = try await accessToken()
                async let albums = SpotifyAPI.savedAlbums(token: token)
                async let tracks = SpotifyAPI.likedTracks(token: token)
                let library = try await Library(albums: download(albums), tracks: download(tracks))
                let plays = hasExtraAccess ? try await available("recently played") { try await SpotifyAPI.recentPlays(token: token) } : nil
                let playlists = hasExtraAccess ? try await available("playlists") { try await SpotifyAPI.playlists(token: token) } : nil
                let collections = try await collections(plays: plays, playlists: playlists, token: token)
                if let plays { try await updateDiary(with: plays) }
                guard status == .connected else { return }
                message = nil
                log.notice("Synced \(library.albums.count) albums, \(library.tracks.count) tracks, \(collections?.playlists?.count ?? -1) playlists, \(collections?.recent?.count ?? -1) recent, \(collections?.topArtists?.count ?? -1) top artists, \(collections?.topTracks?.count ?? -1) top tracks")
                let changed = library != SharedStore.loadLibrary() || collections != SharedStore.loadCollections()
                if changed {
                    try SharedStore.saveLibrary(library)
                    if let collections { try SharedStore.saveCollections(collections) }
                    WidgetCenter.shared.reloadAllTimelines()
                }
                songChanged(to: current, force: true)
                try await updateCatalog(playlists: playlists, token: token)
            } catch {
                log.error("Sync failed: \(error.localizedDescription, privacy: .public)")
                // Nothing to report once the user has disconnected.
                guard status == .connected else { return }
                if case SpotifyAPI.Failure.loginExpired = error { disconnect(keepingDiary: true) }
                message = error.localizedDescription
            }
        }
    }

    private func collections(plays: [SpotifyAPI.Play]?, playlists: [SpotifyAPI.RemoteItem]?, token: String) async throws -> Collections? {
        guard hasExtraAccess else { return nil }
        var seen: Set<String> = []
        let recent = plays?.map(\.album).filter { seen.insert($0.uri).inserted }.prefix(Collections.count)
        async let artists = available("top artists") { try await SpotifyAPI.top("artists", token: token) }
        async let tracks = available("top tracks") { try await SpotifyAPI.top("tracks", token: token) }
        return try await Collections(playlists: items(from: playlists.map { Array($0.prefix(Collections.count)) }), recent: items(from: recent.map(Array.init)),
                                     topArtists: items(from: artists), topTracks: items(from: tracks))
    }

    /// Nil when Spotify refuses one feature, so the others still work.
    private func available<T>(_ name: String, _ load: () async throws -> T) async throws -> T? {
        do {
            return try await load()
        } catch let error as SpotifyAPI.Failure {
            if case .loginExpired = error { throw error }
            log.error("No \(name, privacy: .public): \(error.localizedDescription, privacy: .public)")
            return nil
        } catch let error as DecodingError {
            log.error("Unexpected answer for \(name, privacy: .public): \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    /// Loads what the widgets show about a song: its album, like and queue.
    func songChanged(to state: NowPlaying, force: Bool = false) {
        let trackChanged = state.trackID != current.trackID
        current = state
        guard status == .connected, state.status != .stopped, trackChanged || force else { return }

        var album = SharedStore.loadAlbum().flatMap { $0.matches(state) ? $0 : nil }
        self.album = album
        if trackChanged { isLiked = nil }
        if trackChanged, album != nil, album?.pageShift != 0 {
            album?.pageShift = 0
            publish(album!)
        }
        detailsTask?.cancel()
        detailsTask = Task {
            // Skipping quickly through songs should not load each one.
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            do {
                let token = try await accessToken()
                var details = SongDetails(trackID: state.trackID)
                var newAlbum: Album?
                if album == nil { newAlbum = try await available("album") { try await SpotifyAPI.album(ofTrack: state.trackID, token: token) } ?? nil }
                if hasExtraAccess {
                    async let liked = available("like") { try await SpotifyAPI.isLiked(state.trackID, token: token) }
                    async let queue = available("queue") { try await SpotifyAPI.queue(token: token) }
                    async let context = available("context") { try await SpotifyAPI.context(token: token) }
                    details.contextURI = try await context ?? nil
                    details.isAdded = canEditPlaylists && quickPlaylist != nil ? lastAdded == state.trackID : nil
                    details.isLiked = try await liked
                    details.queue = try await queue?.map { .init(uri: $0.uri, title: $0.name, artist: $0.artistNames) }
                }
                guard !Task.isCancelled, status == .connected else { return }
                log.notice("Song details: album \((newAlbum ?? album)?.tracks.count ?? 0) tracks, liked \(details.isLiked.map(String.init) ?? "unknown", privacy: .public), queue \(details.queue?.count ?? -1)")
                isLiked = details.isLiked
                if let newAlbum { self.album = newAlbum }
                guard newAlbum != nil || details != SharedStore.loadDetails() else { return }
                if let newAlbum { try SharedStore.saveAlbum(newAlbum) }
                try SharedStore.saveDetails(details)
                WidgetCenter.shared.reloadAllTimelines()
                ControlCenter.shared.reloadAllControls()
            } catch {
                guard !Task.isCancelled else { return }
                log.error("Could not load song details: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    /// Shows the new state at once, and takes it back if Spotify refuses.
    func toggleLike() {
        guard status == .connected, hasExtraAccess, current.status != .stopped,
              var details = SharedStore.loadDetails(), details.trackID == current.trackID, let wasLiked = details.isLiked else { return }
        func show(_ liked: Bool) {
            defer { ControlCenter.shared.reloadAllControls() }
            details.isLiked = liked
            isLiked = liked
            try? SharedStore.saveDetails(details)
            WidgetCenter.shared.reloadAllTimelines()
        }
        show(!wasLiked)
        Task {
            do {
                try await SpotifyAPI.setLiked(!wasLiked, details.trackID, token: accessToken())
                log.notice("Liked: \(!wasLiked)")
            } catch {
                log.error("Could not change the like: \(error.localizedDescription, privacy: .public)")
                if SharedStore.loadDetails()?.trackID == details.trackID { show(wasLiked) }
            }
        }
    }

    func turnPage(_ request: PageRequest) {
        guard var album = SharedStore.loadAlbum() else { return }
        album.pageShift += request == .next ? 1 : -1
        publish(album)
    }

    private func publish(_ album: Album) {
        guard (try? SharedStore.saveAlbum(album)) != nil else { return }
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func items(from remote: [SpotifyAPI.RemoteItem]?) async -> [Library.Item]? {
        guard let remote else { return nil }
        return await download(remote)
    }

    private func download(_ remote: [SpotifyAPI.RemoteItem]) async -> [Library.Item] {
        var result: [Library.Item] = []
        for item in remote {
            let artwork: ArtworkCache.Artwork? = if let url = item.coverURL { await ArtworkCache.artwork(for: url, maxPixels: 360) } else { nil }
            result.append(.init(uri: item.uri, title: item.name, artist: item.artistNames, artworkFile: artwork?.file, palette: artwork?.palette))
        }
        return result
    }

    private func accessToken() async throws -> String {
        if let access, access.expires > .now { return access.token }
        if let renewal { return try await renewal.value }
        let task = Task { try await renewAccess() }
        renewal = task
        defer { renewal = nil }
        return try await task.value
    }

    private func renewAccess() async throws -> String {
        if keychainWasRefused { throw SpotifyAPI.Failure.keychainRefused }
        let login = loginCount
        do {
            let known = if let refreshToken { refreshToken } else { try await savedRefreshToken(login: login) }
            let tokens = try await SpotifyAPI.tokens(clientID: clientID, refreshToken: known)
            guard login == loginCount else { throw SpotifyAPI.Failure.loginExpired }
            try await store(tokens)
            return tokens.access_token
        } catch {
            // The user may have logged in again while this waited for an answer.
            if login != loginCount, let access { return access.token }
            throw error
        }
    }

    private func savedRefreshToken(login: Int) async throws -> String {
        // Off the main thread: the keychain may stop to ask the user.
        switch await Task.detached(operation: { Keychain.load() }).value {
        case .token(let token):
            // Saved again after its first use, so that this version owns the item.
            if login == loginCount { (refreshToken, refreshTokenIsSaved) = (token, false) }
            return token
        case .missing: throw SpotifyAPI.Failure.loginExpired
        case .refused:
            keychainWasRefused = login == loginCount
            throw SpotifyAPI.Failure.keychainRefused
        }
    }

    /// Spotify may replace the refresh token on every use, so always keep the newest.
    private func store(_ tokens: SpotifyAPI.Tokens) async throws {
        access = (tokens.access_token, .now.addingTimeInterval(tokens.expires_in - 60))
        if let scope = tokens.scope {
            let granted = Set(scope.split(separator: " ").map(String.init))
            hasExtraAccess = granted.isSuperset(of: SpotifyAPI.extraScopes)
            canEditPlaylists = granted.isSuperset(of: SpotifyAPI.playlistScopes)
        }
        if let newest = tokens.refresh_token, newest != refreshToken { (refreshToken, refreshTokenIsSaved) = (newest, false) }
        guard let refreshToken, !refreshTokenIsSaved else { return }
        let saved = await Task.detached { Keychain.save(refreshToken) }.value
        if saved { log.notice("Saved the login to the keychain") } else { log.error("Could not save the login to the keychain") }
        // Spotify may have sent a newer one meanwhile.
        if self.refreshToken == refreshToken { refreshTokenIsSaved = saved }
    }
}
