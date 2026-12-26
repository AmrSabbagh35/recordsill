import SwiftUI

/// Menu bar app. It stays running so it can hear Spotify's track changes and
/// carry out the widget's button presses.
@main
struct RecordsillApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra("Recordsill", systemImage: "music.note") {
            PlayerPanel(
                bridge: delegate.bridge, account: delegate.account, sleepTimer: delegate.sleepTimer,
                openSettings: delegate.showSettings)
        }
        .menuBarExtraStyle(.window)
    }
}
