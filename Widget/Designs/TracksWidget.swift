import AppIntents
import SwiftUI
import WidgetKit

struct TracksWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .tracks, TracksIntent.self, kind: "TracksWidget",
            description: "Every song on the album now playing. Click one to jump to it.")
    }
}

struct TracksIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .tracks) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// Every song on the album now playing.
struct TracksView: View {
    let entry: Entry
    let family: WidgetFamily

    var body: some View {
        switch family {
        case .systemSmall: SmallTracksView(entry: entry)
        case .systemLarge: LargeTracksView(entry: entry)
        default: MediumTracksView(entry: entry)
        }
    }
}

private struct LargeTracksView: View {
    let entry: Entry

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                CoverImage(image: entry.artwork, placeholderSize: 28)
                    .frame(width: 116)
                    .mask(
                        LinearGradient(
                            stops: [.init(color: .black, location: 0.6), .init(color: .clear, location: 1)],
                            startPoint: .leading, endPoint: .trailing))
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.isStopped ? "Nothing playing" : entry.album?.title ?? entry.state.album)
                        .font(.system(size: 15, weight: .bold)).lineLimit(2)
                    Text(entry.isStopped ? "Press play" : entry.album?.artist ?? entry.state.artist)
                        .font(.system(size: 12, weight: .medium)).opacity(0.85).lineLimit(1)
                }
                .padding(.leading, 4)
                Spacer(minLength: 6)
                ControlsView(entry: entry, size: 34, spacing: 0).padding(.trailing, 14)
            }
            .frame(height: 98)
            if let album = entry.album {
                TrackList(entry: entry, album: album, height: 232)
                    .padding(.horizontal, 12)
                    .padding(.top, 6)
                Spacer(minLength: 0)
            } else {
                NoTracksView(entry: entry)
            }
        }
    }
}

private struct MediumTracksView: View {
    let entry: Entry

    var body: some View {
        HStack(spacing: 0) {
            CoverImage(image: entry.artwork, placeholderSize: 30)
                .overlay {
                    LinearGradient(
                        colors: [entry.palette.baseColor.opacity(0), entry.palette.baseColor],
                        startPoint: UnitPoint(x: 0.5, y: 0.35), endPoint: UnitPoint(x: 0.5, y: 0.95))
                }
                .overlay(alignment: .bottom) { ControlsView(entry: entry, size: 34, spacing: 0).padding(.bottom, 12) }
                .frame(width: 132)
                .background {
                    // Softens the edge between the cover and the list.
                    LinearGradient(colors: [.black.opacity(0.35), .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 12).offset(x: 72)
                }
            if let album = entry.album {
                TrackList(entry: entry, album: album, height: 144, maxColumns: 1, showsDuration: false)
                    .padding(.horizontal, 10)
                    .frame(maxHeight: .infinity)
            } else {
                NoTracksView(entry: entry).frame(maxWidth: .infinity)
            }
        }
    }
}

/// The track number, set as large as the space allows.
private struct SmallTracksView: View {
    let entry: Entry

    var body: some View {
        if let album = entry.album, let index = album.index(of: entry.state) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 8) {
                    Text("\(index + 1)")
                        .font(.system(size: 100, weight: .black).width(.compressed))
                        .foregroundStyle(entry.palette.accentColor)
                        .frame(height: 76)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("of \(album.tracks.count)").font(.system(size: 13, weight: .bold))
                        CoverImage(image: entry.artwork).frame(width: 40, height: 40).clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                    .padding(.top, 4)
                }
                Spacer(minLength: 0)
                HStack(alignment: .bottom, spacing: 6) {
                    TrackText(entry: entry, titleSize: 13, titleLines: entry.state.title.withoutCredits.linesInSmallWidget)
                    Spacer(minLength: 0)
                    PlayButton(entry: entry, size: 32, fill: entry.palette.accentColor, foreground: entry.palette.onAccent)
                }
            }
            .padding(13)
        } else {
            CoverView(entry: entry, family: .systemSmall)
        }
    }
}
