import AppIntents
import SwiftUI
import WidgetKit

struct QueueWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .queue, QueueIntent.self, kind: "QueueWidget",
            description: "The next songs on a departure board.")
    }
}

struct QueueIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .queue) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// The queue as a station departure board.
struct QueueView: View {
    let entry: Entry
    let family: WidgetFamily
    private let amber = Color(red: 1, green: 0.78, blue: 0.3)

    var body: some View {
        Group {
            if entry.isStopped {
                MessageView(title: "Nothing playing", detail: "The next songs appear here").foregroundStyle(.white)
            } else {
                CollectionGate(
                    entry: entry,
                    items: entry.details?.trackID == entry.state.trackID
                        ? entry.details?.queue : entry.collections == nil ? nil : []
                ) { queue in
                    board(queue)
                }
                .foregroundStyle(.white)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(white: 0.09))
    }

    private func board(_ queue: [Library.Item]) -> some View {
        let (rows, titleColumns, artistColumns): (Int, Int, Int) =
            switch family {
            case .systemSmall: (5, 12, 0)
            case .systemLarge: (8, 17, 10)
            default: (4, 17, 10)
            }
        return VStack(alignment: .leading, spacing: family == .systemLarge ? 8 : 5) {
            HStack(spacing: 6) {
                Image(systemName: "arrow.right.circle.fill").font(.system(size: 13))
                Text("Up next").font(.system(size: 13, weight: .heavy))
                Spacer(minLength: 0)
                if family != .systemSmall {
                    ControlsView(entry: entry, size: 26, spacing: 0, foreground: .white, playFill: amber, playForeground: .black)
                }
            }
            .foregroundStyle(amber)
            .frame(height: family == .systemSmall ? 18 : 24)
            if family != .systemSmall {
                row(title: entry.state.title, artist: entry.state.artist, titleColumns, artistColumns, colour: amber)
            }
            ForEach(Array(queue.prefix(rows).enumerated()), id: \.offset) { _, song in
                AlbumButton(album: song) {
                    row(title: song.title, artist: song.artist, titleColumns, artistColumns, colour: .white).contentShape(
                        Rectangle())
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, family == .systemSmall ? 11 : 14)
        .padding(.vertical, 12)
    }

    private func row(title: String, artist: String, _ titleColumns: Int, _ artistColumns: Int, colour: Color) -> some View {
        HStack(spacing: 7) {
            Flaps(text: title.withoutCredits, columns: titleColumns, colour: colour)
            if artistColumns > 0 { Flaps(text: artist, columns: artistColumns, colour: colour.opacity(0.8)) }
        }
        .frame(height: family == .systemLarge ? 25 : 21)
    }
}

/// One letter per flap. Scripts whose letters join, such as Arabic, get one
/// wide flap instead.
private struct Flaps: View {
    let text: String
    let columns: Int
    let colour: Color

    var body: some View {
        let isPlain = text.unicodeScalars.allSatisfy { $0.value < 0x0250 || (0x2010...0x2027).contains($0.value) }
        let letters = Array(text.uppercased().prefix(columns))
        Canvas { context, size in
            let width = size.width / CGFloat(isPlain ? columns : 1)
            for column in 0..<(isPlain ? columns : 1) {
                let flap = CGRect(x: CGFloat(column) * width + 0.5, y: 0, width: width - 1, height: size.height)
                context.fill(Path(roundedRect: flap, cornerRadius: 2), with: .color(Color(white: 0.17)))
                if isPlain, column < letters.count {
                    context.draw(
                        Text(String(letters[column])).font(
                            .system(size: min(width * 1.25, size.height * 0.68), weight: .bold, design: .monospaced)
                        ).foregroundStyle(colour),
                        at: CGPoint(x: flap.midX, y: flap.midY))
                }
                context.fill(
                    Path(CGRect(x: flap.minX, y: flap.midY - 0.5, width: flap.width, height: 1)),
                    with: .color(.black.opacity(0.45)))
            }
        }
        .frame(width: CGFloat(columns) * 11.2)
        .overlay {
            if !isPlain {
                Text(text).font(.system(size: 13, weight: .bold)).foregroundStyle(colour).lineLimit(1).padding(.horizontal, 6)
            }
        }
        .accessibilityHidden(true)
    }
}
