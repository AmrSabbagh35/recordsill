import AppIntents
import SwiftUI
import WidgetKit

/// The looks a widget can have. Every design supports every size; in extra
/// large, the design sits beside the album's full track list.
enum Design: String, AppEnum {
    case tracks, cover, turntable, cassette, poster, spines, shelf
    case ticket, ipod, boombox, cd, playlists, recent, queue, stats
    case mosaic, jukebox, radio, film, newspaper, minimal, clock, diary

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Design"
    static let caseDisplayRepresentations: [Design: DisplayRepresentation] = [
        .tracks: "Album Tracks", .cover: "Cover", .turntable: "Turntable", .cassette: "Cassette",
        .poster: "Poster", .spines: "Record Spines", .shelf: "Album Shelf",
        .ticket: "Concert Ticket", .ipod: "Click Wheel", .boombox: "Boombox", .cd: "CD Case",
        .playlists: "Playlists", .recent: "Recently Played", .queue: "Up Next", .stats: "Top Artists",
        .mosaic: "Cover Mosaic", .jukebox: "Jukebox", .radio: "Radio Dial", .film: "Film Strip",
        .newspaper: "Newspaper", .minimal: "Minimal", .clock: "Clock", .diary: "Listening Diary",
    ]

    /// Designs that draw how far the song has got need entries along the way.
    var followsProgress: Bool { self == .turntable || self == .cassette }

    var showsDate: Bool { [.newspaper, .clock, .diary].contains(self) }

    func background(_ palette: Palette) -> Color {
        switch self {
        case .poster: palette.accentColor
        default: palette.baseColor
        }
    }
}

struct DesignView: View {
    let design: Design
    let family: WidgetFamily
    let entry: Entry

    var body: some View {
        content.foregroundStyle(entry.palette.inkColor)
    }

    @ViewBuilder private var content: some View {
        switch (design, family) {
        case (_, .systemExtraLarge):
            HStack(spacing: 0) {
                DesignView(design: design == .tracks ? .cover : design, family: .systemLarge, entry: entry)
                    .frame(width: 344)
                    .background(design.background(entry.palette))
                AlbumPanel(entry: entry).background(entry.palette.baseColor)
            }
        case (.tracks, .systemSmall): SmallTracksView(entry: entry)
        case (.tracks, .systemLarge): LargeTracksView(entry: entry)
        case (.tracks, _): TracksView(entry: entry)
        case (.cover, .systemSmall): SmallCoverView(entry: entry)
        case (.cover, .systemLarge): LargeCoverView(entry: entry)
        case (.cover, _): CoverView(entry: entry)
        case (.turntable, .systemSmall): SmallTurntableView(entry: entry)
        case (.turntable, .systemLarge): LargeTurntableView(entry: entry)
        case (.turntable, _): TurntableView(entry: entry)
        case (.cassette, .systemSmall): CassetteView(entry: entry, isCompact: true)
        case (.cassette, .systemLarge): LargeCassetteView(entry: entry)
        case (.cassette, _): CassetteView(entry: entry)
        case (.poster, .systemSmall): SmallPosterView(entry: entry)
        case (.poster, .systemLarge): PosterView(entry: entry)
        case (.poster, _): MediumPosterView(entry: entry)
        case (.spines, .systemSmall): SmallSpinesView(entry: entry)
        case (.spines, .systemLarge): LargeSpinesView(entry: entry)
        case (.spines, _): SpinesView(entry: entry)
        case (.shelf, .systemSmall): SmallShelfView(entry: entry)
        case (.shelf, .systemLarge): ShelfView(entry: entry)
        case (.shelf, _): MediumShelfView(entry: entry)
        case (.ticket, _): TicketView(entry: entry, family: family)
        case (.ipod, _): ClickWheelView(entry: entry, family: family)
        case (.boombox, _): BoomboxView(entry: entry, family: family)
        case (.cd, _): CDView(entry: entry, family: family)
        case (.playlists, _): PlaylistsView(entry: entry, family: family)
        case (.recent, _): RecentView(entry: entry, family: family)
        case (.queue, _): QueueView(entry: entry, family: family)
        case (.stats, _): LineupView(entry: entry, family: family)
        case (.mosaic, _): MosaicView(entry: entry, family: family)
        case (.jukebox, _): JukeboxView(entry: entry, family: family)
        case (.radio, _): RadioView(entry: entry, family: family)
        case (.film, _): FilmView(entry: entry, family: family)
        case (.newspaper, _): NewspaperView(entry: entry, family: family)
        case (.minimal, _): MinimalView(entry: entry, family: family)
        case (.clock, _): ClockView(entry: entry, family: family)
        case (.diary, _): DiaryView(entry: entry, family: family)
        }
    }

    /// The design as a picture, for when macOS dims the desktop. In that state
    /// it flattens drawn colours to white but leaves pictures alone.
    @MainActor
    static func snapshot(_ design: Design, family: WidgetFamily, entry: Entry, size: CGSize) -> NSImage? {
        let renderer = ImageRenderer(content: DesignView(design: design, family: family, entry: entry)
            .frame(width: size.width, height: size.height)
            .background(design.background(entry.palette))
            .environment(\.progressDrawing, .snapshot)
            .environment(\.colorScheme, .dark))
        renderer.scale = 2
        guard let image = renderer.cgImage,
              let data = NSBitmapImageRep(cgImage: image).representation(using: .jpeg, properties: [.compressionFactor: 0.9]),
              let result = NSImage(data: data) else { return nil }
        result.size = size
        return result
    }
}
