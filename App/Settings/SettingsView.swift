import SwiftUI

struct SettingsView: View {
    let account: SpotifyAccount
    let hotKeys: HotKeys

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
