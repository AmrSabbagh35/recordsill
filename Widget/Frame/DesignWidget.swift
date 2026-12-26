import AppIntents
import SwiftUI
import WidgetKit

// The gallery offers one widget per design, so each can be seen before it is
// added. Any placed widget can switch design later through Edit Widget.

/// The choices behind Edit Widget. Every design needs a type of its own, because
/// the menu's starting value belongs to the type, and macOS reads both while the
/// app is built, so the types cannot be made by shared code.
protocol DesignIntent: WidgetConfigurationIntent {
    var design: Design { get }
    var colour: ColourMode { get }
    /// Only designs that list albums or playlists use these.
    var pinned: [MusicEntity]? { get }
}

extension DesignIntent {
    var pinnedIDs: [String] { (pinned ?? []).map(\.id) }
}

/// A design's entry in the widget gallery. Its `kind` must never change: placed
/// widgets are tied to it.
func designWidget<Intent: DesignIntent>(
    _ design: Design, _ intent: Intent.Type, kind: String, description: LocalizedStringResource
) -> some WidgetConfiguration {
    AppIntentConfiguration(kind: kind, intent: intent, provider: Provider<Intent>()) { WidgetFrame(entry: $0) }
        .configurationDisplayName(design.name)
        .description(description)
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge])
        .contentMarginsDisabled()
}
