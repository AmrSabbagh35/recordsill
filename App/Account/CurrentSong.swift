import Foundation
import OSLog

/// What the account knows about the song now playing: its album, whether it is
/// liked, and what comes next.
@MainActor @Observable
final class CurrentSong {
    private(set) var album: Album?
    /// Nil while unknown.
    private(set) var isLiked: Bool?
    /// The last song added, so that adding twice takes a deliberate choice.
    private(set) var lastAdded: String?
    /// Where the widget's add button puts songs.
    var quickPlaylist: String? {
        didSet {
            services.defaults.set(quickPlaylist, forKey: "quickPlaylist")
            lastAdded = nil
            reload()
        }
    }
    /// Without an account there is nothing to load.
    var isConnected = false
    var onFailure: ((Error) -> Void)?

    private let services: AccountServices
    private let login: SpotifyLogin
    private let log = Logger(subsystem: Identifiers.hostApp, category: "account")
    private var state = NowPlaying.stopped
    private var loading: Task<Void, Never>?

    private var api: SpotifyAPI { services.api }
    private var store: SharedStore { services.store }

    init(_ services: AccountServices, login: SpotifyLogin) {
        self.services = services
        self.login = login
        quickPlaylist = services.defaults.string(forKey: "quickPlaylist")
    }

    func forget() {
        isConnected = false
        loading?.cancel()
        quickPlaylist = nil
        isLiked = nil
        album = nil
    }

    // MARK: Loading

    func changed(to state: NowPlaying) {
        let isNew = state.trackID != self.state.trackID
        self.state = state
        guard isConnected, isNew, state.status != .stopped else { return }
        isLiked = nil
        // The page the user turned to belonged to the song before.
        if var album = store.loadAlbum(), album.matches(state), album.pageShift != 0 {
            album.pageShift = 0
            publish(album)
        }
        reload()
    }

    /// Loads what the widgets show about the song.
    func reload() {
        guard isConnected, state.status != .stopped else { return }
        let state = state
        album = store.loadAlbum().flatMap { $0.matches(state) ? $0 : nil }
        loading?.cancel()
        loading = Task {
            // Skipping quickly through songs should not load each one.
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            do {
                try await load(state)
            } catch {
                guard !Task.isCancelled else { return }
                log.error("Could not load song details: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    private func load(_ state: NowPlaying) async throws {
        let api = api
        let token = try await login.accessToken()
        var newAlbum: Album?
        if album == nil {
            newAlbum =
                try await SpotifyAPI.ifAvailable("album") { try await api.album(ofTrack: state.trackID, token: token) } ?? nil
        }
        let details = try await details(of: state.trackID, token: token)
        guard !Task.isCancelled, isConnected else { return }
        log.notice(
            """
            Song details: album \((newAlbum ?? self.album)?.tracks.count ?? 0) tracks, \
            liked \(details.isLiked.map(String.init) ?? "unknown", privacy: .public), queue \(details.queue?.count ?? -1)
            """)
        isLiked = details.isLiked
        guard newAlbum != nil || details != store.loadDetails() else { return }
        if let newAlbum {
            album = newAlbum
            try store.saveAlbum(newAlbum)
        }
        try store.saveDetails(details)
        services.reloadWidgets()
        services.reloadControls()
    }

    private func details(of song: String, token: String) async throws -> SongDetails {
        var details = SongDetails(trackID: song)
        guard login.hasExtraAccess else { return details }
        let api = api
        async let liked = SpotifyAPI.ifAvailable("like") { try await api.isLiked(song, token: token) }
        async let queue = SpotifyAPI.ifAvailable("queue") { try await api.queue(token: token) }
        async let context = SpotifyAPI.ifAvailable("context") { try await api.context(token: token) }
        details.contextURI = try await context ?? nil
        details.isAdded = login.canEditPlaylists && quickPlaylist != nil ? lastAdded == song : nil
        details.isLiked = try await liked
        details.queue = try await queue?.map(\.plainItem)
        return details
    }

    // MARK: Changing

    /// Shows the new state at once, and takes it back if Spotify refuses.
    func toggleLike() {
        guard isConnected, login.hasExtraAccess, state.status != .stopped,
            let details = store.loadDetails(), details.trackID == state.trackID, let wasLiked = details.isLiked
        else { return }
        show(isLiked: !wasLiked, in: details)
        Task {
            do {
                try await api.setLiked(!wasLiked, details.trackID, token: login.accessToken())
                log.notice("Liked: \(!wasLiked)")
            } catch {
                log.error("Could not change the like: \(error.localizedDescription, privacy: .public)")
                if store.loadDetails()?.trackID == details.trackID { show(isLiked: wasLiked, in: details) }
            }
        }
    }

    private func show(isLiked: Bool, in details: SongDetails) {
        var details = details
        details.isLiked = isLiked
        self.isLiked = isLiked
        try? store.saveDetails(details)
        services.reloadWidgets()
        services.reloadControls()
    }

    /// Adds the song to the chosen playlist, unless told otherwise.
    func add(to playlist: String? = nil) {
        guard isConnected, login.canEditPlaylists, state.status != .stopped, state.trackID.hasPrefix("spotify:track:"),
            let target = playlist ?? quickPlaylist
        else { return }
        let song = state.trackID
        // A second press of the widget's button should not add it twice.
        if playlist == nil, let details = store.loadDetails(), details.trackID == song, details.isAdded == true { return }
        Task {
            do {
                try await api.add(song, toPlaylist: target, token: login.accessToken())
                log.notice("Added the song to a playlist")
                lastAdded = song
                guard target == quickPlaylist, var details = store.loadDetails(), details.trackID == song else { return }
                details.isAdded = true
                try store.saveDetails(details)
                services.reloadWidgets()
            } catch {
                log.error("Could not add to the playlist: \(error.localizedDescription, privacy: .public)")
                onFailure?(error)
            }
        }
    }

    func turnPage(_ request: PageRequest) {
        guard var album = store.loadAlbum() else { return }
        album.pageShift += request == .next ? 1 : -1
        publish(album)
    }

    private func publish(_ album: Album) {
        guard (try? store.saveAlbum(album)) != nil else { return }
        services.reloadWidgets()
    }
}
