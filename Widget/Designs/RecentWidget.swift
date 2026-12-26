import AppIntents
import SwiftUI
import WidgetKit

struct RecentWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .recent, RecentIntent.self, kind: "RecentWidget",
            description: "Flip through the albums you had on lately.")
    }
}

struct RecentIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .recent) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// Recent albums standing in a row, the latest one facing you.
struct RecentView: View {
    let entry: Entry
    let family: WidgetFamily

    var body: some View {
        CollectionGate(entry: entry, items: entry.collections?.recent) { albums in
            switch family {
            case .systemSmall:
                VStack(spacing: 8) {
                    flow(albums.prefix(3), size: 92, spread: 46)
                    caption(albums[0], size: 12)
                }
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .systemLarge:
                VStack(spacing: 0) {
                    flow(albums.prefix(5), size: 138, spread: 62).padding(.top, 16)
                    caption(albums[0], size: 14).padding(.top, 10)
                    Spacer(minLength: 8)
                    VStack(spacing: 5) {
                        ForEach(albums.dropFirst().prefix(4)) { album in
                            AlbumButton(album: album) {
                                HStack(spacing: 8) {
                                    CoverImage(image: entry.cover(of: album), placeholderSize: 11).frame(width: 26, height: 26)
                                        .clipShape(RoundedRectangle(cornerRadius: 3))
                                    Text(album.title).font(.system(size: 12, weight: .semibold)).lineLimit(1).layoutPriority(1)
                                    Spacer(minLength: 8)
                                    Text(album.artist).font(.system(size: 11)).opacity(0.8).lineLimit(1)
                                }
                                .contentShape(Rectangle())
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                }
            default:
                VStack(spacing: 7) {
                    flow(albums.prefix(5), size: 100, spread: 62)
                    caption(albums[0], size: 13)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func caption(_ album: Library.Item, size: CGFloat) -> some View {
        VStack(spacing: 0) {
            Text(album.title).font(.system(size: size, weight: .bold))
            Text(album.artist).font(.system(size: 11, weight: .medium)).opacity(0.85)
        }
        .lineLimit(1)
        .accessibilityHidden(true)
    }

    private func flow(_ albums: ArraySlice<Library.Item>, size: CGFloat, spread: CGFloat) -> some View {
        ZStack {
            ForEach(Array(albums.enumerated()).reversed(), id: \.element.id) { index, album in
                // 0 in the middle, then alternately right and left.
                let step = CGFloat((index + 1) / 2)
                let side: CGFloat = index.isMultiple(of: 2) ? -1 : 1
                AlbumButton(album: album) {
                    CoverImage(image: entry.cover(of: album), placeholderSize: size * 0.3)
                        .background(Color(white: 0.2))
                        .frame(width: size, height: size)
                        .overlay { Color.black.opacity(index == 0 ? 0 : 0.2 * step) }
                        .border(.white.opacity(0.15), width: 0.5)
                }
                .rotation3DEffect(.degrees(index == 0 ? 0 : Double(-side) * 48), axis: (0, 1, 0), perspective: 0.5)
                .scaleEffect(index == 0 ? 1 : 0.9 - 0.06 * (step - 1))
                .offset(x: index == 0 ? 0 : side * (spread + (step - 1) * spread * 0.62))
                .shadow(color: .black.opacity(0.4), radius: 4, y: 3)
            }
        }
        .frame(height: size)
    }
}
