import SwiftUI
import WidgetKit

/// The app's first widget, from before designs could be chosen. macOS cannot
/// give a placed widget a menu afterwards, so this keeps old ones working.
struct OriginalWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NowPlayingWidget", provider: OriginalProvider()) { WidgetFrame(entry: $0) }
            .configurationDisplayName("Album Shelf (fixed)")
            .description("The original widget, without the design menu.")
            .supportedFamilies([.systemMedium, .systemLarge])
            .contentMarginsDisabled()
    }
}

private struct OriginalProvider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        let (family, size, isPreview) = (context.family, context.displaySize, context.isPreview)
        Task { completion(await EntryBuilder.snapshot(.shelf, family: family, size: size, isPreview: isPreview)) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let (family, size) = (context.family, context.displaySize)
        Task { completion(await EntryBuilder.timeline(.shelf, family: family, size: size)) }
    }
}
