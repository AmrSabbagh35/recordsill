import SwiftUI

struct PlaylistSettings: View {
    let account: SpotifyAccount
    @State private var isConfirmingClear = false

    var body: some View {
        @Bindable var song = account.song
        Form {
            Section {
                if account.status != .connected {
                    Text("Connect Spotify in the Account tab first.")
                } else if !account.login.canEditPlaylists {
                    Text("Adding songs needs permission to change your playlists.")
                    Button("Connect Again…") { account.connect() }
                } else {
                    Picker("Add songs to", selection: $song.quickPlaylist) {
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
                Text(
                    "Kept only on this Mac. Spotify shares the last 50 songs, so days when this app is not running may be incomplete."
                )
                .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
