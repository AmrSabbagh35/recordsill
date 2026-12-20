import SwiftUI
import WidgetKit

extension Color {
    init(rgb: [Double]) { self.init(red: rgb[0], green: rgb[1], blue: rgb[2]) }
}

extension Palette {
    var baseColor: Color { Color(rgb: base) }
    var accentColor: Color { Color(rgb: accent) }
    /// Black or white, whichever reads better on the accent.
    var onAccent: Color {
        Self.contrast(accent, [0.07, 0.07, 0.07]) >= Self.contrast(accent, [1, 1, 1]) ? Color(white: 0.07) : .white
    }
}

extension String {
    /// Removes credits that only repeat what the widget already shows, such as
    /// "(from …)", "(feat. …)" and "- 2011 Remaster". Remixes keep their name.
    var withoutCredits: String {
        let short = replacingOccurrences(
            of: #"\s*[\(\[](from|feat\.?|ft\.?|with)\s[^\)\]]*[\)\]]|\s*[\(\[][^\)\]]*remaster[^\)\]]*[\)\]]|\s+-\s+[^-]*remaster.*$"#,
            with: "", options: [.regularExpression, .caseInsensitive])
        return short.isEmpty ? self : short
    }
}

extension String {
    /// Lines to allow in a small widget. A word too long for the width would
    /// be broken in two, so such titles stay on one line and end in "…".
    var linesInSmallWidget: Int { split(separator: " ").contains { $0.count > 11 } ? 1 : 2 }
}

/// How a progress bar draws itself.
enum ProgressDrawing {
    /// A system bar that moves by itself.
    case live
    /// Plain shapes, left out while playing because the live bar goes on top.
    case snapshot
    /// Nothing, only the room it takes.
    case space
    /// Plain shapes showing the position at the entry's date.
    case fixed
}

private struct ProgressDrawingKey: EnvironmentKey { static let defaultValue = ProgressDrawing.live }

extension EnvironmentValues {
    var progressDrawing: ProgressDrawing {
        get { self[ProgressDrawingKey.self] }
        set { self[ProgressDrawingKey.self] = newValue }
    }
}

/// Where the design put its progress bars.
struct ProgressBarBounds: PreferenceKey {
    static let defaultValue: [Anchor<CGRect>] = []
    static func reduce(value: inout [Anchor<CGRect>], nextValue: () -> [Anchor<CGRect>]) { value += nextValue() }
}

/// Fills whatever frame it is given.
struct CoverImage: View {
    let image: NSImage?
    var placeholderSize: CGFloat = 22

    var body: some View {
        Color.clear
            .overlay {
                if let image {
                    Image(nsImage: image).resizable().widgetAccentedRenderingMode(.fullColor).scaledToFill()
                } else {
                    Rectangle().fill(.white.opacity(0.1))
                    Image(systemName: "music.note").font(.system(size: placeholderSize)).foregroundStyle(.white.opacity(0.6))
                }
            }
            .clipped()
            .accessibilityHidden(true)
    }
}

/// Previous, play or pause, next. Skipping is disabled when nothing is loaded.
struct ControlsView: View {
    let entry: Entry
    var size: CGFloat = 36
    var spacing: CGFloat = 8
    var foreground: Color = .white
    var playFill: Color?
    var playForeground: Color?

    var body: some View {
        HStack(spacing: spacing) {
            skip(.previous, "backward.fill", "Previous track")
            PlayButton(entry: entry, size: size, fill: playFill ?? entry.palette.accentColor,
                       foreground: playForeground ?? entry.palette.onAccent)
            skip(.next, "forward.fill", "Next track")
        }
    }

    private func skip(_ command: PlaybackCommand, _ symbol: String, _ label: String) -> some View {
        Button(intent: PlaybackIntent(command)) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(foreground.opacity(entry.isStopped ? 0.35 : 1))
                .frame(width: size * 0.9, height: size)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(entry.isStopped)
        .accessibilityLabel(label)
    }
}

struct PlayButton: View {
    let entry: Entry
    let size: CGFloat
    let fill: Color
    let foreground: Color

    var body: some View {
        Button(intent: PlaybackIntent(.playPause)) {
            Image(systemName: entry.isPlaying ? "pause.fill" : "play.fill")
                .font(.system(size: size * 0.42, weight: .bold))
                .foregroundStyle(foreground)
                .frame(width: size, height: size)
                .background(fill, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(entry.isPlaying ? "Pause" : "Play")
    }
}

struct ProgressBar: View {
    @Environment(\.progressDrawing) private var drawing
    let entry: Entry
    let color: Color
    var track = Color.white.opacity(0.2)

    var body: some View {
        Group {
            if drawing == .space || (drawing == .snapshot && entry.isPlaying) {
                Color.clear
            } else if drawing == .live, let interval = entry.state.playingInterval {
                ProgressView(timerInterval: interval, countsDown: false, label: { EmptyView() }, currentValueLabel: { EmptyView() })
                    .progressViewStyle(.linear)
                    .tint(color)
                    // The system bar is 8 points tall; match the paused one.
                    .scaleEffect(y: 0.62)
            } else {
                GeometryReader { area in
                    Capsule().fill(track)
                    if !entry.isStopped {
                        Capsule().fill(color).frame(width: max(5, area.size.width * entry.progress))
                    }
                }
                .frame(height: 5)
            }
        }
        .frame(height: 6)
        .anchorPreference(key: ProgressBarBounds.self, value: .bounds) { [$0] }
        .accessibilityHidden(true)
    }
}

struct TrackText: View {
    let entry: Entry
    var titleSize: CGFloat = 16
    var titleLines = 2

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(entry.isStopped ? "Nothing playing" : entry.state.title.withoutCredits)
                .font(.system(size: titleSize, weight: .bold)).lineLimit(titleLines)
            Text(entry.isStopped ? "Press play" : entry.state.artist)
                .font(.system(size: 12, weight: .medium)).opacity(0.85).lineLimit(1)
        }
    }
}

struct MessageView: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: "music.note").font(.title2).opacity(0.7)
            Text(title).font(.system(size: 14, weight: .semibold))
            Text(detail).font(.system(size: 12)).opacity(0.8)
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.white)
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Shows a library design, or what to do when there is no library to show.
struct LibraryGate<Content: View>: View {
    @Environment(\.progressDrawing) private var drawing
    let library: Library?
    @ViewBuilder let content: (Library) -> Content

    var body: some View {
        if let library {
            if library.albums.isEmpty {
                MessageView(title: "No saved albums yet", detail: "Save one in Spotify to see it here")
            } else {
                content(library)
            }
        } else if drawing == .snapshot {
            // Links cannot be drawn into a picture.
            connect
        } else {
            Link(destination: URL(string: "spotifywidget://settings")!) { connect }
        }
    }

    private var connect: some View { MessageView(title: "Add your albums", detail: "Click to connect Spotify") }
}

/// A cover that plays its album.
struct AlbumButton<Content: View>: View {
    let album: Library.Item
    @ViewBuilder let content: () -> Content

    var body: some View {
        Button(intent: PlayItemIntent(uri: album.uri), label: content)
            .buttonStyle(.plain)
            .accessibilityLabel("Play album \(album.title) by \(album.artist)")
    }
}
