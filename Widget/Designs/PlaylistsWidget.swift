import AppIntents
import SwiftUI
import WidgetKit

struct PlaylistsWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .playlists, PlaylistsIntent.self, kind: "PlaylistsWidget",
            description: "Your playlists as instant photos. Click one to play it.")
    }
}

struct PlaylistsIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .playlists) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// Playlists as instant photos, laid down slightly crooked.
struct PlaylistsView: View {
    let entry: Entry
    let family: WidgetFamily
    private let tilts: [Double] = [-3, 2, -1.5, 3, 2.5, -2, 1.5, -3]

    var body: some View {
        CollectionGate(entry: entry, items: entry.collections?.playlists) { playlists in
            switch family {
            case .systemSmall:
                ZStack {
                    if playlists.count > 1 { photo(playlists[1], width: 92).rotationEffect(.degrees(9)).offset(x: 26, y: 6) }
                    photo(playlists[0], width: 104).rotationEffect(.degrees(-5)).offset(x: -14)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .systemLarge:
                VStack(spacing: 24) {
                    if playlists.count > 6 {
                        row(playlists.prefix(4), from: 0, width: 76)
                        row(playlists.dropFirst(4).prefix(4), from: 4, width: 76)
                    } else {
                        row(playlists.prefix(3), from: 0, width: 98)
                        if playlists.count > 3 { row(playlists.dropFirst(3).prefix(3), from: 3, width: 98) }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            default:
                row(playlists.prefix(4), from: 0, width: 76).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func row(_ playlists: ArraySlice<Library.Item>, from start: Int, width: CGFloat) -> some View {
        HStack(spacing: 5) {
            ForEach(Array(playlists.enumerated()), id: \.element.id) { index, playlist in
                photo(playlist, width: width).rotationEffect(.degrees(tilts[(start + index) % tilts.count]))
            }
        }
    }

    private func photo(_ playlist: Library.Item, width: CGFloat) -> some View {
        AlbumButton(album: playlist) {
            VStack(spacing: 0) {
                CoverImage(image: entry.cover(of: playlist)).background(Color(white: 0.25)).frame(
                    width: width - 10, height: width - 10)
                Text(playlist.title).font(.custom("Noteworthy-Bold", size: width > 90 ? 13 : 11)).lineLimit(width > 90 ? 1 : 2)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color(white: 0.15))
                    .frame(width: width - 8, height: width > 90 ? 26 : 34)
            }
            .padding(.top, 5)
            .frame(width: width)
            .background(Color(red: 0.97, green: 0.96, blue: 0.93))
            .shadow(color: .black.opacity(0.35), radius: 3, y: 2)
        }
    }
}
