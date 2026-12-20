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
    private var albumTask: Task<Void, Never>?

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
            status = .disconnected
            message = "Spotify login was cancelled."
            return
        }
        Task {
            do {
                try await store(SpotifyAPI.tokens(clientID: clientID, code: code, verifier: login.verifier))
                status = .connected
                sync()
            } catch {
                status = .disconnected
                message = error.localizedDescription
            }
        }
    }

    func disconnect() {
        Keychain.delete()
        access = nil
        status = .disconnected
        message = nil
        SharedStore.removeAccountData()
        WidgetCenter.shared.reloadAllTimelines()
    }

    func sync() {
        guard status == .connected, !isSyncing else { return }
        isSyncing = true
        Task {
            defer { isSyncing = false }
            do {
                let token = try await accessToken()
                async let albums = SpotifyAPI.savedAlbums(token: token)
                async let tracks = SpotifyAPI.likedTracks(token: token)
                let library = try await Library(albums: items(from: albums), tracks: items(from: tracks))
                guard status == .connected else { return }
                message = nil
                showAlbum(of: current)
                log.notice("Synced \(library.albums.count) albums, \(library.tracks.count) tracks")
                guard library != SharedStore.loadLibrary() else { return }
                try SharedStore.saveLibrary(library)
                WidgetCenter.shared.reloadAllTimelines()
            } catch {
                log.error("Sync failed: \(error.localizedDescription, privacy: .public)")
                if case SpotifyAPI.Failure.loginExpired = error { disconnect() }
                message = error.localizedDescription
            }
        }
    }

    /// Keeps the track list on the album of the current song.
    func showAlbum(of state: NowPlaying) {
        let trackChanged = state.trackID != current.trackID
        current = state
        guard status == .connected, state.status != .stopped else { return }
        if var album = SharedStore.loadAlbum(), album.matches(state) {
            guard trackChanged, album.pageShift != 0 else { return }
            album.pageShift = 0
            publish(album)
            return
        }
        albumTask?.cancel()
        albumTask = Task {
            do {
                let album = try await SpotifyAPI.album(ofTrack: state.trackID, token: accessToken())
                guard let album, !Task.isCancelled, status == .connected else { return }
                log.notice("Album has \(album.tracks.count) tracks, contains current song: \(album.matches(state))")
                publish(album)
            } catch {
                guard !Task.isCancelled else { return }
                log.error("Could not load the album: \(error.localizedDescription, privacy: .public)")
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

    private func items(from remote: [SpotifyAPI.RemoteItem]) async -> [Library.Item] {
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
        guard let refreshToken = tokens.refresh_token else { return }
        let saved = await Task.detached { Keychain.save(refreshToken) }.value
        if !saved { log.error("Could not save the login to the keychain") }
    }
}
