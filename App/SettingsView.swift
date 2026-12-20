import SwiftUI

struct SettingsView: View {
    @ObservedObject var account: SpotifyAccount
    @ObservedObject var hotKeys: HotKeys

    var body: some View {
        TabView {
            AccountSettings(account: account).tabItem { Label("Account", systemImage: "person.crop.circle") }
            PlaylistSettings(account: account).tabItem { Label("Playlist and Diary", systemImage: "music.note.list") }
            ShortcutSettings(hotKeys: hotKeys).tabItem { Label("Shortcuts", systemImage: "keyboard") }
        }
        .padding(12)
        .frame(width: 500, height: 470)
    }
}

private struct AccountSettings: View {
    @ObservedObject var account: SpotifyAccount

    var body: some View {
        Form {
            Section {
                LabeledContent("Redirect URI") {
                    HStack {
                        Text(SpotifyAPI.redirectURI).textSelection(.enabled).fixedSize()
                        Button("Copy") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(SpotifyAPI.redirectURI, forType: .string)
                        }
                    }
                }
                TextField("Client ID", text: Binding(
                    get: { account.clientID },
                    set: { account.clientID = $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                ))
                .disabled(account.status == .connected)
            } header: {
                Text("Spotify developer app")
            } footer: {
                Text("Add the redirect URI to your app in the Spotify developer dashboard, then paste that app's Client ID here. Do not enter the client secret.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Account") {
                LabeledContent("Status") { Text(statusText) }
                if let message = account.message { Text(message).foregroundStyle(.red) }
                if account.status == .connected {
                    if account.needsReconnect {
                        Text("Likes, playlists, recently played, up next and top artists need more access. Connect again to allow it.")
                        Button("Connect Again…") { account.connect() }
                    }
                    HStack {
                        Button("Refresh Library") { account.sync() }.disabled(account.isSyncing)
                        Button("Disconnect") { account.disconnect() }
                    }
                } else {
                    Button("Connect Spotify…") { account.connect() }.disabled(!account.clientIDIsValid)
                }
            }
        }
        .formStyle(.grouped)
    }

    private var statusText: String {
        switch account.status {
        case .disconnected: "Not connected"
        case .waitingForBrowser: "Waiting for your browser…"
        case .connected: account.isSyncing ? "Updating library…" : "Connected"
        }
    }
}

private struct PlaylistSettings: View {
    @ObservedObject var account: SpotifyAccount
    @State private var isConfirmingClear = false

    var body: some View {
        Form {
            Section {
                if account.status != .connected {
                    Text("Connect Spotify in the Account tab first.")
                } else if !account.canEditPlaylists {
                    Text("Adding songs needs permission to change your playlists.")
                    Button("Connect Again…") { account.connect() }
                } else {
                    Picker("Add songs to", selection: $account.quickPlaylist) {
                        Text("None").tag(String?.none)
                        ForEach(account.ownPlaylists) { Text($0.title).tag(String?.some($0.uri)) }
                    }
                }
            } header: {
                Text("Add to playlist button")
            } footer: {
                Text("The button in widgets, and its shortcut, drop the current song into this playlist.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section {
                LabeledContent("Days recorded") { Text("\(account.diaryDays)") }
                Button("Clear Diary…") { isConfirmingClear = true }.disabled(account.diaryDays == 0)
                    .confirmationDialog("Clear the listening diary?", isPresented: $isConfirmingClear) {
                        Button("Clear Diary", role: .destructive) { account.clearDiary() }
                    } message: {
                        Text("This deletes every recorded day and cannot be undone.")
                    }
            } header: {
                Text("Listening diary")
            } footer: {
                Text("Kept only on this Mac. Spotify shares the last 50 songs, so days when this app is not running may be incomplete.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

private struct ShortcutSettings: View {
    @ObservedObject var hotKeys: HotKeys

    var body: some View {
        Form {
            Section {
                Toggle("Use in every app", isOn: $hotKeys.isEnabled)
                ForEach(HotKeys.actions) { action in
                    LabeledContent(action.name) {
                        HStack {
                            if hotKeys.unavailable.contains(action.id) {
                                Text("Already in use").font(.caption).foregroundStyle(.orange)
                            }
                            Button {
                                hotKeys.recording == action.id ? hotKeys.stopRecording() : hotKeys.record(action)
                            } label: {
                                Text(hotKeys.recording == action.id ? "Press keys…" : hotKeys.combination(for: action).label).frame(minWidth: 90)
                            }
                            .accessibilityLabel("Change shortcut for \(action.name)")
                        }
                    }
                    .disabled(!hotKeys.isEnabled)
                }
            } footer: {
                HStack {
                    Text("Click a shortcut, then press the new keys. Escape cancels.").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button("Reset All") { hotKeys.resetAll() }.disabled(hotKeys.custom.isEmpty)
                }
            }
        }
        .formStyle(.grouped)
        .onDisappear { hotKeys.stopRecording() }
    }
}
