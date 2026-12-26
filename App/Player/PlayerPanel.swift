import SwiftUI

/// The player that opens from the menu bar.
struct PlayerPanel: View {
    let bridge: SpotifyBridge
    let account: SpotifyAccount
    let sleepTimer: SleepTimer
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var query = ""
    @State private var likes = 0
    @State private var isVisible = true
    let openSettings: () -> Void

    private var song: CurrentSong { account.song }
    private var state: NowPlaying { bridge.state }
    private var palette: Palette { state.palette ?? .neutral }
    private var accent: Color { Color(red: palette.accent[0], green: palette.accent[1], blue: palette.accent[2]) }
    private var isStopped: Bool { state.status == .stopped }

    var body: some View {
        VStack(spacing: 0) {
            cover
            VStack(spacing: 10) {
                if !isStopped { SeekBar(state: state, accent: accent, isVisible: isVisible) { bridge.seek(to: $0) } }
                controls
                if let volume = state.volume, !isStopped { VolumeBar(volume: volume, accent: accent) { bridge.setVolume($0) } }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 12)
            if bridge.permission != .granted {
                Button("Allow Spotify Control…") { bridge.requestPermission(openSettingsIfDenied: true) }.padding(.bottom, 12)
            }
            if account.status == .connected {
                SearchField(query: $query, account: account, accent: accent) { bridge.playItem($0) }
            }
            if query.isEmpty, let album = song.album, album.matches(state) {
                SongList(album: album, state: state, accent: accent, isVisible: isVisible) { bridge.playItem($0) }
            }
            PlayerFooter(bridge: bridge, account: account, sleepTimer: sleepTimer, openSettings: openSettings)
        }
        .frame(width: 320)
        .foregroundStyle(.white)
        .background { LivingBackground(palette: palette, isPlaying: state.status == .playing, isVisible: isVisible) }
        .background(WindowVisibility(isVisible: $isVisible))
        .animation(.easeInOut(duration: 0.8), value: palette)
        .environment(\.colorScheme, .dark)
    }

    private var cover: some View {
        ZStack(alignment: .bottomLeading) {
            PlayerHero(
                state: state, album: song.album.flatMap { $0.matches(state) ? $0 : nil }, accent: accent, isVisible: isVisible)
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(isStopped ? "Nothing playing" : state.title).font(.system(size: 19, weight: .bold)).lineLimit(2)
                    Text(isStopped ? "Press play to start Spotify" : state.artist).font(.system(size: 13, weight: .medium))
                        .opacity(0.85).lineLimit(1)
                }
                .id(state.trackID)
                .transition(.blurReplace)
                .allowsHitTesting(false)
                Spacer(minLength: 8)
                PanelButton(
                    symbol: song.isLiked == true ? "heart.fill" : "heart",
                    label: song.isLiked == true ? "Remove from Liked Songs" : "Save to Liked Songs",
                    size: 18, colour: song.isLiked == true ? accent : .white
                ) {
                    if song.isLiked == false, !reduceMotion { likes += 1 }
                    song.toggleLike()
                }
                .symbolEffect(.bounce, value: likes)
                .overlay { LikeBurst(colour: accent, trigger: likes) }
                .disabled(song.isLiked == nil)
                .help(account.needsReconnect ? "Connect again in Settings to use likes" : "")
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 10)
            .animation(.smooth(duration: 0.6), value: state.trackID)
        }
        // Above the controls, so that the burst is not cut off by them.
        .zIndex(1)
    }

    private var controls: some View {
        HStack(spacing: 14) {
            PanelButton(symbol: "shuffle", label: "Shuffle", size: 14, colour: state.isShuffling == true ? accent : .white) {
                bridge.perform(.shuffle)
            }.disabled(isStopped)
            Spacer(minLength: 0)
            PanelButton(symbol: "backward.fill", label: "Previous song", size: 18) { bridge.perform(.previous) }.disabled(
                isStopped)
            Button {
                bridge.perform(.playPause)
            } label: {
                Image(systemName: state.status == .playing ? "pause.fill" : "play.fill")
                    .contentTransition(.symbolEffect(.replace))
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Palette.contrast(palette.accent, [0.07, 0.07, 0.07]) >= 4.5 ? Color(white: 0.07) : .white)
                    .frame(width: 48, height: 48)
                    .background(accent, in: Circle())
                    .contentShape(Circle())
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel(state.status == .playing ? "Pause" : "Play")
            PanelButton(symbol: "forward.fill", label: "Next song", size: 18) { bridge.perform(.next) }.disabled(isStopped)
            Spacer(minLength: 0)
            PanelButton(symbol: "repeat", label: "Repeat", size: 14, colour: state.isRepeating == true ? accent : .white) {
                bridge.perform(.repeat)
            }.disabled(isStopped)
        }
    }
}
