import AppIntents
import SwiftUI
import WidgetKit

struct MosaicWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .mosaic, MosaicIntent.self, kind: "MosaicWidget",
            description: "A wall of your saved albums with the current cover lit up.")
    }
}

struct MosaicIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .mosaic) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// A wall of saved albums with the current cover lit up in the middle.
struct MosaicView: View {
    let entry: Entry
    let family: WidgetFamily

    var body: some View {
        CollectionGate(entry: entry, items: entry.catalog?.albums ?? entry.library?.albums) { albums in
            let (columns, rows, block, left, top): (Int, Int, Int, Int, Int) =
                switch family {
                case .systemSmall: (3, 3, 1, 1, 1)
                case .systemLarge: (6, 6, 2, 2, 2)
                default: (8, 4, 2, 3, 1)
                }
            GeometryReader { area in
                let width = area.size.width / CGFloat(columns)
                let height = area.size.height / CGFloat(rows)
                let cells = (0..<(columns * rows)).filter { cell in
                    let (x, y) = (cell % columns, cell / columns)
                    return !((left..<(left + block)).contains(x) && (top..<(top + block)).contains(y))
                }
                ZStack(alignment: .topLeading) {
                    ForEach(Array(cells.enumerated()), id: \.offset) { index, cell in
                        // A small collection repeats rather than leaving holes.
                        let album = albums[index % albums.count]
                        AlbumButton(album: album) {
                            CoverImage(image: entry.cover(of: album), placeholderSize: 14).saturation(0.65).overlay {
                                Color.black.opacity(0.42)
                            }
                        }
                        .frame(width: width, height: height)
                        .offset(x: CGFloat(cell % columns) * width, y: CGFloat(cell / columns) * height)
                    }
                    current
                        .frame(width: width * CGFloat(block) + 8, height: height * CGFloat(block) + 8)
                        .offset(x: width * CGFloat(left) - 4, y: height * CGFloat(top) - 4)
                }
            }
        }
    }

    private var current: some View {
        Button(intent: PlaybackIntent(.playPause)) {
            CoverImage(image: entry.artwork)
                .background(entry.palette.baseColor)
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: entry.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 11, weight: .bold)).foregroundStyle(entry.palette.onAccent)
                        .frame(width: 24, height: 24).background(entry.palette.accentColor, in: Circle()).padding(6)
                }
                .border(entry.palette.accentColor, width: 3)
                .shadow(color: .black.opacity(0.6), radius: 8)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(entry.isPlaying ? "Pause \(entry.state.title)" : "Play")
    }
}
