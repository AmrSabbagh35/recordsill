import ServiceManagement
import SwiftUI

/// The player that opens from the menu bar.
struct PlayerPanel: View {
    @ObservedObject var bridge: SpotifyBridge
    @ObservedObject var account: SpotifyAccount
    let openSettings: () -> Void

    private var state: NowPlaying { bridge.state }
    private var palette: Palette { state.palette ?? .neutral }
    private var base: Color { Color(red: palette.base[0], green: palette.base[1], blue: palette.base[2]) }
    private var accent: Color { Color(red: palette.accent[0], green: palette.accent[1], blue: palette.accent[2]) }
    private var isStopped: Bool { state.status == .stopped }

    var body: some View {
        VStack(spacing: 0) {
            cover
            VStack(spacing: 10) {
                if !isStopped { SeekBar(state: state, accent: accent) { bridge.seek(to: $0) } }
                controls
                if let volume = state.volume, !isStopped { VolumeBar(volume: volume, accent: accent) { bridge.setVolume($0) } }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 12)
            if bridge.permission != .granted {
                Button("Allow Spotify Control…") { bridge.requestPermission(openSettingsIfDenied: true) }.padding(.bottom, 12)
            }
            if let album = account.album, album.matches(state) { songs(album) }
            footer
        }
        .frame(width: 320)
        .foregroundStyle(.white)
        .background(base)
        .environment(\.colorScheme, .dark)
    }

    private var cover: some View {
        ZStack(alignment: .bottomLeading) {
            Group {
                if let file = state.artworkFile, let image = NSImage(contentsOf: SharedStore.directory.appendingPathComponent(file)) {
                    Image(nsImage: image).resizable().scaledToFill()
                } else {
                    ZStack {
                        Color.white.opacity(0.08)
                        Image(systemName: "music.note").font(.system(size: 44)).opacity(0.5)
                    }
                }
            }
            .frame(width: 320, height: 250)
            .clipped()
            .overlay {
                LinearGradient(stops: [.init(color: base.opacity(0), location: 0.4), .init(color: base, location: 1)], startPoint: .top, endPoint: .bottom)
            }
            .accessibilityHidden(true)
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(isStopped ? "Nothing playing" : state.title).font(.system(size: 19, weight: .bold)).lineLimit(2)
                    Text(isStopped ? "Press play to start Spotify" : state.artist).font(.system(size: 13, weight: .medium)).opacity(0.85).lineLimit(1)
                }
                Spacer(minLength: 8)
                PanelButton(symbol: account.isLiked == true ? "heart.fill" : "heart", label: account.isLiked == true ? "Remove from Liked Songs" : "Save to Liked Songs",
                            size: 18, colour: account.isLiked == true ? accent : .white) { account.toggleLike() }
                    .disabled(account.isLiked == nil)
                    .help(account.needsReconnect ? "Connect again in Settings to use likes" : "")
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 10)
        }
    }

    private var controls: some View {
        HStack(spacing: 14) {
            PanelButton(symbol: "shuffle", label: "Shuffle", size: 14, colour: state.isShuffling == true ? accent : .white) { bridge.perform(.shuffle) }.disabled(isStopped)
            Spacer(minLength: 0)
            PanelButton(symbol: "backward.fill", label: "Previous song", size: 18) { bridge.perform(.previous) }.disabled(isStopped)
            Button { bridge.perform(.playPause) } label: {
                Image(systemName: state.status == .playing ? "pause.fill" : "play.fill")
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
            PanelButton(symbol: "repeat", label: "Repeat", size: 14, colour: state.isRepeating == true ? accent : .white) { bridge.perform(.repeat) }.disabled(isStopped)
        }
    }

    private func songs(_ album: Album) -> some View {
        let current = album.index(of: state)
        return VStack(alignment: .leading, spacing: 0) {
            Text("\(album.title) · \(album.tracks.count) \(album.tracks.count == 1 ? "song" : "songs")")
                .font(.system(size: 12, weight: .semibold)).opacity(0.85).lineLimit(1).padding(.horizontal, 18).padding(.vertical, 8)
            ScrollViewReader { reader in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(album.tracks.enumerated()), id: \.offset) { index, track in
                            SongRow(number: index + 1, track: track, isCurrent: index == current, accent: accent) { bridge.playItem(track.uri) }.id(index)
                        }
                    }
                    .padding(.horizontal, 10)
                }
                .frame(height: min(CGFloat(album.tracks.count) * 28, 224))
                .onAppear { reader.scrollTo(current, anchor: .center) }
                .onChange(of: current) { _, new in withAnimation { reader.scrollTo(new, anchor: .center) } }
            }
        }
        .padding(.bottom, 6)
        .background(.black.opacity(0.18))
    }

    private var footer: some View {
        HStack {
            Button("Open Spotify") { bridge.openSpotify() }.buttonStyle(.plain).font(.system(size: 12, weight: .medium))
            Spacer()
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

private struct PressStyle: ButtonStyle {
    @State private var isHovering = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(isHovering ? 0.08 : 0)
            .scaleEffect(configuration.isPressed ? 0.92 : isHovering ? 1.05 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
            .animation(.easeOut(duration: 0.15), value: isHovering)
            .onHover { isHovering = $0 }
    }
}

private struct PanelButton: View {
    @Environment(\.isEnabled) private var isEnabled
    let symbol: String
    let label: String
    let size: CGFloat
    var colour = Color.white
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: size, weight: .semibold)).foregroundStyle(colour.opacity(isEnabled ? 1 : 0.35))
                .frame(width: 32, height: 32).contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(label)
    }
}

