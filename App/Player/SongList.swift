import SwiftUI

/// The songs of the album now playing.
struct SongList: View {
    let album: Album
    let state: NowPlaying
    let accent: Color
    let isVisible: Bool
    let play: (String) -> Void

    var body: some View {
        let current = album.index(of: state)
        VStack(alignment: .leading, spacing: 0) {
            Text("\(album.title) · \(album.tracks.count) \(album.tracks.count == 1 ? "song" : "songs")")
                .font(.system(size: 12, weight: .semibold)).opacity(0.85).lineLimit(1).padding(.horizontal, 18).padding(
                    .vertical, 8)
            ScrollViewReader { reader in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(album.tracks.enumerated()), id: \.offset) { index, track in
                            SongRow(
                                number: index + 1, track: track, isCurrent: index == current,
                                isPlaying: isVisible && state.status == .playing, accent: accent
                            ) { play(track.uri) }.id(index)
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
}

private struct SongRow: View {
    let number: Int
    let track: Album.Track
    let isCurrent: Bool
    let isPlaying: Bool
    let accent: Color
    let play: () -> Void
    @State private var isHovering = false

    var body: some View {
        Button(action: play) {
            HStack(spacing: 8) {
                Group {
                    if isCurrent || isHovering {
                        Image(systemName: isCurrent ? "speaker.wave.2.fill" : "play.fill").font(.system(size: 10))
                            .symbolEffect(.variableColor.iterative, isActive: isCurrent && isPlaying)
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
