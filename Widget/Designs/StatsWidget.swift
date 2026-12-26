import AppIntents
import SwiftUI
import WidgetKit

struct StatsWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .stats, StatsIntent.self, kind: "StatsWidget",
            description: "Your last four weeks as a festival line-up.")
    }
}

struct StatsIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .stats) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// Top artists as a festival poster: the bigger the name, the more you played.
struct StatsView: View {
    let entry: Entry
    let family: WidgetFamily

    var body: some View {
        CollectionGate(entry: entry, items: entry.collections?.topArtists) { artists in
            let palette = (artists[0].palette ?? .neutral).adjusted(to: entry.colourNow)
            ZStack {
                palette.baseColor
                switch family {
                case .systemSmall: small(artists)
                case .systemLarge: large(artists, palette)
                default: medium(artists, palette)
                }
            }
            .foregroundStyle(palette.inkColor)
        }
    }

    private func small(_ artists: [Library.Item]) -> some View {
        AlbumButton(album: artists[0]) {
            VStack(spacing: 6) {
                portrait(artists[0], size: 78)
                Headline(text: artists[0].title, box: CGSize(width: 140, height: 46), isCentered: true)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
    }

    private func medium(_ artists: [Library.Item], _ palette: Palette) -> some View {
        HStack(spacing: 14) {
            AlbumButton(album: artists[0]) { portrait(artists[0], size: 116) }
            VStack(spacing: 5) {
                Headline(text: artists[0].title, box: CGSize(width: 184, height: 62), isCentered: true).foregroundStyle(
                    palette.accentColor)
                names(artists.dropFirst().prefix(2), size: 16)
                names(artists.dropFirst(3).prefix(3), size: 12)
            }
            .frame(width: 184)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func large(_ artists: [Library.Item], _ palette: Palette) -> some View {
        VStack(spacing: 0) {
            AlbumButton(album: artists[0]) { portrait(artists[0], size: 96) }
            Headline(text: artists[0].title, box: CGSize(width: 308, height: 62), isCentered: true)
                .foregroundStyle(palette.accentColor).padding(.top, 6)
            names(artists.dropFirst().prefix(2), size: 19).padding(.top, 2)
            names(artists.dropFirst(3).prefix(3), size: 14).padding(.top, 3)
            Spacer(minLength: 6)
            if let songs = entry.collections?.topTracks, !songs.isEmpty {
                Rectangle().fill(palette.accentColor).frame(height: 1.5)
                VStack(spacing: 0) {
                    ForEach(songs.prefix(3)) { song in
                        AlbumButton(album: song) {
                            HStack(spacing: 8) {
                                Text(song.title.withoutCredits).font(.system(size: 12, weight: .bold)).lineLimit(1)
                                    .layoutPriority(1)
                                Spacer(minLength: 8)
                                Text(song.artist).font(.system(size: 11)).opacity(0.85).lineLimit(1)
                            }
                            .frame(height: 22)
                            .contentShape(Rectangle())
                        }
                    }
                }
                .padding(.top, 5)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }

    private func portrait(_ artist: Library.Item, size: CGFloat) -> some View {
        CoverImage(image: entry.cover(of: artist), placeholderSize: size * 0.3).background(Color(white: 0.25)).frame(
            width: size, height: size
        ).clipShape(Circle())
    }

    private func names(_ artists: ArraySlice<Library.Item>, size: CGFloat) -> some View {
        Text(artists.map { $0.title.uppercased() }.joined(separator: "  ·  "))
            .font(.system(size: size, weight: .heavy).width(.condensed)).lineLimit(1).minimumScaleFactor(0.6)
    }
}
