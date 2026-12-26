import AppKit
import OSLog
import WidgetKit

/// Watches the Spotify app, publishes its state to the widget and runs commands.
@MainActor @Observable
final class SpotifyBridge {
    enum Permission { case unknown, granted, denied }

    private(set) var state = NowPlaying.stopped {
        didSet { onChange?(state) }
    }
    var onChange: ((NowPlaying) -> Void)?
    var onPageRequest: ((PageRequest) -> Void)?
    var onLike: (() -> Void)?
    var onAddToPlaylist: (() -> Void)?
    private(set) var permission = Permission.unknown

    private let log = Logger(subsystem: Identifiers.hostApp, category: "bridge")
    private let store = SharedStore.standard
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
        center.addObserver(
            self, selector: #selector(playbackChanged(_:)),
            name: .init("com.spotify.client.PlaybackStateChanged"),
            object: nil, suspensionBehavior: .deliverImmediately)
        for command in PlaybackCommand.allCases {
            center.addObserver(
                self, selector: #selector(commandReceived(_:)),
                name: command.notification,
                object: nil, suspensionBehavior: .deliverImmediately)
        }
        center.addObserver(
            self, selector: #selector(playItemRequested(_:)),
            name: PlayItemRequest.notification,
            object: nil, suspensionBehavior: .deliverImmediately)
        for request in PageRequest.allCases {
            center.addObserver(
                self, selector: #selector(pageRequested(_:)),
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
        announced = NowPlaying(
            status: status,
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
        if command == .like {
            onLike?()
            return
        }
        if command == .addToPlaylist {
            onAddToPlaylist?()
            return
        }
        guard let source = SpotifyScript.source(for: command, volume: state.volume) else { return }
        guard spotifyIsRunning else { return openSpotify() }
        guard permission == .granted else { return requestPermission() }
        run(source)
        switch command {
        // Spotify announces these itself, which replaces this refresh. Reading
        // any sooner would publish the old state.
        case .playPause, .next, .previous: scheduleRefresh(after: .milliseconds(1200))
        // Spotify stays silent about the others.
        default: scheduleRefresh(after: .milliseconds(150))
        }
    }

    func pause() {
        guard spotifyIsRunning, permission == .granted else { return }
        run(SpotifyScript.pause)
        scheduleRefresh(after: .milliseconds(1200))
    }

    func seek(to seconds: Double) {
        guard spotifyIsRunning, permission == .granted else { return }
        run(SpotifyScript.seek(to: seconds))
        scheduleRefresh(after: .milliseconds(150))
    }

    func setVolume(_ volume: Int) {
        guard spotifyIsRunning, permission == .granted else { return }
        run(SpotifyScript.setVolume(volume))
        scheduleRefresh(after: .milliseconds(150))
    }

    @objc private func playItemRequested(_ note: Notification) {
        // Any process can post this, so only accept items the widgets show.
        guard let uri = note.object as? String, store.shows(uri) else { return }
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

    private func play(_ uri: String) {
        guard let source = SpotifyScript.play(uri, in: store.albumContaining(uri)?.uri) else { return }
        run(source)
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
        guard !Task.isCancelled, store.loadState()?.looksSame(as: next) != true else {
            if !Task.isCancelled { state = next }
            return
        }
        do {
            try store.saveState(next)
            state = next
            ArtworkCache.prune(inUse: store.artworkInUse.union([next.artworkFile].compactMap { $0 }))
            WidgetCenter.shared.reloadAllTimelines()
            ControlCenter.shared.reloadAllControls()
            log.notice("Published \(next.status.rawValue, privacy: .public), artwork: \(next.artworkFile != nil)")
        } catch {
            log.error("Could not save state: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func readSpotify() -> (NowPlaying, URL?)? {
        run(SpotifyScript.readSong).flatMap { SpotifyScript.song(in: $0) }
    }

    @discardableResult
    private func run(_ source: String) -> NSAppleEventDescriptor? {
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
                let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation")
            {
                NSWorkspace.shared.open(url)
            }
            scheduleRefresh()
        }
    }
}
