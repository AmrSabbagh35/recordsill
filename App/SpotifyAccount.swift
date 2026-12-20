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
    private var timer: Timer?
    private var current = NowPlaying.stopped
    private var detailsTask: Task<Void, Never>?
    /// Whether the current song is liked; nil while unknown.
    @Published private(set) var isLiked: Bool?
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
                try await store(SpotifyAPI.tokens(clientID: clientID, code: code, verifier: login.verifier))
                status = .connected
                sync()
            } catch {
                status = SharedStore.loadLibrary() == nil ? .disconnected : .connected
                message = error.localizedDescription
            }
        }
    }

    func disconnect() {
        Keychain.delete()
        access = nil
        hasExtraAccess = false
        isLiked = nil
        album = nil
        status = .disconnected
        message = nil
        SharedStore.removeAccountData()
        WidgetCenter.shared.reloadAllTimelines()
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
                let collections = try await collections(token: token)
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
            } catch {
                log.error("Sync failed: \(error.localizedDescription, privacy: .public)")
                if case SpotifyAPI.Failure.loginExpired = error { disconnect() }
                message = error.localizedDescription
            }
        }
    }

    private func collections(token: String) async throws -> Collections? {
        guard hasExtraAccess else { return nil }
        async let playlists = available("playlists") { try await SpotifyAPI.playlists(token: token) }
        async let recent = available("recently played") { try await SpotifyAPI.recentAlbums(token: token) }
        async let artists = available("top artists") { try await SpotifyAPI.top("artists", token: token) }
        async let tracks = available("top tracks") { try await SpotifyAPI.top("tracks", token: token) }
        return try await Collections(playlists: items(from: playlists), recent: items(from: recent),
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
        // Off the main thread: the keychain may stop to ask the user.
        guard let refreshToken = await Task.detached(operation: { Keychain.load() }).value else {
            throw SpotifyAPI.Failure.loginExpired
        }
        let tokens = try await SpotifyAPI.tokens(clientID: clientID, refreshToken: refreshToken)
        try await store(tokens)
        return tokens.access_token
    }

    /// Spotify may replace the refresh token on every use, so always keep the newest.
    private func store(_ tokens: SpotifyAPI.Tokens) async throws {
        access = (tokens.access_token, .now.addingTimeInterval(tokens.expires_in - 60))
        if let scope = tokens.scope {
            hasExtraAccess = Set(SpotifyAPI.extraScopes).isSubset(of: scope.split(separator: " ").map(String.init))
        }
        guard let refreshToken = tokens.refresh_token else { return }
        let saved = await Task.detached { Keychain.save(refreshToken) }.value
        if !saved { log.error("Could not save the login to the keychain") }
    }
}
