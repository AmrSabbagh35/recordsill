import SwiftUI
import WidgetKit

/// Only the words and a thin line. A click anywhere plays or pauses.
struct MinimalView: View {
    let entry: Entry
    let family: WidgetFamily

    var body: some View {
        Button(intent: PlaybackIntent(.playPause)) {
            VStack(alignment: .leading, spacing: 4) {
                Spacer(minLength: 0)
                Text(entry.isStopped ? "Nothing playing" : entry.state.title.withoutCredits)
                    .font(.system(size: family == .systemSmall ? 17 : family == .systemLarge ? 40 : 26, weight: .light))
                    .lineLimit(family == .systemMedium ? 2 : 4).minimumScaleFactor(0.7)
                Text(entry.isStopped ? "Click to play" : entry.state.artist)
                    .font(.system(size: family == .systemLarge ? 16 : 13)).opacity(0.8).lineLimit(1)
                ProgressBar(entry: entry, color: entry.palette.accentColor).scaleEffect(y: 0.4).padding(.top, 6)
            }
            .padding(family == .systemSmall ? 16 : 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(entry.isPlaying ? "Pause \(entry.state.title)" : "Play")
    }
}

struct ClockView: View {
    let entry: Entry
    let family: WidgetFamily

    var body: some View {
        switch family {
        case .systemSmall:
            VStack(alignment: .leading, spacing: 0) {
                LiveTime(size: 46).frame(height: 50)
                Spacer(minLength: 0)
                HStack(alignment: .bottom, spacing: 6) {
                    TrackText(entry: entry, titleSize: 13, titleLines: entry.state.title.withoutCredits.linesInSmallWidget)
                    Spacer(minLength: 0)
                    PlayButton(entry: entry, size: 32, fill: entry.palette.accentColor, foreground: entry.palette.onAccent)
                }
            }
            .foregroundStyle(entry.palette.inkColor)
            .padding(14)
        case .systemLarge:
            VStack(alignment: .leading, spacing: 0) {
                LiveTime(size: 118).foregroundStyle(entry.palette.accentColor).frame(height: 118)
                Text(entry.date.formatted(.dateTime.weekday(.wide).day().month(.wide))).font(.system(size: 18, weight: .semibold))
                Spacer(minLength: 0)
                HStack(spacing: 12) {
                    CoverImage(image: entry.artwork).frame(width: 92, height: 92).clipShape(RoundedRectangle(cornerRadius: 8))
                    VStack(alignment: .leading, spacing: 0) {
                        TrackText(entry: entry, titleLines: 1)
                        Spacer(minLength: 0)
                        ProgressBar(entry: entry, color: entry.palette.accentColor).padding(.bottom, 4)
                        ControlsView(entry: entry, size: 34).frame(maxWidth: .infinity)
                    }
                    .frame(height: 92)
                }
            }
            .padding(20)
        default:
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    LiveTime(size: 80).foregroundStyle(entry.palette.accentColor).frame(height: 80)
                    Spacer(minLength: 0)
                    CoverImage(image: entry.artwork).frame(width: 66, height: 66).clipShape(RoundedRectangle(cornerRadius: 6)).padding(.top, 2)
                }
                Spacer(minLength: 0)
                HStack(spacing: 8) {
                    TrackText(entry: entry, titleSize: 14, titleLines: 1)
                    Spacer(minLength: 0)
                    ControlsView(entry: entry, size: 34, spacing: 0)
                }
            }
            .padding(16)
        }
    }
}

/// The time, kept right by the system. Left out of pictures, where it would
/// stand still; `WidgetFrame` draws it on top instead.
struct LiveTime: View {
    @Environment(\.progressDrawing) private var drawing
    let size: CGFloat

    var body: some View {
        Text(.now, style: .time)
            .font(.system(size: size, weight: .black).width(.compressed)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
            .opacity(drawing == .snapshot || drawing == .space ? 0 : 1)
            .anchorPreference(key: ClockBounds.self, value: .bounds) { ClockPlace(bounds: $0, size: size) }
    }
}

struct ClockPlace {
    let bounds: Anchor<CGRect>
    let size: CGFloat
}

struct ClockBounds: PreferenceKey {
    static let defaultValue: ClockPlace? = nil
    static func reduce(value: inout ClockPlace?, nextValue: () -> ClockPlace?) { value = value ?? nextValue() }
}
