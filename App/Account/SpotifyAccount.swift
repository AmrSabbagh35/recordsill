import AppKit
import OSLog

/// The user's Spotify account: whether it is connected, and keeping the
/// widgets' library up to date while it is.
@MainActor @Observable
final class SpotifyAccount {
    enum Status { case disconnected, waitingForBrowser, connected }

    let login: SpotifyLogin
    let song: CurrentSong
    private(set) var status = Status.disconnected {
        didSet { song.isConnected = status == .connected }
    }
    private(set) var message: String?
    private(set) var isSyncing = false
    private(set) var diaryDays: Int
    /// Playlists the user made, which songs can be added to.
    private(set) var ownPlaylists: [Library.Item] = []

    private let services: AccountServices
    private let loader: LibraryLoader
    private let log = Logger(subsystem: Identifiers.hostApp, category: "account")
    private var timer: Timer?

    init(_ services: AccountServices = AccountServices()) {
        self.services = services
        login = SpotifyLogin(services)
        song = CurrentSong(services, login: login)
        loader = LibraryLoader(services)
        diaryDays = services.store.loadDiary()?.days.count ?? 0
        song.onFailure = { [weak self] in self?.message = $0.localizedDescription }
    }

    /// Logins from before the extra features lack the access they need.
    var needsReconnect: Bool { status == .connected && !login.hasExtraAccess }

    /// The library file only exists while an account is connected.
    private var savedStatus: Status { services.store.loadLibrary() == nil ? .disconnected : .connected }

    func start() {
        status = savedStatus
        sync()
        timer = .scheduledTimer(withTimeInterval: 30 * 60, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.sync() }
        }
    }

    // MARK: Connecting

    func connect() {
        guard login.clientIDIsValid else { return }
        message = nil
        status = .waitingForBrowser
        NSWorkspace.shared.open(login.begin())
    }

    /// Takes the answer the browser sends back.
    func finishLogin(with url: URL) async {
        do {
            switch try await login.finish(with: url) {
            case .ignored: break
            case .cancelled:
                // Cancelling a reconnect leaves the earlier login working.
                status = savedStatus
                message = "Spotify login was cancelled."
            case .finished:
                status = .connected
                sync()
            }
        } catch {
            status = savedStatus
            message = error.localizedDescription
        }
    }

    /// The diary cannot be loaded again, so it only goes when the user disconnects.
    func disconnect(keepingDiary: Bool = false) {
        status = .disconnected
        login.forget()
        song.forget()
        ownPlaylists = []
        if !keepingDiary { diaryDays = 0 }
        message = nil
        services.store.removeAccountData(keepingDiary: keepingDiary)
        services.reloadWidgets()
    }

    // MARK: Library

    func sync() {
        guard status == .connected, !isSyncing else { return }
        isSyncing = true
        Task {
            defer { isSyncing = false }
            do {
                try await loadEverything()
            } catch {
                log.error("Sync failed: \(error.localizedDescription, privacy: .public)")
                // Nothing to report once the user has disconnected.
                guard status == .connected else { return }
                if case SpotifyAPI.Failure.loginExpired = error { disconnect(keepingDiary: true) }
                message = error.localizedDescription
            }
        }
    }

    private func loadEverything() async throws {
        let token = try await login.accessToken()
        let snapshot = try await loader.load(token: token, hasExtraAccess: login.hasExtraAccess)
        let diary = await loader.loadDiary(adding: snapshot.plays ?? [])
        // Disconnecting meanwhile must not bring anything back.
        guard status == .connected else { return }
        message = nil
        try loader.save(diary)
        diaryDays = diary.days.count
        try loader.save(snapshot)
        song.reload()

        // Last, because the first time the catalog takes a while.
        let playlists = try await loader.ownPlaylists(among: snapshot.playlists ?? [], token: token)
        guard status == .connected else { return }
        ownPlaylists = playlists
        let catalog = try await loader.loadCatalog(playlists: snapshot.playlists, token: token)
        guard status == .connected else { return }
        try loader.save(catalog)
    }

    func search(_ text: String) async throws -> [Library.Item] {
        guard status == .connected else { return [] }
        return try await services.api.search(text, token: login.accessToken()).map(\.plainItem)
    }

    func clearDiary() {
        // Keeps the time of the last play, so old plays are not imported again.
        guard let last = services.store.loadDiary()?.lastPlay else { return }
        try? services.store.saveDiary(Diary(lastPlay: last))
        diaryDays = 0
        services.reloadWidgets()
    }
}
