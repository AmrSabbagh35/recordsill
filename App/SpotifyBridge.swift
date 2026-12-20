import AppKit
import OSLog
import WidgetKit

/// Watches the Spotify app, publishes its state to the widget and runs commands.
@MainActor
final class SpotifyBridge: ObservableObject {
    enum Permission { case unknown, granted, denied }

    @Published private(set) var state = NowPlaying.stopped {
        didSet { onChange?(state) }
    }
    var onChange: ((NowPlaying) -> Void)?
    var onPageRequest: ((PageRequest) -> Void)?
    var onLike: (() -> Void)?
    var onAddToPlaylist: (() -> Void)?
    @Published private(set) var permission = Permission.unknown

    private let log = Logger(subsystem: Identifiers.hostApp, category: "bridge")
    private var refreshTask: Task<Void, Never>?
    /// Last state Spotify announced; used until AppleScript access is granted.
    private var announced: NowPlaying?
    /// Item to play once Spotify has finished launching.
    private var pendingURI: String?

    private var spotifyIsRunning: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: Identifiers.spotify).isEmpty
    }

    func start() {
        let center = DistributedNotificationCenter.default()
        // .deliverImmediately: a background app would otherwise get these late.
        center.addObserver(self, selector: #selector(playbackChanged(_:)),
                           name: .init("com.spotify.client.PlaybackStateChanged"),
                           object: nil, suspensionBehavior: .deliverImmediately)
        for command in PlaybackCommand.allCases {
            center.addObserver(self, selector: #selector(commandReceived(_:)),
                               name: command.notification,
                               object: nil, suspensionBehavior: .deliverImmediately)
        }
        center.addObserver(self, selector: #selector(playItemRequested(_:)),
                           name: PlayItemRequest.notification,
                           object: nil, suspensionBehavior: .deliverImmediately)
        for request in PageRequest.allCases {
            center.addObserver(self, selector: #selector(pageRequested(_:)),
                               name: request.notification,
                               object: nil, suspensionBehavior: .deliverImmediately)
        }
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(
                self, selector: #selector(appsChanged(_:)), name: name, object: nil)
        }
        WidgetCenter.shared.reloadAllTimelines()
        requestPermission()
        scheduleRefresh()
    }

    func stop() {
        refreshTask?.cancel()
        WidgetCenter.shared.reloadAllTimelines()
    }

    func openSpotify() {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: Identifiers.spotify) else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: .init())
    }

    // MARK: Events

    @objc private func playbackChanged(_ note: Notification) {
        let info = note.userInfo ?? [:]
        let status = NowPlaying.Status(rawValue: (info["Player State"] as? String ?? "").lowercased()) ?? .stopped
        log.notice("Spotify announced \(status.rawValue, privacy: .public)")
        announced = NowPlaying(status: status,
                               trackID: info["Track ID"] as? String ?? "",
                               title: info["Name"] as? String ?? "",
                               artist: info["Artist"] as? String ?? "",
                               album: info["Album"] as? String ?? "")
        scheduleRefresh()
    }

    @objc private func commandReceived(_ note: Notification) {
        guard let command = PlaybackCommand.allCases.first(where: { $0.notification == note.name }) else { return }
        perform(command)
    }

    func perform(_ command: PlaybackCommand) {
        log.notice("Command \(command.rawValue, privacy: .public)")
        if command == .like { onLike?(); return }
        if command == .addToPlaylist { onAddToPlaylist?(); return }
        guard spotifyIsRunning else { return openSpotify() }
        guard permission == .granted else { return requestPermission() }
        let action = switch command {
        case .playPause: "playpause"
        case .next: "next track"
        case .previous: "previous track"
        case .shuffle: "set shuffling to not shuffling"
        case .repeat: "set repeating to not repeating"
        case .volumeUp: "set sound volume to \(min((state.volume ?? 50) + 10, 100))"
        case .volumeDown: "set sound volume to \(max((state.volume ?? 50) - 10, 0))"
        case .like, .addToPlaylist: ""
        }
        // A block, not a one-line tell, so that "shuffling" is read from Spotify.
        _ = runScript("tell application id \"\(Identifiers.spotify)\"\n\(action)\nend tell")
        switch command {
        case .playPause, .next, .previous:
            // Spotify announces the change itself, which replaces this refresh.
            // Reading any sooner would publish the old state.
            scheduleRefresh(after: .milliseconds(1200))
        default:
            // Spotify stays silent about these.
            scheduleRefresh(after: .milliseconds(150))
        }
    }

    func pause() {
        guard spotifyIsRunning, permission == .granted else { return }
        _ = runScript("tell application id \"\(Identifiers.spotify)\" to pause")
        scheduleRefresh(after: .milliseconds(1200))
    }

    func seek(to seconds: Double) {
        guard spotifyIsRunning, permission == .granted else { return }
        _ = runScript("tell application id \"\(Identifiers.spotify)\" to set player position to \(Int(seconds))")
        scheduleRefresh(after: .milliseconds(150))
    }

    func setVolume(_ volume: Int) {
        guard spotifyIsRunning, permission == .granted else { return }
        _ = runScript("tell application id \"\(Identifiers.spotify)\" to set sound volume to \(min(max(volume, 0), 100))")
        scheduleRefresh(after: .milliseconds(150))
    }

    @objc private func playItemRequested(_ note: Notification) {
        // Any process can post this, so only accept items the widgets show.
        guard let uri = note.object as? String,
              SharedStore.loadLibrary()?.contains(uri: uri) == true || albumContaining(uri) != nil
                || SharedStore.loadCollections()?.all.contains(where: { $0.uri == uri }) == true
                || ((SharedStore.loadCatalog().map { $0.pickable + $0.tracks })?.contains(where: { $0.uri == uri }) == true)
                || SharedStore.loadDiary()?.days.values.joined().contains(where: { $0.uri == uri }) == true
                || SharedStore.loadDetails()?.queue?.contains(where: { $0.uri == uri }) == true else { return }
        playItem(uri)
    }

    /// Plays an album, playlist, artist or song, opening Spotify if needed.
    func playItem(_ uri: String) {
        log.notice("Play \(uri, privacy: .public)")
        if spotifyIsRunning, permission == .granted {
            play(uri)
        } else {
            pendingURI = uri
            spotifyIsRunning ? requestPermission() : openSpotify()
        }
    }

    @objc private func pageRequested(_ note: Notification) {
        guard let request = PageRequest.allCases.first(where: { $0.notification == note.name }) else { return }
        onPageRequest?(request)
    }

    private func albumContaining(_ uri: String) -> Album? {
        SharedStore.loadAlbum().flatMap { album in album.tracks.contains { $0.uri == uri } ? album : nil }
    }

    private func play(_ uri: String) {
        // The address goes into a script, so it must be nothing but an address.
        guard uri.wholeMatch(of: /spotify:(track|album|playlist|artist):[A-Za-z0-9]+/) != nil else { return }
        // Within its album, so the album carries on when the song ends.
        let context = albumContaining(uri).map { " in context \"\($0.uri)\"" } ?? ""
        _ = runScript("tell application id \"\(Identifiers.spotify)\" to play track \"\(uri)\"\(context)")
        scheduleRefresh(after: .milliseconds(1200))
    }

    /// A freshly launched Spotify ignores commands for a few seconds.
    private func playPendingItem() {
        guard let uri = pendingURI else { return }
        pendingURI = nil
        Task {
            for _ in 0..<8 {
                play(uri)
                try? await Task.sleep(for: .seconds(1.5))
                if let (track, _) = readSpotify(), track.status == .playing { break }
            }
        }
    }

    @objc private func appsChanged(_ note: Notification) {
        let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        guard app?.bundleIdentifier == Identifiers.spotify else { return }
        if note.name == NSWorkspace.didLaunchApplicationNotification {
            requestPermission()
        } else {
            announced = nil
        }
        scheduleRefresh()
    }

    // MARK: State

    /// Spotify often sends several notifications per change, so wait a moment
    /// and publish once: each publish costs a widget reload.
    private func scheduleRefresh(after delay: Duration = .milliseconds(200)) {
        refreshTask?.cancel()
        refreshTask = Task {
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            await refresh()
        }
    }

    private func refresh() async {
        var next = NowPlaying.stopped
        if spotifyIsRunning {
            if permission == .granted, let (track, artworkURL) = readSpotify() {
                next = track
                if let artworkURL, let artwork = await ArtworkCache.artwork(for: artworkURL, maxPixels: 512) {
                    next.artworkFile = artwork.file
                    next.palette = artwork.palette
                }
            } else if let announced {
                next = announced
            }
        }
        guard !Task.isCancelled, SharedStore.load()?.looksSame(as: next) != true else {
            if !Task.isCancelled { state = next }
            return
        }
        do {
            try SharedStore.save(next)
            state = next
            ArtworkCache.prune(inUse: SharedStore.artworkInUse.union([next.artworkFile].compactMap { $0 }))
            WidgetCenter.shared.reloadAllTimelines()
            ControlCenter.shared.reloadAllControls()
            log.notice("Published \(next.status.rawValue, privacy: .public), artwork: \(next.artworkFile != nil)")
        } catch {
            log.error("Could not save state: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func readSpotify() -> (NowPlaying, URL?)? {
        let source = """
        tell application id "\(Identifiers.spotify)"
            if player state is playing then
                set s to "playing"
            else if player state is paused then
                set s to "paused"
            else
                return {"stopped"}
            end if
            set t to current track
            return {s, id of t, name of t, artist of t, album of t, artwork url of t, player position, duration of t, shuffling, repeating, sound volume}
        end tell
        """
        guard let result = runScript(source), result.numberOfItems > 0 else { return nil }
        func item(_ index: Int) -> String { result.atIndex(index)?.stringValue ?? "" }
        guard result.numberOfItems == 11, let status = NowPlaying.Status(rawValue: item(1)) else { return (.stopped, nil) }
        var track = NowPlaying(status: status, trackID: item(2), title: item(3), artist: item(4), album: item(5))
        track.position = result.atIndex(7)?.doubleValue
        // Spotify's dictionary says seconds, but it reports milliseconds.
        track.duration = result.atIndex(8).map { $0.doubleValue / 1000 }
        track.asOf = .now
        track.isShuffling = result.atIndex(9)?.booleanValue
        track.isRepeating = result.atIndex(10)?.booleanValue
        track.volume = result.atIndex(11).map { Int($0.int32Value) }
        return (track, URL(string: item(6)))
    }

    private func runScript(_ source: String) -> NSAppleEventDescriptor? {
        var error: NSDictionary?
        let result = NSAppleScript(source: source)?.executeAndReturnError(&error)
        if let error {
            log.error("AppleScript error \(error[NSAppleScript.errorNumber] as? Int ?? 0)")
            return nil
        }
        return result
    }

    // MARK: Permission

    /// macOS shows its Automation prompt the first time. The call blocks until
    /// the user answers, so it runs off the main thread.
    func requestPermission(openSettingsIfDenied: Bool = false) {
        guard spotifyIsRunning else { return }
        Task {
            let status = await Task.detached { () -> OSStatus in
                let target = NSAppleEventDescriptor(bundleIdentifier: Identifiers.spotify)
                return AEDeterminePermissionToAutomateTarget(target.aeDesc, typeWildCard, typeWildCard, true)
            }.value
            log.notice("Automation permission status \(status)")
            switch status {
            case noErr:
                permission = .granted
                playPendingItem()
            case OSStatus(errAEEventNotPermitted): permission = .denied
            default: permission = .unknown
            }
            if permission == .denied, openSettingsIfDenied,
               let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation") {
                NSWorkspace.shared.open(url)
            }
            scheduleRefresh()
        }
    }
}
