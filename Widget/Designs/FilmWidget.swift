import AppIntents
import SwiftUI
import WidgetKit

struct FilmWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .film, FilmIntent.self, kind: "FilmWidget",
            description: "Recent albums as frames of film, the current one in the middle.")
    }
}

struct FilmIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .film) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// Recent albums as frames of film, the current one in the middle.
struct FilmView: View {
    let entry: Entry
    let family: WidgetFamily
    private let edge = Color(red: 1, green: 0.72, blue: 0.3)

    /// Recent albums, leaving out the one already in the middle.
    private var others: [Library.Item] { (entry.collections?.recent ?? []).filter { $0.title != entry.state.album } }

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                HStack(spacing: 6) {
                    holes(.vertical, count: 9)
                    VStack(spacing: 4) {
                        current(size: 112)
                        edgeText.frame(width: 112)
                    }
                    holes(.vertical, count: 9)
                }
            case .systemLarge:
                VStack(spacing: 10) {
                    strip(left: others.first, right: others.dropFirst().first, size: 114)
                    if others.count > 2 {
                        VStack(spacing: 6) {
                            holes(.horizontal, count: 18)
                            HStack(spacing: 6) { ForEach(others.dropFirst(2).prefix(4)) { frame($0, size: 72) } }
                            holes(.horizontal, count: 18)
                        }
                    }
                    Spacer(minLength: 0)
                    HStack {
                        ControlsView(entry: entry, size: 36, foreground: .white, playFill: edge, playForeground: .black)
                        Spacer(minLength: 0)
                        ExtrasView(entry: entry, foreground: .white, active: edge)
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.vertical, 12)
            default:
                strip(left: others.first, right: others.dropFirst().first, size: 106)
            }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.09, green: 0.07, blue: 0.06))
    }

    private func strip(left: Library.Item?, right: Library.Item?, size: CGFloat) -> some View {
        VStack(spacing: 5) {
            holes(.horizontal, count: 18)
            HStack(spacing: 6) {
                if let left { frame(left, size: size) } else { blank(size) }
                current(size: size)
                if let right { frame(right, size: size) } else { blank(size) }
            }
            // The outer frames run off the edges, like a strip that goes on.
            .frame(width: 344).clipped()
            edgeText.padding(.horizontal, 14)
            holes(.horizontal, count: 18)
        }
    }

    /// Like the maker's marks along real film.
    private var edgeText: some View {
        Text(
            entry.isStopped
                ? "Nothing playing"
                : family == .systemSmall
                    ? entry.state.title.withoutCredits
                    : "\(entry.state.title.withoutCredits)  ·  \(entry.state.artist)"
        )
        .font(.system(size: 11, weight: .semibold, design: .monospaced)).minimumScaleFactor(0.9).foregroundStyle(edge).lineLimit(
            1)
    }

    private func current(size: CGFloat) -> some View {
        Button(intent: PlaybackIntent(.playPause)) {
            CoverImage(image: entry.artwork).background(Color(white: 0.2)).frame(width: size, height: size)
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: entry.isPlaying ? "pause.fill" : "play.fill").font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 28, height: 28).background(edge, in: Circle()).padding(6)
                }
                .clipShape(RoundedRectangle(cornerRadius: 3))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(entry.isPlaying ? "Pause \(entry.state.title)" : "Play")
    }

    private func frame(_ album: Library.Item, size: CGFloat) -> some View {
        AlbumButton(album: album) {
            CoverImage(image: entry.cover(of: album), placeholderSize: size * 0.25).frame(width: size, height: size)
                .overlay { Color.black.opacity(0.3) }.clipShape(RoundedRectangle(cornerRadius: 3))
        }
    }

    private func blank(_ size: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 3).fill(.white.opacity(0.07)).frame(width: size, height: size)
    }

    private func holes(_ axis: Axis, count: Int) -> some View {
        let layout = axis == .horizontal ? AnyLayout(HStackLayout(spacing: 10)) : AnyLayout(VStackLayout(spacing: 8))
        return layout {
            ForEach(0..<count, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 2).fill(Color(white: 0.85)).frame(
                    width: axis == .horizontal ? 9 : 8, height: axis == .horizontal ? 8 : 10)
            }
        }
        .fixedSize()
        .accessibilityHidden(true)
    }
}
