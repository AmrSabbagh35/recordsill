import AppIntents
import SwiftUI
import WidgetKit

struct ShelfWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .shelf, ShelfIntent.self, kind: "ShelfWidget",
            description: "Your saved albums on a shelf. The large size adds liked songs.")
    }
}

struct ShelfIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .shelf) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// Saved albums on a shelf.
struct ShelfView: View {
    let entry: Entry
    let family: WidgetFamily

    var body: some View {
        switch family {
        case .systemSmall: SmallShelfView(entry: entry)
        case .systemLarge: LargeShelfView(entry: entry)
        default: MediumShelfView(entry: entry)
        }
    }
}

/// Albums stand on a ledge, with the player above and liked songs below.
private struct LargeShelfView: View {
    let entry: Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            player.frame(height: 116)
            LibraryGate(library: entry.library) { library in
                AlbumShelf(entry: entry, albums: library.albums).padding(.top, 10)
                if !library.tracks.isEmpty { songs(library.tracks).padding(.top, 10) }
                Spacer(minLength: 0)
            }
        }
    }

    private var player: some View {
        HStack(spacing: 0) {
            CoverImage(image: entry.artwork, placeholderSize: 30)
                .frame(width: 140)
                .mask(
                    LinearGradient(
                        stops: [.init(color: .black, location: 0.6), .init(color: .clear, location: 1)],
                        startPoint: .leading, endPoint: .trailing)
                )
                .mask(
                    LinearGradient(
                        stops: [.init(color: .black, location: 0.72), .init(color: .clear, location: 1)],
                        startPoint: .top, endPoint: .bottom))
            VStack(alignment: .leading, spacing: 0) {
                TrackText(entry: entry, titleLines: 1)
                Spacer(minLength: 4)
                ProgressBar(entry: entry, color: entry.palette.accentColor).padding(.bottom, 6)
                ControlsView(entry: entry, size: 34).frame(maxWidth: .infinity)
            }
            .padding(.top, 18)
            .padding(.leading, 6)
            .padding(.trailing, 18)
        }
    }

    private func songs(_ tracks: [Library.Item]) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("Liked songs").font(.system(size: 11, weight: .semibold)).opacity(0.8)
            ForEach(tracks) { track in
                let isCurrent = track.uri == entry.state.trackID
                Button(intent: PlayItemIntent(uri: track.uri)) {
                    HStack(spacing: 8) {
                        CoverImage(image: entry.cover(of: track), placeholderSize: 11)
                            .frame(width: 24, height: 24).clipShape(RoundedRectangle(cornerRadius: 3))
                        Text(track.title.withoutCredits).font(.system(size: 12, weight: .semibold)).lineLimit(1).layoutPriority(1)
                        Spacer(minLength: 8)
                        Text(track.artist).font(.system(size: 11)).opacity(0.8).lineLimit(1)
                        if isCurrent { Image(systemName: "speaker.wave.2.fill").font(.system(size: 10)) }
                    }
                    .foregroundStyle(isCurrent ? entry.palette.accentColor : entry.palette.inkColor)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Play \(track.title) by \(track.artist)")
            }
        }
        .padding(.horizontal, 18)
    }
}

private struct MediumShelfView: View {
    let entry: Entry

    var body: some View {
        LibraryGate(library: entry.library) { library in
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    TrackText(entry: entry, titleSize: 13, titleLines: 1)
                    Spacer(minLength: 0)
                    ControlsView(entry: entry, size: 30, spacing: 2)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                Spacer(minLength: 0)
                AlbumShelf(entry: entry, albums: library.albums).padding(.bottom, 11)
            }
        }
    }
}

/// Four covers edge to edge. The playing album is marked.
private struct SmallShelfView: View {
    let entry: Entry

    var body: some View {
        LibraryGate(library: entry.library) { library in
            VStack(spacing: 2) {
                row(library.albums.prefix(2))
                if library.albums.count > 2 { row(library.albums.dropFirst(2).prefix(2)) }
            }
        }
    }

    private func row(_ albums: ArraySlice<Library.Item>) -> some View {
        HStack(spacing: 2) {
            ForEach(albums) { album in
                AlbumButton(album: album) {
                    CoverImage(image: entry.cover(of: album), placeholderSize: 26)
                        .overlay {
                            if !entry.isStopped, album.title == entry.state.album {
                                Color.black.opacity(0.4)
                                Image(systemName: entry.isPlaying ? "speaker.wave.2.fill" : "pause.fill").font(
                                    .system(size: 20, weight: .bold)
                                ).foregroundStyle(.white)
                            }
                        }
                }
            }
        }
    }
}

private struct AlbumShelf: View {
    let entry: Entry
    let albums: [Library.Item]
    private let sleeve: CGFloat = 68

    var body: some View {
        VStack(spacing: 9) {
            spread { album in
                AlbumButton(album: album) {
                    ZStack {
                        // The record of the album now playing slides out of its sleeve.
                        if !entry.isStopped, album.title == entry.state.album {
                            VinylView(label: nil, labelColor: entry.palette.accentColor).frame(width: 62, height: 62).offset(
                                x: 13)
                        }
                        CoverImage(image: entry.cover(of: album))
                            .frame(width: sleeve, height: sleeve)
                            .clipShape(RoundedRectangle(cornerRadius: 2))
                            .shadow(color: .black.opacity(0.35), radius: 3, x: 1, y: 2)
                    }
                    .frame(width: sleeve, height: sleeve)
                }
            }
            .background(alignment: .bottom) {
                ledge.offset(y: 7)
            }
            spread { album in
                Text(album.title).font(.system(size: 11)).opacity(0.85).lineLimit(1).frame(width: sleeve, alignment: .leading)
            }
            .accessibilityHidden(true)
        }
    }

    /// A plank as wide as the row of covers: a lit top and a darker front.
    private var ledge: some View {
        VStack(spacing: 0) {
            Rectangle().fill(entry.palette.inkColor.opacity(0.3)).frame(height: 3)
            Rectangle().fill(entry.palette.inkColor.opacity(0.14)).frame(height: 5)
        }
        .clipShape(RoundedRectangle(cornerRadius: 2))
        .shadow(color: .black.opacity(0.3), radius: 2, y: 2)
        .padding(.horizontal, 12)
    }

    /// Four equal places, even when there are fewer albums.
    private func spread(@ViewBuilder item: @escaping (Library.Item) -> some View) -> some View {
        HStack(spacing: 0) {
            ForEach(0..<Library.albumCount, id: \.self) { index in
                if index > 0 { Spacer(minLength: 0) }
                if index < albums.count { item(albums[index]) } else { Color.clear.frame(width: sleeve, height: 1) }
            }
        }
        .padding(.horizontal, 18)
    }
}
