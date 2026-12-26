import AppIntents
import SwiftUI
import WidgetKit

struct BoomboxWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .boombox, BoomboxIntent.self, kind: "BoomboxWidget",
            description: "Two speakers with the cover in their cones, and a display between them.")
    }
}

struct BoomboxIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .boombox) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

struct BoomboxView: View {
    let entry: Entry
    let family: WidgetFamily

    var body: some View {
        Group {
            switch family {
            case .systemSmall: small
            case .systemLarge: large
            default: medium
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var small: some View {
        VStack(spacing: 8) {
            Speaker(entry: entry).frame(width: 92, height: 92)
            HStack(spacing: 6) {
                display(titleSize: 12).frame(height: 36)
                PlayButton(entry: entry, size: 34, fill: entry.palette.accentColor, foreground: entry.palette.onAccent)
            }
        }
        .padding(12)
    }

    private var medium: some View {
        VStack(spacing: 5) {
            Handle().stroke(metal, lineWidth: 5).frame(width: 230, height: 14)
            HStack(spacing: 10) {
                Speaker(entry: entry).frame(width: 94, height: 94)
                VStack(spacing: 5) {
                    display(titleSize: 12).frame(height: 42)
                    ControlsView(entry: entry, size: 32, spacing: 0)
                    ExtrasView(entry: entry, parts: [.volume, .like], size: 24).padding(.top, -3)
                }
                Speaker(entry: entry).frame(width: 94, height: 94)
            }
            .padding(.horizontal, 10)
            .frame(width: 328, height: 124)
            .background(cabinet)
        }
    }

    private var large: some View {
        VStack(spacing: 6) {
            Handle().stroke(metal, lineWidth: 7).frame(width: 240, height: 24)
            VStack(spacing: 8) {
                HStack(spacing: 10) {
                    CoverImage(image: entry.artwork).frame(width: 62, height: 62).clipShape(RoundedRectangle(cornerRadius: 4))
                    display(titleSize: 15).frame(height: 62)
                }
                ProgressBar(entry: entry, color: entry.palette.accentColor)
                HStack(spacing: 0) {
                    ControlsView(entry: entry, size: 36, spacing: 0)
                    Spacer(minLength: 0)
                    ExtrasView(entry: entry, size: 26)
                }
                HStack(spacing: 14) {
                    Speaker(entry: entry)
                    Speaker(entry: entry)
                }
                .frame(height: 138)
            }
            .padding(13)
            .frame(width: 320)
            .background(cabinet)
        }
    }

    private let metal = LinearGradient(colors: [Color(white: 0.88), Color(white: 0.55)], startPoint: .top, endPoint: .bottom)

    private var cabinet: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(
                LinearGradient(
                    colors: [entry.palette.inkColor.opacity(0.16), entry.palette.inkColor.opacity(0.06)], startPoint: .top,
                    endPoint: .bottom)
            )
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(entry.palette.inkColor.opacity(0.18), lineWidth: 1) }
    }

    /// A lit panel, dark in every colour mode.
    private func display(titleSize: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(entry.isStopped ? "Nothing playing" : entry.state.title.withoutCredits)
                .font(.system(size: titleSize, weight: .bold, design: .monospaced))
            Text(entry.isStopped ? "Press play" : entry.state.artist)
                .font(.system(size: 11, weight: .medium, design: .monospaced)).opacity(0.85)
        }
        .lineLimit(1)
        .foregroundStyle(Color(rgb: lit))
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color(white: 0.06), in: RoundedRectangle(cornerRadius: 5))
    }

    /// The accent may have been darkened for a light widget; undo that here.
    private var lit: [Double] {
        var colour = entry.palette.accent
        while Palette.contrast(colour, [0.06, 0.06, 0.06]) < 6, colour.min()! < 0.95 {
            colour = colour.map { $0 + (1 - $0) * 0.08 }
        }
        return colour
    }
}

private struct Handle: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + 8))
            path.addQuadCurve(to: CGPoint(x: rect.minX + 8, y: rect.minY + 3), control: CGPoint(x: rect.minX, y: rect.minY + 3))
            path.addLine(to: CGPoint(x: rect.maxX - 8, y: rect.minY + 3))
            path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY + 8), control: CGPoint(x: rect.maxX, y: rect.minY + 3))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        }
    }
}

/// A speaker cone with the cover on its cap.
private struct Speaker: View {
    let entry: Entry

    var body: some View {
        GeometryReader { area in
            let size = min(area.size.width, area.size.height)
            ZStack {
                Circle().fill(
                    LinearGradient(colors: [Color(white: 0.8), Color(white: 0.4)], startPoint: .top, endPoint: .bottom))
                Circle().fill(Color(white: 0.1)).padding(size * 0.045)
                Circle().fill(
                    RadialGradient(
                        colors: [Color(white: 0.08), Color(white: 0.27)], center: .center, startRadius: size * 0.15,
                        endRadius: size * 0.42)
                )
                .padding(size * 0.09)
                ForEach(0..<3, id: \.self) { ring in
                    Circle().strokeBorder(.black.opacity(0.35), lineWidth: 1).padding(size * (0.13 + 0.045 * CGFloat(ring)))
                }
                CoverImage(image: entry.artwork, placeholderSize: size * 0.16)
                    .frame(width: size * 0.46, height: size * 0.46).background(Color(white: 0.2)).clipShape(Circle())
                ForEach(0..<8, id: \.self) { screw in
                    Circle().fill(Color(white: 0.25)).frame(width: size * 0.025, height: size * 0.025)
                        .offset(y: -size * 0.477).rotationEffect(.degrees(Double(screw) * 45))
                }
            }
            .frame(width: size, height: size)
            .position(x: area.size.width / 2, y: area.size.height / 2)
        }
        .accessibilityHidden(true)
    }
}
