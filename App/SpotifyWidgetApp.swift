import AppKit
import SwiftUI

/// Menu bar app. It stays running so it can hear Spotify's track changes and
/// carry out the widget's button presses.
@main
struct SpotifyWidgetApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra("Spotify Widget", systemImage: "music.note") {
            PlayerPanel(bridge: delegate.bridge, account: delegate.account, sleepTimer: delegate.sleepTimer, openSettings: delegate.showSettings)
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let bridge = SpotifyBridge()
    let account = SpotifyAccount()
    let hotKeys = HotKeys()
    let sleepTimer = SleepTimer()
    /// For shortcuts and Siri, which have no other way to reach the app.
    static weak var shared: AppDelegate?
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Self.shared = self
        bridge.onChange = { [account, sleepTimer] in
            account.songChanged(to: $0)
            sleepTimer.songChanged(to: $0)
        }
        bridge.onAddToPlaylist = { [account] in account.addCurrentSong() }
        sleepTimer.onFire = { [bridge] in bridge.pause() }
        bridge.onPageRequest = { [account] in account.turnPage($0) }
        bridge.onLike = { [account] in account.toggleLike() }
        bridge.start()
        account.start()
        hotKeys.start { [bridge] in bridge.perform($0) }
    }

    /// Widget clicks and the Spotify login both arrive here as URLs.
    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            switch url.host() {
            case "callback":
                account.finishLogin(with: url)
                showSettings()
            case "settings": showSettings()
            default: bridge.openSpotify()
            }
        }
    }

    func showSettings() {
        if settingsWindow == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(account: account, hotKeys: hotKeys)))
            window.title = "Spotify Widget Settings"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate()
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        bridge.stop()
    }
}
