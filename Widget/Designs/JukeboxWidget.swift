import AppIntents
import SwiftUI
import WidgetKit

struct JukeboxWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .jukebox, JukeboxIntent.self, kind: "JukeboxWidget",
            description: "Your liked songs on selection cards, A1 to D4.")
    }
}

struct JukeboxIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .jukebox) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// Liked songs on selection cards, A1 to D4.
struct JukeboxView: View {
    let entry: Entry
    let family: WidgetFamily
    private let paper = Color(red: 0.97, green: 0.94, blue: 0.86)
    private let ink = Color(red: 0.16, green: 0.1, blue: 0.1)

    var body: some View {
        CollectionGate(entry: entry, items: entry.catalog?.tracks ?? entry.library?.tracks) { songs in
            switch family {
            case .systemSmall:
                cards(songs, columns: 1, rows: 4, height: 32).padding(11).frame(maxWidth: .infinity, maxHeight: .infinity)
            case .systemLarge:
                VStack(spacing: 0) {
                    arch
                    cards(songs, columns: 2, rows: 8, height: 23).padding(.horizontal, 14)
                    Spacer(minLength: 0)
                }
            default:
                cards(songs, columns: 2, rows: 4, height: 32).padding(.horizontal, 14).frame(
                    maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    /// The lit dome, with the song now playing under the glass.
    private var arch: some View {
        ZStack(alignment: .bottom) {
            ForEach(
                Array(
                    [entry.palette.accentColor, Color(red: 1, green: 0.8, blue: 0.35), Color(red: 0.95, green: 0.45, blue: 0.3)]
                        .enumerated()), id: \.offset
            ) { index, colour in
                UnevenRoundedRectangle(topLeadingRadius: 78 - CGFloat(index) * 8, topTrailingRadius: 78 - CGFloat(index) * 8)
                    .strokeBorder(colour, lineWidth: 4)
                    .padding(.horizontal, 8 + CGFloat(index) * 8)
                    .padding(.top, 8 + CGFloat(index) * 8)
                    .padding(.bottom, -8)
            }
            HStack(spacing: 10) {
                CoverImage(image: entry.artwork).frame(width: 52, height: 52).clipShape(Circle())
                TrackText(entry: entry, titleSize: 14, titleLines: 1)
                Spacer(minLength: 0)
                ControlsView(entry: entry, size: 32, spacing: 0)
            }
            .padding(.horizontal, 44)
            .padding(.bottom, 10)
        }
        .frame(height: 108)
        .clipped()
        .padding(.bottom, 6)
    }

    private func cards(_ songs: [Library.Item], columns: Int, rows: Int, height: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 6) {
            // A short list gets wider cards instead of an empty column.
            ForEach(0..<(songs.count <= rows ? 1 : columns), id: \.self) { column in
                VStack(spacing: 3) {
                    ForEach(0..<rows, id: \.self) { row in
                        let index = column * rows + row
                        if index < songs.count { card(songs[index], index, height) } else { Color.clear.frame(height: height) }
                    }
                }
            }
        }
    }

    private func card(_ song: Library.Item, _ index: Int, _ height: CGFloat) -> some View {
        let code = "\(["A", "B", "C", "D"][index / 4 % 4])\(index % 4 + 1)"
        let isCurrent = song.uri == entry.state.trackID
        return AlbumButton(album: song) {
            HStack(spacing: 6) {
                Text(code).font(.system(size: 12, weight: .heavy, design: .rounded)).foregroundStyle(entry.palette.onAccent)
                    .frame(width: 26).frame(maxHeight: .infinity).background(entry.palette.accentColor)
                VStack(alignment: .leading, spacing: 0) {
                    Text(song.title.withoutCredits).font(.system(size: 12, weight: .bold))
                    if height > 30 { Text(song.artist).font(.system(size: 11)).opacity(0.85) }
                }
                .lineLimit(1)
                Spacer(minLength: 0)
                if isCurrent { Image(systemName: "speaker.wave.2.fill").font(.system(size: 10)).padding(.trailing, 6) }
            }
            .foregroundStyle(ink)
            .frame(height: height)
            .background(isCurrent ? .white : paper)
            .clipShape(RoundedRectangle(cornerRadius: 3))
            .contentShape(Rectangle())
        }
        .accessibilityLabel("\(code), play \(song.title) by \(song.artist)")
    }
}
