import WidgetKit

/// Hands macOS the entries for a placed widget or its gallery picture.
struct Provider<Intent: DesignIntent>: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> Entry { .sample }

    func snapshot(for configuration: Intent, in context: Context) async -> Entry {
        await EntryBuilder.snapshot(
            configuration.design, configuration.colour, pinned: configuration.pinnedIDs, family: context.family,
            size: context.displaySize, isPreview: context.isPreview)
    }

    func timeline(for configuration: Intent, in context: Context) async -> Timeline<Entry> {
        await EntryBuilder.timeline(
            configuration.design, configuration.colour, pinned: configuration.pinnedIDs, family: context.family,
            size: context.displaySize)
    }
}
