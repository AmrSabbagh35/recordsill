import ServiceManagement
import SwiftUI

/// Opening Spotify, adding to a playlist, the sleep timer and the app's menu.
struct PlayerFooter: View {
    let bridge: SpotifyBridge
    let account: SpotifyAccount
    let sleepTimer: SleepTimer
    let openSettings: () -> Void

    private var state: NowPlaying { bridge.state }
    private var isStopped: Bool { state.status == .stopped }

    var body: some View {
        HStack {
            Button("Open Spotify") { bridge.openSpotify() }.buttonStyle(.plain).font(.system(size: 12, weight: .medium))
            Spacer()
            if account.login.canEditPlaylists, !account.ownPlaylists.isEmpty {
                Menu {
                    ForEach(account.ownPlaylists) { playlist in
                        Button(playlist.title) { account.song.add(to: playlist.uri) }
                    }
                } label: {
                    Image(systemName: account.song.lastAdded == state.trackID && !isStopped ? "checkmark" : "text.badge.plus")
                }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().disabled(isStopped)
                .accessibilityLabel("Add to playlist").help("Add to playlist")
            }
            sleepMenu
            Menu {
                if account.status == .connected { Button("Refresh Library") { account.sync() } }
                Button(account.status == .connected ? "Settings…" : "Connect Library…", action: openSettings)
                LoginToggle()
                Divider()
                Button("Quit") { NSApp.terminate(nil) }
            } label: {
                Image(systemName: "gearshape.fill")
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .accessibilityLabel("More")
        }
        .padding(.horizontal, 18)
        .frame(height: 38)
        .background(.black.opacity(0.28))
    }

    private var sleepMenu: some View {
        Menu {
            ForEach([15, 30, 60], id: \.self) { minutes in
                Button("Pause in \(minutes) minutes") { sleepTimer.start(minutes: minutes) }
            }
            Button("Pause when this song ends") { sleepTimer.startUntilEndOfSong() }.disabled(state.status == .stopped)
            if sleepTimer.mode != .off {
                Divider()
                Button("Turn Off Sleep Timer") { sleepTimer.cancel() }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: sleepTimer.mode == .off ? "moon.zzz" : "moon.zzz.fill")
                switch sleepTimer.mode {
                case .off: EmptyView()
                case .until(let date): Text(date, style: .time)
                case .endOfSong: Text("End of song")
                }
            }
            .font(.system(size: 12, weight: .medium))
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        .accessibilityLabel("Sleep timer").help("Sleep timer")
    }
}

private struct LoginToggle: View {
    @State private var isOn = SMAppService.mainApp.status == .enabled

    var body: some View {
        Toggle("Open at Login", isOn: $isOn)
            .onChange(of: isOn) { _, enabled in
                do {
                    if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                } catch {
                    isOn = SMAppService.mainApp.status == .enabled
                }
            }
    }
}
