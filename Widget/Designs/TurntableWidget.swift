import AppIntents
import SwiftUI
import WidgetKit

struct TurntableWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .turntable, TurntableIntent.self, kind: "TurntableWidget",
            description: "A record with the cover as its label. The tonearm moves inward as the song plays.")
    }
}

struct TurntableIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .turntable) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// A record with the cover as its label.
struct TurntableView: View {
    let entry: Entry
    let family: WidgetFamily

    var body: some View {
        switch family {
        case .systemSmall: SmallTurntableView(entry: entry)
        case .systemLarge: LargeTurntableView(entry: entry)
        default: MediumTurntableView(entry: entry)
        }
    }
}

private struct SmallTurntableView: View {
    let entry: Entry

    var body: some View {
        ZStack(alignment: .topLeading) {
            Deck(entry: entry, center: CGPoint(x: 70, y: 68), radius: 58, pivot: CGPoint(x: 145, y: 22))
            PlayButton(entry: entry, size: 28, fill: entry.palette.accentColor, foreground: entry.palette.onAccent)
                .position(x: 147, y: 116)
            VStack(alignment: .leading, spacing: 0) {
                Text(entry.isStopped ? "Nothing playing" : entry.state.title.withoutCredits).font(
                    .system(size: 12, weight: .bold))
                Text(entry.isStopped ? "Press play" : entry.state.artist).font(.system(size: 11)).opacity(0.85)
            }
            .lineLimit(1)
            .padding(.horizontal, 14)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
    }
}

private struct MediumTurntableView: View {
    let entry: Entry

    var body: some View {
        ZStack(alignment: .topLeading) {
            Deck(entry: entry, center: CGPoint(x: 82, y: 82), radius: 69, pivot: CGPoint(x: 172, y: 26))
            VStack(alignment: .leading, spacing: 0) {
                TrackText(entry: entry, titleSize: 15)
                Spacer(minLength: 6)
                ControlsView(entry: entry, size: 34, spacing: 4).frame(maxWidth: .infinity)
            }
            .padding(.vertical, 16)
            .padding(.trailing, 16)
            .padding(.leading, 196)
        }
    }
}

private struct LargeTurntableView: View {
    let entry: Entry

    var body: some View {
        ZStack(alignment: .topLeading) {
            Deck(entry: entry, center: CGPoint(x: 142, y: 138), radius: 122, pivot: CGPoint(x: 302, y: 42))
            ExtrasView(entry: entry, size: 26, axis: .vertical).position(x: 318, y: 176)
            HStack(alignment: .center, spacing: 12) {
                TrackText(entry: entry, titleSize: 16)
                Spacer(minLength: 0)
                ControlsView(entry: entry, size: 40, spacing: 2)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
    }
}

/// Record and tonearm. The needle rests where the song has got to, and the arm
/// swings off the record when playback stops.
private struct Deck: View {
    let entry: Entry
    let center: CGPoint
    let radius: CGFloat
    let pivot: CGPoint

    private var needle: CGPoint {
        let groove = entry.isPlaying ? radius * (0.93 - 0.42 * entry.progress) : radius * 1.11
        let dx = center.x - pivot.x
        let dy = center.y - pivot.y
        let distance = hypot(dx, dy)
        let arm = distance * 0.93
        // Triangle pivot-centre-needle, with all three sides known.
        let cosine = (distance * distance + arm * arm - groove * groove) / (2 * distance * arm)
        let angle = atan2(dy, dx) - acos(min(max(cosine, -1), 1))
        return CGPoint(x: pivot.x + arm * cos(angle), y: pivot.y + arm * sin(angle))
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Circle().fill(.black.opacity(0.3)).frame(width: radius * 2 + 8, height: radius * 2 + 8).position(center)
            ZStack {
                if entry.isStopped {
                    Circle().fill(Color(white: 0.16))
                    Circle().strokeBorder(.white.opacity(0.12), lineWidth: 1).padding(radius * 0.3)
                    Circle().fill(Color(white: 0.75)).padding(radius * 0.94)
                } else {
                    VinylView(label: entry.artwork, labelColor: entry.palette.accentColor)
                }
            }
            .frame(width: radius * 2, height: radius * 2)
            .position(center)
            tonearm
        }
        .accessibilityHidden(true)
    }

    private var tonearm: some View {
        let tip = needle
        let angle = atan2(tip.y - pivot.y, tip.x - pivot.x)
        let length = hypot(tip.x - pivot.x, tip.y - pivot.y)
        let metal = Color(white: 0.86)
        return ZStack(alignment: .topLeading) {
            Circle().fill(.black.opacity(0.35)).frame(width: 26, height: 26).position(pivot)
            // Drawn lying flat and turned around the pivot as one piece, which
            // is the only way a widget can swing it instead of fading it.
            ZStack {
                // The counterweight end sticks out behind the pivot.
                Capsule().fill(metal).frame(width: length + 15, height: 2.5).offset(x: (length - 13) / 2)
                RoundedRectangle(cornerRadius: 2).fill(metal).frame(width: 13, height: 7)
                    .rotationEffect(.radians(0.35)).offset(x: length)
            }
            .rotationEffect(.radians(angle))
            .shadow(color: .black.opacity(0.5), radius: 2, x: 1, y: 3)
            .position(pivot)
            .animation(.spring(duration: 1.1, bounce: 0.3), value: angle)
            Circle().fill(metal).frame(width: 13, height: 13).position(pivot)
            Circle().fill(Color(white: 0.45)).frame(width: 5, height: 5).position(pivot)
        }
    }
}
