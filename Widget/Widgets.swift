import AppIntents
import SwiftUI
import WidgetKit

// The gallery offers one widget per design, so each can be seen before it is
// added. Any placed widget can switch design later through Edit Widget.
// A widget's `kind` must never change: placed widgets are tied to it.

protocol DesignIntent: WidgetConfigurationIntent {
    var design: Design { get }
}

// The menu's starting value belongs to the intent type, hence one per design.
struct TracksIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .tracks) var design: Design
}
struct CoverIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .cover) var design: Design
}
struct TurntableIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .turntable) var design: Design
}
struct CassetteIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .cassette) var design: Design
}
struct PosterIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .poster) var design: Design
}
struct SpinesIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .spines) var design: Design
}
struct ShelfIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .shelf) var design: Design
}

private func designWidget<Intent: DesignIntent>(
    kind: String, _ intent: Intent.Type, name: LocalizedStringResource, description: LocalizedStringResource
) -> some WidgetConfiguration {
    AppIntentConfiguration(kind: kind, intent: intent, provider: Provider<Intent>()) { WidgetFrame(entry: $0) }
        .configurationDisplayName(name)
        .description(description)
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge])
        .contentMarginsDisabled()
}

struct TracksWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "TracksWidget", TracksIntent.self, name: "Album Tracks",
                     description: "Every song on the album now playing. Click one to jump to it.")
    }
}

struct CoverWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "CoverWidget", CoverIntent.self, name: "Cover",
                     description: "The album cover melts into its own colours.")
    }
}

struct TurntableWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "TurntableWidget", TurntableIntent.self, name: "Turntable",
                     description: "A record with the cover as its label. The tonearm moves inward as the song plays.")
    }
}

struct CassetteWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "CassetteWidget", CassetteIntent.self, name: "Cassette",
                     description: "A mixtape with a handwritten label. Tape winds from reel to reel as the song plays.")
    }
}

struct PosterWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "PosterWidget", PosterIntent.self, name: "Poster",
                     description: "The song title as a gig poster, in the cover's strongest colour.")
    }
}

struct SpinesWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "SpinesWidget", SpinesIntent.self, name: "Record Spines",
                     description: "Your newest saved albums, pulled from the shelf. Click one to play it.")
    }
}

struct ShelfWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "ShelfWidget", ShelfIntent.self, name: "Album Shelf",
                     description: "Your saved albums on a shelf. The large size adds liked songs.")
    }
}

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

/// What every design shares: the helper-app check, the background, and the
/// picture version for a dimmed desktop.
private struct WidgetFrame: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: Entry

    var body: some View {
        Group {
            if !entry.hostIsRunning {
                MessageView(title: "Widget helper is off", detail: "Click to start it")
            } else if renderingMode == .accented, let snapshot = entry.snapshot {
                dimmed(snapshot)
            } else {
                DesignView(design: entry.design, family: family, entry: entry)
            }
        }
        .widgetURL(URL(string: "spotifywidget://open"))
        .containerBackground(for: .widget) {
            entry.hostIsRunning ? entry.design.background(entry.palette) : Palette.neutral.baseColor
        }
    }

    private func dimmed(_ snapshot: NSImage) -> some View {
        Image(nsImage: snapshot).resizable().widgetAccentedRenderingMode(.fullColor)
            .accessibilityHidden(true)
            .overlay {
                // The real design again, see-through, so its buttons still work.
                DesignView(design: entry.design, family: family, entry: entry)
                    .environment(\.progressDrawing, .space)
                    .opacity(0.02)
                    .overlayPreferenceValue(ProgressBarBounds.self) { anchors in
                        GeometryReader { area in
                            if entry.state.playingInterval != nil {
                                ForEach(anchors.indices, id: \.self) { index in
                                    let frame = area[anchors[index]]
                                    ProgressBar(entry: entry, color: .white)
                                        .frame(width: frame.width, height: frame.height)
                                        .offset(x: frame.minX, y: frame.minY)
                                }
                            }
                        }
                    }
            }
    }
}
