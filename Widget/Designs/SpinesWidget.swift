import AppIntents
import SwiftUI
import WidgetKit

struct SpinesWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .spines, SpinesIntent.self, kind: "SpinesWidget",
            description: "Your newest saved albums, pulled from the shelf. Click one to play it.")
    }
}

struct SpinesIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .spines) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// Saved albums, seen from their spines.
struct SpinesView: View {
    let entry: Entry
    let family: WidgetFamily

    var body: some View {
        switch family {
        case .systemSmall: SmallSpinesView(entry: entry)
        case .systemLarge: LargeSpinesView(entry: entry)
        default: MediumSpinesView(entry: entry)
        }
    }
}

/// The newest album faces out; the rest show their spines, as on a shelf.
private struct MediumSpinesView: View {
    let entry: Entry

    var body: some View {
        LibraryGate(library: entry.library) { library in
            SpineRow(entry: entry, albums: library.albums, coverWidth: 164)
        }
    }
}

private struct SmallSpinesView: View {
    let entry: Entry

    var body: some View {
        LibraryGate(library: entry.library) { library in
            HStack(spacing: 0) {
                ForEach(library.albums.prefix(3)) { album in
                    AlbumButton(album: album) { Spine(album: album, cover: entry.cover(of: album)) }
                }
            }
        }
    }
}

/// Spines above, the player below.
private struct LargeSpinesView: View {
    let entry: Entry

    var body: some View {
        VStack(spacing: 0) {
            LibraryGate(library: entry.library) { library in
                SpineRow(entry: entry, albums: library.albums, coverWidth: 194)
            }
            .frame(height: 194)
            HStack(spacing: 14) {
                CoverImage(image: entry.artwork).frame(width: 112, height: 112).clipShape(RoundedRectangle(cornerRadius: 6))
                VStack(alignment: .leading, spacing: 0) {
                    TrackText(entry: entry, titleLines: 1)
                    Spacer(minLength: 4)
                    ProgressBar(entry: entry, color: entry.palette.accentColor).padding(.bottom, 6)
                    ControlsView(entry: entry, size: 34).frame(maxWidth: .infinity)
                }
                .frame(height: 108)
            }
            .padding(.horizontal, 18)
            .frame(maxHeight: .infinity)
            .background(entry.palette.baseColor)
        }
    }
}

private struct SpineRow: View {
    let entry: Entry
    let albums: [Library.Item]
    let coverWidth: CGFloat

    var body: some View {
        HStack(spacing: 0) {
            if let first = albums.first {
                AlbumButton(album: first) {
                    CoverImage(image: entry.cover(of: first), placeholderSize: 34).frame(width: coverWidth)
                }
            }
            ForEach(albums.dropFirst()) { album in
                AlbumButton(album: album) { Spine(album: album, cover: entry.cover(of: album)) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

private struct Spine: View {
    let album: Library.Item
    let cover: NSImage?

    var body: some View {
        let palette = album.palette ?? .neutral
        GeometryReader { area in
            let textLength = area.size.height - 60
            ZStack {
                palette.baseColor
                // Rounded edge: light on the left, shade on the right.
                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0.35), location: 0), .init(color: .white.opacity(0.12), location: 0.1),
                        .init(color: .clear, location: 0.35), .init(color: .black.opacity(0.35), location: 1),
                    ], startPoint: .leading, endPoint: .trailing)
                VStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(album.title).font(.system(size: 12, weight: .bold)).foregroundStyle(palette.accentColor).lineLimit(2)
                        Text(album.artist).font(.system(size: 11, weight: .medium)).foregroundStyle(.white.opacity(0.9))
                            .lineLimit(1)
                    }
                    .frame(width: textLength, height: 46, alignment: .leading)
                    .rotationEffect(.degrees(90))
                    .frame(width: 46, height: textLength)
                    CoverImage(image: cover, placeholderSize: 14).frame(width: 34, height: 34)
                }
            }
        }
        .contentShape(Rectangle())
    }
}
