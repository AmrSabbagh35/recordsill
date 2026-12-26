import AppKit
import SwiftUI

/// Owns the parts of the app and connects them.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let bridge = SpotifyBridge()
    let account = SpotifyAccount(AccountServices(reloadShortcuts: { MusicShortcuts.updateAppShortcutParameters() }))
    let hotKeys = HotKeys()
    let sleepTimer = SleepTimer()
    /// For shortcuts and Siri, which have no other way to reach the app.
    static weak var shared: AppDelegate?
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Self.shared = self
        bridge.onChange = { [account, sleepTimer] in
            account.song.changed(to: $0)
            sleepTimer.changed(to: $0)
        }
        bridge.onAddToPlaylist = { [account] in account.song.add() }
        sleepTimer.onFire = { [bridge] in bridge.pause() }
        bridge.onPageRequest = { [account] in account.song.turnPage($0) }
        bridge.onLike = { [account] in account.song.toggleLike() }
        bridge.start()
        account.start()
        hotKeys.start { [bridge] in bridge.perform($0) }
    }

    /// Widget clicks and the Spotify login both arrive here as URLs.
    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            switch url.host() {
            case "callback":
                Task { await account.finishLogin(with: url) }
                showSettings()
            case "settings": showSettings()
            default: bridge.openSpotify()
            }
        }
    }

    func showSettings() {
        if settingsWindow == nil {
            let window = NSWindow(
                contentViewController: NSHostingController(rootView: SettingsView(account: account, hotKeys: hotKeys)))
            window.title = "Recordsill Settings"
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
