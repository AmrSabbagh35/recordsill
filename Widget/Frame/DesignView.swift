import SwiftUI
import WidgetKit

/// Draws a design in the size it is shown at.
struct DesignView: View {
    let design: Design
    let family: WidgetFamily
    let entry: Entry

    var body: some View {
        content.foregroundStyle(entry.palette.inkColor)
    }

    @ViewBuilder private var content: some View {
        if family == .systemExtraLarge {
            HStack(spacing: 0) {
                DesignView(design: design == .tracks ? .cover : design, family: .systemLarge, entry: entry)
                    .frame(width: 344)
                    .background(design.background(entry.palette))
                AlbumPanel(entry: entry).background(entry.palette.baseColor)
            }
        } else {
            switch design {
            case .tracks: TracksView(entry: entry, family: family)
            case .cover: CoverView(entry: entry, family: family)
            case .turntable: TurntableView(entry: entry, family: family)
            case .cassette: CassetteView(entry: entry, family: family)
            case .poster: PosterView(entry: entry, family: family)
            case .spines: SpinesView(entry: entry, family: family)
            case .shelf: ShelfView(entry: entry, family: family)
            case .ticket: TicketView(entry: entry, family: family)
            case .clickWheel: ClickWheelView(entry: entry, family: family)
            case .boombox: BoomboxView(entry: entry, family: family)
            case .cd: CDView(entry: entry, family: family)
            case .playlists: PlaylistsView(entry: entry, family: family)
            case .recent: RecentView(entry: entry, family: family)
            case .queue: QueueView(entry: entry, family: family)
            case .stats: StatsView(entry: entry, family: family)
            case .mosaic: MosaicView(entry: entry, family: family)
            case .jukebox: JukeboxView(entry: entry, family: family)
            case .radio: RadioView(entry: entry, family: family)
            case .film: FilmView(entry: entry, family: family)
            case .newspaper: NewspaperView(entry: entry, family: family)
            case .minimal: MinimalView(entry: entry, family: family)
            case .clock: ClockView(entry: entry, family: family)
            case .diary: DiaryView(entry: entry, family: family)
            }
        }
    }

    /// The design as a picture, for when macOS dims the desktop. In that state
    /// it flattens drawn colours to white but leaves pictures alone.
    @MainActor
    static func snapshot(_ design: Design, family: WidgetFamily, entry: Entry, size: CGSize) -> NSImage? {
        let renderer = ImageRenderer(
            content: DesignView(design: design, family: family, entry: entry)
                .frame(width: size.width, height: size.height)
                .background(design.background(entry.palette))
                .environment(\.progressDrawing, .snapshot)
                .environment(\.colorScheme, .dark))
        renderer.scale = 2
        guard let image = renderer.cgImage,
            let data = NSBitmapImageRep(cgImage: image).representation(using: .jpeg, properties: [.compressionFactor: 0.9]),
            let result = NSImage(data: data)
        else { return nil }
        result.size = size
        return result
    }
}
