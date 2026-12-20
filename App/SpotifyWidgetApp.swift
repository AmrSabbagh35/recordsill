import AppKit
import ServiceManagement
import SwiftUI

/// Menu bar app. It stays running so it can hear Spotify's track changes and
/// carry out the widget's button presses.
@main
struct SpotifyWidgetApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra("Spotify Widget", systemImage: "music.note") {
            MenuContent(bridge: delegate.bridge, account: delegate.account, openSettings: delegate.showSettings)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let bridge = SpotifyBridge()
    let account = SpotifyAccount()
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        bridge.onChange = { [account] in account.songChanged(to: $0) }
        bridge.onPageRequest = { [account] in account.turnPage($0) }
        bridge.onLike = { [account] in account.toggleLike() }
        bridge.start()
        account.start()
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
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(account: account)))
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

private struct MenuContent: View {
    @ObservedObject var bridge: SpotifyBridge
    @ObservedObject var account: SpotifyAccount
    let openSettings: () -> Void
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        if bridge.state.status == .stopped {
            Text("Nothing playing")
        } else {
            Text("\(bridge.state.title) – \(bridge.state.artist)")
        }
        if bridge.permission != .granted {
            Button("Allow Spotify Control…") { bridge.requestPermission(openSettingsIfDenied: true) }
        }
        Divider()
        Button("Open Spotify") { bridge.openSpotify() }
        if account.status == .connected {
            Button("Refresh Library") { account.sync() }
        }
        Button(account.status == .connected ? "Settings…" : "Connect Library…", action: openSettings)
        Toggle("Open at Login", isOn: $opensAtLogin)
            .onChange(of: opensAtLogin) { _, enabled in
                do {
                    if enabled { try SMAppService.mainApp.register() }
                    else { try SMAppService.mainApp.unregister() }
                } catch {
                    opensAtLogin = SMAppService.mainApp.status == .enabled
                }
            }
        Button("Quit") { NSApp.terminate(nil) }
    }
}
