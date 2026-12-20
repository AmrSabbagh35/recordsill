import SwiftUI

struct SettingsView: View {
    @ObservedObject var account: SpotifyAccount
    @ObservedObject var hotKeys: HotKeys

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
                if let message = account.message {
                    Text(message).foregroundStyle(.red)
                }
                if account.needsReconnect {
                    Text("Likes, playlists, recently played, up next and top artists need more access. Connect again to allow it.")
                    Button("Connect Again…") { account.connect() }
                }
                if account.status == .connected {
                    HStack {
                        Button("Refresh Library") { account.sync() }.disabled(account.isSyncing)
                        Button("Disconnect") { account.disconnect() }
                    }
                } else {
                    Button("Connect Spotify…") { account.connect() }.disabled(!account.clientIDIsValid)
                }
            }
            Section("Keyboard shortcuts") {
                Toggle("Use in every app", isOn: $hotKeys.isEnabled)
                ForEach(HotKeys.all) { shortcut in
                    LabeledContent(shortcut.name) {
                        Text(hotKeys.unavailable.contains(shortcut.key) ? "\(shortcut.label) is used by another app" : shortcut.label)
                    }
                    .foregroundStyle(hotKeys.isEnabled ? .primary : .secondary)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460, height: 640)
    }

    private var statusText: String {
        switch account.status {
        case .disconnected: "Not connected"
        case .waitingForBrowser: "Waiting for your browser…"
        case .connected: account.isSyncing ? "Updating library…" : "Connected"
        }
    }
}
