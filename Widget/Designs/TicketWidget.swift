import AppIntents
import SwiftUI
import WidgetKit

struct TicketWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .ticket, TicketIntent.self, kind: "TicketWidget",
            description: "The song as a ticket stub, with its track number and length.")
    }
}

struct TicketIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .ticket) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// The song as a concert ticket. The tear line and stub move with the size.
struct TicketView: View {
    let entry: Entry
    let family: WidgetFamily

    private var artist: String { entry.isStopped ? "Nothing playing" : entry.state.artist }
    private var title: String { entry.isStopped ? "Press play" : entry.state.title.withoutCredits }

    var body: some View {
        Group {
            switch family {
            case .systemSmall: small
            case .systemLarge: large
            default: medium
            }
        }
        .foregroundStyle(entry.palette.onAccent)
    }

    private var medium: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Headline(text: artist, box: CGSize(width: 204, height: 58))
                Text(title).font(.system(size: 13, weight: .bold)).lineLimit(1)
                Spacer(minLength: 4)
                HStack(alignment: .bottom, spacing: 16) {
                    fields
                    Spacer(minLength: 0)
                    Barcode(text: entry.state.trackID).frame(width: 74, height: 26)
                }
            }
            .padding(14)
            .frame(width: 232)
            VStack(spacing: 8) {
                CoverImage(image: entry.artwork).frame(width: 70, height: 70).background(entry.palette.baseColor)
                controls(size: 30)
            }
            .frame(maxWidth: .infinity)
        }
        .frame(width: 324, height: 144)
        .background { paper(.vertical, at: 232) }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 3) {
                Headline(text: artist, box: CGSize(width: 124, height: 58))
                Text(title).font(.system(size: 12, weight: .bold)).lineLimit(1)
            }
            .padding(12)
            .frame(height: 98, alignment: .top)
            HStack {
                Barcode(text: entry.state.trackID).frame(width: 70, height: 26)
                Spacer(minLength: 0)
                PlayButton(entry: entry, size: 32, fill: entry.palette.onAccent, foreground: entry.palette.accentColor)
            }
            .padding(.horizontal, 12)
            .frame(maxHeight: .infinity)
        }
        .frame(width: 148, height: 148)
        .background { paper(.horizontal, at: 98) }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                CoverImage(image: entry.artwork, placeholderSize: 36).frame(height: 104).background(entry.palette.baseColor)
                Headline(text: artist, box: CGSize(width: 288, height: 74))
                Text(title).font(.system(size: 16, weight: .bold)).lineLimit(1)
            }
            .padding(16)
            .frame(height: 232, alignment: .top)
            VStack(spacing: 8) {
                HStack(alignment: .bottom) {
                    fields
                    Spacer(minLength: 0)
                    Barcode(text: entry.state.trackID).frame(width: 120, height: 30)
                }
                HStack {
                    controls(size: 34)
                    Spacer(minLength: 0)
                    ExtrasView(entry: entry, size: 26, foreground: entry.palette.onAccent, active: entry.palette.onAccent)
                }
            }
            .padding(.horizontal, 16)
            .frame(maxHeight: .infinity)
        }
        .frame(width: 320, height: 320)
        .background { paper(.horizontal, at: 232) }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Real details only: the track's place on its album, and its length.
    private var fields: some View {
        HStack(spacing: 16) {
            if let album = entry.album, let index = album.index(of: entry.state) {
                field("TRACK", "\(index + 1) of \(album.tracks.count)")
            }
            if let duration = entry.state.duration {
                field("LENGTH", Duration.seconds(duration).formatted(.time(pattern: .minuteSecond)))
            }
        }
    }

    private func field(_ name: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(name).font(.system(size: 11, weight: .medium)).opacity(0.85)
            Text(value).font(.system(size: 13, weight: .heavy)).monospacedDigit()
        }
        .fixedSize()
    }

    private func controls(size: CGFloat) -> some View {
        ControlsView(
            entry: entry, size: size, spacing: 0, foreground: entry.palette.onAccent,
            playFill: entry.palette.onAccent, playForeground: entry.palette.accentColor)
    }

    private func paper(_ tear: Axis, at position: CGFloat) -> some View {
        ZStack {
            TicketShape(tear: tear, position: position).fill(entry.palette.accentColor)
            Path { path in
                if tear == .vertical {
                    path.move(to: CGPoint(x: position, y: 14))
                    path.addLine(to: CGPoint(x: position, y: 130))
                } else {
                    path.move(to: CGPoint(x: 14, y: position))
                    path.addLine(to: CGPoint(x: 306, y: position))
                }
            }
            .stroke(entry.palette.onAccent.opacity(0.45), style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
        }
        .clipped()
    }
}

/// A rounded card with a bite taken out at both ends of its tear line.
private struct TicketShape: Shape {
    let tear: Axis
    let position: CGFloat

    func path(in rect: CGRect) -> Path {
        let bites =
            tear == .vertical
            ? [CGPoint(x: position, y: rect.minY), CGPoint(x: position, y: rect.maxY)]
            : [CGPoint(x: rect.minX, y: position), CGPoint(x: rect.maxX, y: position)]
        return bites.reduce(Path(roundedRect: rect, cornerRadius: 12)) { card, bite in
            card.subtracting(Path(ellipseIn: CGRect(x: bite.x - 8, y: bite.y - 8, width: 16, height: 16)))
        }
    }
}

/// Bars drawn from the song's ID, so every song has its own.
private struct Barcode: View {
    let text: String

    var body: some View {
        Canvas { context, size in
            let widths = (text.isEmpty ? "spotifywidget" : text).utf8.suffix(22).flatMap {
                [1 + Double($0 % 3), 1 + Double($0 / 3 % 3)]
            }
            let unit = size.width / widths.reduce(0, +)
            var x = 0.0
            for (index, width) in widths.enumerated() {
                if index.isMultiple(of: 2) {
                    context.fill(Path(CGRect(x: x, y: 0, width: width * unit, height: size.height)), with: .foreground)
                }
                x += width * unit
            }
        }
        .accessibilityHidden(true)
    }
}