private struct SongRow: View {
    let number: Int
    let track: Album.Track
    let isCurrent: Bool
    let accent: Color
    let play: () -> Void
    @State private var isHovering = false

    var body: some View {
        Button(action: play) {
            HStack(spacing: 8) {
                Group {
                    if isCurrent || isHovering {
                        Image(systemName: isCurrent ? "speaker.wave.2.fill" : "play.fill").font(.system(size: 10))
                    } else {
                        Text("\(number)").font(.system(size: 11, weight: .medium)).monospacedDigit().opacity(0.75)
                    }
                }
                .frame(width: 20)
                Text(track.title).font(.system(size: 13, weight: isCurrent ? .bold : .regular)).lineLimit(1)
                Spacer(minLength: 8)
                Text(timeText(track.duration)).font(.system(size: 11)).monospacedDigit().opacity(0.75)
            }
            .foregroundStyle(isCurrent ? accent : .white)
            .padding(.horizontal, 8)
            .frame(height: 28)
            .background(.white.opacity(isHovering ? 0.12 : 0), in: RoundedRectangle(cornerRadius: 6))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .accessibilityLabel("Play \(track.title)")
    }
}

/// Follows the song, and jumps to where it is dropped.
private struct SeekBar: View {
    let state: NowPlaying
    let accent: Color
    let seek: (Double) -> Void
    @State private var dragged: Double?

    var body: some View {
        TimelineView(.periodic(from: .now, by: state.status == .playing ? 0.5 : 60)) { context in
            let duration = state.duration ?? 0
            let position = dragged ?? state.progress(at: context.date) * duration
            VStack(spacing: 1) {
                Slider(value: Binding(get: { position }, set: { dragged = $0 }), in: 0...max(duration, 1)) { isEditing in
                    guard !isEditing, let target = dragged else { return }
                    seek(target)
                    // Hold the thumb in place until Spotify reports the jump.
                    Task { try? await Task.sleep(for: .milliseconds(500)); dragged = nil }
                }
                .controlSize(.small).tint(accent).accessibilityLabel("Position")
                HStack {
                    Text(timeText(position))
                    Spacer()
                    Text(timeText(duration))
                }
                .font(.system(size: 11)).monospacedDigit().opacity(0.8)
            }
        }
    }
}

private struct VolumeBar: View {
    let volume: Int
    let accent: Color
    let set: (Int) -> Void
    @State private var dragged: Double?

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "speaker.fill").font(.system(size: 11)).opacity(0.8)
            Slider(value: Binding(get: { dragged ?? Double(volume) }, set: { dragged = $0 }), in: 0...100) { isEditing in
                guard !isEditing, let target = dragged else { return }
                set(Int(target.rounded()))
                Task { try? await Task.sleep(for: .milliseconds(500)); dragged = nil }
            }
            .controlSize(.small).tint(accent).accessibilityLabel("Volume")
            Image(systemName: "speaker.wave.3.fill").font(.system(size: 11)).opacity(0.8)
        }
    }
}

private func timeText(_ seconds: Double) -> String {
    Duration.seconds(seconds).formatted(.time(pattern: seconds >= 3600 ? .hourMinuteSecond : .minuteSecond))
}
