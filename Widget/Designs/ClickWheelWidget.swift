import AppIntents
import SwiftUI
import WidgetKit

struct ClickWheelWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .clickWheel, ClickWheelIntent.self, kind: "ClickWheelWidget",
            description: "A pocket music player with a working wheel.")
    }
}

struct ClickWheelIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .clickWheel) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// A pocket player. The wheel's edges are the transport buttons and its centre
/// likes the song; anywhere else, "MENU" included, opens Spotify.
struct ClickWheelView: View {
    let entry: Entry
    let family: WidgetFamily

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                VStack(spacing: 6) {
                    screen(cover: 42).frame(width: 140, height: 62)
                    wheel(74)
                }
            case .systemLarge:
                VStack(spacing: 14) {
                    screen(cover: 96).frame(width: 312, height: 150)
                    wheel(150)
                }
            default:
                HStack(spacing: 14) {
                    screen(cover: 54).frame(width: 180, height: 136)
                    wheel(130)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { shell }
    }

    private var shell: some View {
        let colours: [Color] =
            switch entry.colourNow {
            case .match, .dayNight, .light: [Color(white: 0.95), Color(white: 0.8)]
            case .dark: [Color(white: 0.24), Color(white: 0.12)]
            default: [entry.palette.accentColor, entry.palette.accentColor.mix(with: .black, by: 0.2)]
            }
        return LinearGradient(colors: colours, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    private func screen(cover: CGFloat) -> some View {
        let isSmall = family == .systemSmall
        return VStack(spacing: 0) {
            if !isSmall {
                HStack(spacing: 4) {
                    Image(systemName: entry.isPlaying ? "play.fill" : "pause.fill").font(.system(size: 9))
                    Spacer()
                    Text(entry.isStopped ? "Music" : "Now Playing").font(.system(size: 11, weight: .bold))
                    Spacer()
                    Image(systemName: "shuffle").font(.system(size: 9, weight: .bold)).opacity(
                        entry.state.isShuffling == true ? 1 : 0)
                }
                .padding(.horizontal, 7)
                .frame(height: 19)
                .background(LinearGradient(colors: [Color(white: 0.96), Color(white: 0.8)], startPoint: .top, endPoint: .bottom))
                Rectangle().fill(.black.opacity(0.3)).frame(height: 0.5)
            }
            HStack(spacing: 8) {
                CoverImage(image: entry.artwork, placeholderSize: cover * 0.4).frame(width: cover, height: cover).background(
                    Color(white: 0.3))
                VStack(alignment: .leading, spacing: 1) {
                    Text(entry.isStopped ? "Nothing playing" : entry.state.title.withoutCredits)
                        .font(.system(size: family == .systemLarge ? 17 : 12, weight: .bold)).lineLimit(
                            isSmall ? 2 : family == .systemLarge ? 3 : 2)
                    Text(entry.isStopped ? "Press play" : entry.state.artist)
                        .font(.system(size: family == .systemLarge ? 13 : 11)).lineLimit(1)
                    if family == .systemLarge, !entry.isStopped {
                        Text(entry.state.album).font(.system(size: 12)).opacity(0.75).lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .frame(maxHeight: .infinity)
            if !isSmall {
                ProgressBar(entry: entry, color: Color(red: 0.2, green: 0.45, blue: 0.85), track: .black.opacity(0.18))
                    .padding(.horizontal, 9).padding(.bottom, 9)
            }
        }
        .foregroundStyle(Color(white: 0.08))
        .background(
            LinearGradient(colors: [.white, Color(red: 0.88, green: 0.92, blue: 0.96)], startPoint: .top, endPoint: .bottom)
        )
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(Color(white: 0.15), lineWidth: 2) }
    }

    private func wheel(_ size: CGFloat) -> some View {
        let isDark = entry.colourNow == .dark
        let ink = Color(white: isDark ? 0.9 : 0.42)
        let reach = size * 0.36
        return ZStack {
            Circle().fill(Color(white: isDark ? 0.2 : 0.99)).shadow(color: .black.opacity(0.25), radius: 2, y: 1)
            Text("MENU").font(.system(size: max(size * 0.09, 9), weight: .bold)).foregroundStyle(ink).offset(y: -reach)
                .accessibilityHidden(true)
            key(.previous, "backward.end.alt.fill", "Previous track", size, ink, isEnabled: !entry.isStopped).offset(x: -reach)
            key(.next, "forward.end.alt.fill", "Next track", size, ink, isEnabled: !entry.isStopped).offset(x: reach)
            key(.playPause, "playpause.fill", entry.isPlaying ? "Pause" : "Play", size, ink, isEnabled: true).offset(y: reach)
            Button(intent: PlaybackIntent(.like)) {
                Image(systemName: entry.isLiked == true ? "heart.fill" : "heart")
                    .font(.system(size: size * 0.15, weight: .semibold))
                    .foregroundStyle(
                        entry.isLiked == true
                            ? Color(red: 0.88, green: 0.2, blue: 0.3) : ink.opacity(entry.isLiked == nil ? 0.4 : 1)
                    )
                    .frame(width: size * 0.4, height: size * 0.4)
                    .background(Color(white: isDark ? 0.12 : 0.88), in: Circle())
            }
            .buttonStyle(.plain)
            .disabled(entry.isLiked == nil)
            .accessibilityLabel(entry.isLiked == true ? "Remove from Liked Songs" : "Save to Liked Songs")
        }
        .frame(width: size, height: size)
    }

    private func key(
        _ command: PlaybackCommand, _ symbol: String, _ label: String, _ size: CGFloat, _ ink: Color, isEnabled: Bool
    ) -> some View {
        Button(intent: PlaybackIntent(command)) {
            Image(systemName: symbol).font(.system(size: size * 0.11)).foregroundStyle(ink.opacity(isEnabled ? 1 : 0.4))
                .frame(width: size * 0.3, height: size * 0.28).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .accessibilityLabel(label)
    }
}
