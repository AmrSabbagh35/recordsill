import AppIntents
import SwiftUI
import WidgetKit

// The gallery offers one widget per design, so each can be seen before it is
// added. Any placed widget can switch design later through Edit Widget.
// A widget's `kind` must never change: placed widgets are tied to it.

protocol DesignIntent: WidgetConfigurationIntent {
    var design: Design { get }
    var colour: ColourMode { get }
    /// Only designs that list albums or playlists use these.
    var pinned: [MusicEntity]? { get }
}

extension DesignIntent {
    var pinnedIDs: [String] { (pinned ?? []).map(\.id) }
}

// The menu's starting value belongs to the intent type, hence one per design.
struct TracksIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .tracks) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct ShelfIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .shelf) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct CoverIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .cover) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct TurntableIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .turntable) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct CassetteIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .cassette) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct PosterIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .poster) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct SpinesIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .spines) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct TicketIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .ticket) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct ClickWheelIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .ipod) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct BoomboxIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .boombox) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct CDIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .cd) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct PlaylistsIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .playlists) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct RecentIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .recent) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct QueueIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .queue) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct StatsIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .stats) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct MosaicIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .mosaic) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct JukeboxIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .jukebox) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct RadioIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .radio) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct FilmIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .film) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct NewspaperIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .newspaper) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct MinimalIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .minimal) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct ClockIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .clock) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}
struct DiaryIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .diary) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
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

struct ShelfWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "ShelfWidget", ShelfIntent.self, name: "Album Shelf",
                     description: "Your saved albums on a shelf. The large size adds liked songs.")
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

struct TicketWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "TicketWidget", TicketIntent.self, name: "Concert Ticket",
                     description: "The song as a ticket stub, with its track number and length.")
    }
}

struct ClickWheelWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "ClickWheelWidget", ClickWheelIntent.self, name: "Click Wheel",
                     description: "A pocket music player with a working wheel.")
    }
}

struct BoomboxWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "BoomboxWidget", BoomboxIntent.self, name: "Boombox",
                     description: "Two speakers with the cover in their cones, and a display between them.")
    }
}

struct CDWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "CDWidget", CDIntent.self, name: "CD Case",
                     description: "The cover printed on a disc, sliding out of its case.")
    }
}

struct PlaylistsWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "PlaylistsWidget", PlaylistsIntent.self, name: "Playlists",
                     description: "Your playlists as instant photos. Click one to play it.")
    }
}

struct RecentWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "RecentWidget", RecentIntent.self, name: "Recently Played",
                     description: "Flip through the albums you had on lately.")
    }
}

struct QueueWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "QueueWidget", QueueIntent.self, name: "Up Next",
                     description: "The next songs on a departure board.")
    }
}

struct StatsWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "StatsWidget", StatsIntent.self, name: "Top Artists",
                     description: "Your last four weeks as a festival line-up.")
    }
}

struct MosaicWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "MosaicWidget", MosaicIntent.self, name: "Cover Mosaic",
                     description: "A wall of your saved albums with the current cover lit up.")
    }
}

struct JukeboxWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "JukeboxWidget", JukeboxIntent.self, name: "Jukebox",
                     description: "Your liked songs on selection cards, A1 to D4.")
    }
}

struct RadioWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "RadioWidget", RadioIntent.self, name: "Radio Dial",
                     description: "Tune in to your playlists. The needle stands at the one playing.")
    }
}

struct FilmWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "FilmWidget", FilmIntent.self, name: "Film Strip",
                     description: "Recent albums as frames of film, the current one in the middle.")
    }
}

struct NewspaperWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "NewspaperWidget", NewspaperIntent.self, name: "Newspaper",
                     description: "The song makes the front page.")
    }
}

struct MinimalWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "MinimalWidget", MinimalIntent.self, name: "Minimal",
                     description: "Only the words and a thin line. Click anywhere to play or pause.")
    }
}

struct ClockWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "ClockWidget", ClockIntent.self, name: "Clock",
                     description: "The time in the colours of the music.")
    }
}

struct DiaryWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(kind: "DiaryWidget", DiaryIntent.self, name: "Listening Diary",
                     description: "A calendar where each day wears the cover it heard most.")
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
                MessageView(title: "Recordsill is not running", detail: "Click to start it").foregroundStyle(.white)
            } else {
                Group {
                    if renderingMode == .accented, let snapshot = entry.snapshot {
                        dimmed(snapshot)
                    } else {
                        DesignView(design: entry.design, family: family, entry: entry)
                    }
                }
                .modifier(Entrance(design: entry.design, song: entry.state.trackID))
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
                    .overlayPreferenceValue(ClockBounds.self) { place in
                        GeometryReader { area in
                            if let place {
                                let frame = area[place.bounds]
                                LiveTime(size: place.size).foregroundStyle(.white)
                                    .frame(width: frame.width, height: frame.height, alignment: .leading)
                                    .offset(x: frame.minX, y: frame.minY)
                            }
                        }
                    }
            }
    }
}
