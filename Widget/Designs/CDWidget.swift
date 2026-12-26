import AppIntents
import SwiftUI
import WidgetKit

struct CDWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .cd, CDIntent.self, kind: "CDWidget",
            description: "The cover printed on a disc, sliding out of its case.")
    }
}

struct CDIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .cd) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

struct CDView: View {
    let entry: Entry
    let family: WidgetFamily

    var body: some View {
        switch family {
        case .systemSmall: small
        case .systemLarge: large
        default: medium
        }
    }

    /// Only the disc; its hub is the play button.
    private var small: some View {
        ZStack {
            Disc(entry: entry).frame(width: 150, height: 150)
            PlayButton(entry: entry, size: 42, fill: entry.palette.accentColor, foreground: entry.palette.onAccent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(entry.isStopped ? "Nothing playing" : "\(entry.state.title) by \(entry.state.artist)")
    }

    private var medium: some View {
        ZStack(alignment: .topLeading) {
            Disc(entry: entry).frame(width: 130, height: 130).position(x: 152, y: 82)
            JewelCase(entry: entry).frame(width: 144, height: 140).position(x: 84, y: 82)
            VStack(alignment: .leading, spacing: 0) {
                TrackText(entry: entry, titleSize: 14, titleLines: 3)
                Spacer(minLength: 4)
                ControlsView(entry: entry, size: 32, spacing: 0).padding(.leading, -7)
            }
            .frame(width: 100, height: 132, alignment: .leading)
            .position(x: 278, y: 82)
        }
    }

    private var large: some View {
        VStack(spacing: 0) {
            ZStack {
                // The tray the disc sits in, with its finger notches.
                RoundedRectangle(cornerRadius: 6).fill(Color(white: 0.13))
                    .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(.white.opacity(0.2), lineWidth: 1) }
                Circle().fill(Color(white: 0.07)).frame(width: 232, height: 232)
                ForEach(0..<4, id: \.self) { notch in
                    Circle().fill(Color(white: 0.07)).frame(width: 34, height: 34).offset(y: -110).rotationEffect(
                        .degrees(45 + Double(notch) * 90))
                }
                Disc(entry: entry).frame(width: 222, height: 222)
            }
            .frame(width: 308, height: 242)
            .padding(.top, 14)
            HStack(spacing: 8) {
                TrackText(entry: entry, titleSize: 15, titleLines: 1)
                Spacer(minLength: 0)
                ExtrasView(entry: entry, parts: [.shuffle, .like], size: 26)
                ControlsView(entry: entry, size: 36, spacing: 0)
            }
            .padding(.horizontal, 20)
            .frame(maxHeight: .infinity)
        }
    }
}

/// The cover printed on a disc, with a clear hub and light across it.
private struct Disc: View {
    let entry: Entry

    var body: some View {
        GeometryReader { area in
            let size = area.size.width
            ZStack {
                Circle().fill(
                    AngularGradient(
                        colors: [
                            Color(white: 0.85), Color(red: 0.75, green: 0.85, blue: 0.95),
                            Color(red: 0.9, green: 0.8, blue: 0.92),
                            Color(white: 0.95), Color(red: 0.8, green: 0.93, blue: 0.85), Color(white: 0.85),
                        ], center: .center))
                CoverImage(image: entry.artwork, placeholderSize: size * 0.2).background(Color(white: 0.35)).clipShape(Circle())
                    .padding(size * 0.02)
                Circle().fill(
                    AngularGradient(
                        stops: [
                            .init(color: .clear, location: 0.06), .init(color: .white.opacity(0.45), location: 0.11),
                            .init(color: .clear, location: 0.17),
                            .init(color: .clear, location: 0.56), .init(color: .white.opacity(0.35), location: 0.61),
                            .init(color: .clear, location: 0.67),
                        ], center: .center))
                Circle().fill(Color(white: 0.9)).frame(width: size * 0.32, height: size * 0.32)
                Circle().strokeBorder(Color(white: 0.6), lineWidth: 1).frame(width: size * 0.25, height: size * 0.25)
                Circle().fill(Color(white: 0.12)).frame(width: size * 0.12, height: size * 0.12)
                Circle().strokeBorder(.white.opacity(0.5), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.35), radius: 4, y: 2)
        }
        .accessibilityHidden(true)
    }
}

private struct JewelCase: View {
    let entry: Entry

    var body: some View {
        HStack(spacing: 0) {
            // The ribbed spine on the hinge side.
            ZStack {
                Color(white: 0.1)
                VStack(spacing: 3) { ForEach(0..<22, id: \.self) { _ in Rectangle().fill(.white.opacity(0.1)).frame(height: 1) } }
            }
            .frame(width: 10)
            CoverImage(image: entry.artwork, placeholderSize: 34).background(Color(white: 0.25))
        }
        .overlay {
            LinearGradient(
                stops: [
                    .init(color: .white.opacity(0.3), location: 0), .init(color: .white.opacity(0.05), location: 0.35),
                    .init(color: .clear, location: 0.36),
                ], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
        .clipShape(RoundedRectangle(cornerRadius: 3))
        .overlay { RoundedRectangle(cornerRadius: 3).strokeBorder(.white.opacity(0.35), lineWidth: 1) }
        .shadow(color: .black.opacity(0.45), radius: 5, x: 2, y: 2)
        .accessibilityHidden(true)
    }
}
