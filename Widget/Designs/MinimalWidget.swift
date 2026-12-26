import AppIntents
import SwiftUI
import WidgetKit

struct MinimalWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .minimal, MinimalIntent.self, kind: "MinimalWidget",
            description: "Only the words and a thin line. Click anywhere to play or pause.")
    }
}

struct MinimalIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .minimal) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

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
