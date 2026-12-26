import AppIntents
import SwiftUI
import WidgetKit

struct ClockWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .clock, ClockIntent.self, kind: "ClockWidget",
            description: "The time in the colours of the music.")
    }
}

struct ClockIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .clock) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// The time in the colours of the music.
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
                    CoverImage(image: entry.artwork).frame(width: 66, height: 66).clipShape(RoundedRectangle(cornerRadius: 6))
                        .padding(.top, 2)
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
