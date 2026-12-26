import AppIntents
import SwiftUI
import WidgetKit

/// The album's songs, like the back of a record sleeve. The one now playing is
/// filled in with the cover's colour and carries the progress bar.
struct TrackList: View {
    let entry: Entry
    let album: Album
    /// Room for the whole list. Rows shrink a little before a second column
    /// or page buttons are used.
    let height: CGFloat
    var maxColumns = 2
    var showsDuration = true

    var body: some View {
        let count = album.tracks.count
        let mostRows = Int(height / 19)
        let columns = count <= mostRows ? 1 : maxColumns
        let isPaged = count > mostRows * columns
        // Pages use comfortable rows and give the last one to the buttons.
        // Otherwise the songs are split evenly between the columns.
        let rowsUsed = isPaged ? Int(height / 23) - 1 : (count + columns - 1) / columns
        let rowHeight = min(24.5, height / CGFloat(isPaged ? rowsUsed + 1 : max(rowsUsed, 1)))
        let perPage = rowsUsed * columns
        let pages = max(1, (count + perPage - 1) / perPage)
        let current = album.index(of: entry.state)
        let shifted = ((current ?? 0) / perPage + album.pageShift) % pages
        let start = (shifted + pages) % pages * perPage
        let end = min(start + perPage, count)

        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 8) {
                ForEach(0..<columns, id: \.self) { column in
                    VStack(spacing: 0) {
                        ForEach(0..<rowsUsed, id: \.self) { row in
                            let index = start + column * rowsUsed + row
                            if index < end {
                                TrackRow(
                                    entry: entry, track: album.tracks[index], number: index + 1, isCurrent: index == current,
                                    showsDuration: showsDuration && columns == 1
                                )
                                .frame(height: rowHeight)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .top)
                }
            }
            if isPaged {
                HStack(spacing: 6) {
                    pageButton(.previous, "chevron.left", "Previous songs", rowHeight)
                    Text("\(start + 1)–\(end) of \(count)").font(.system(size: 11, weight: .medium)).monospacedDigit().opacity(
                        0.85)
                    pageButton(.next, "chevron.right", "More songs", rowHeight)
                }
                .frame(height: rowHeight)
            }
        }
    }

    private func pageButton(_ request: PageRequest, _ symbol: String, _ label: String, _ rowHeight: CGFloat) -> some View {
        Button(intent: TurnPageIntent(request)) {
            Image(systemName: symbol).font(.system(size: 11, weight: .bold))
                .frame(width: 34, height: rowHeight - 4)
                .background(entry.palette.inkColor.opacity(0.12), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

private struct TrackRow: View {
    let entry: Entry
    let track: Album.Track
    let number: Int
    let isCurrent: Bool
    let showsDuration: Bool

    var body: some View {
        let ink = entry.palette.onAccent
        Button(intent: PlayItemIntent(uri: track.uri)) {
            HStack(spacing: 7) {
                Group {
                    if isCurrent {
                        Image(systemName: entry.isPlaying ? "speaker.wave.2.fill" : "pause.fill").font(
                            .system(size: 10, weight: .bold))
                    } else {
                        Text("\(number)").font(.system(size: 11, weight: .semibold)).monospacedDigit().foregroundStyle(
                            entry.palette.accentColor)
                    }
                }
                .frame(width: 18)
                Text(track.title.withoutCredits).font(.system(size: 12, weight: isCurrent ? .bold : .medium)).lineLimit(1)
                Spacer(minLength: 0)
                if showsDuration {
                    Text(Duration.seconds(track.duration).formatted(.time(pattern: .minuteSecond)))
                        .font(.system(size: 11)).monospacedDigit().opacity(isCurrent ? 1 : 0.75)
                }
            }
            .padding(.horizontal, 6)
            .offset(y: isCurrent ? -1.5 : 0)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(isCurrent ? ink : entry.palette.inkColor)
            .background {
                if isCurrent { RoundedRectangle(cornerRadius: 5).fill(entry.palette.accentColor) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Play track \(number), \(track.title)")
        .overlay(alignment: .bottom) {
            if isCurrent {
                ProgressBar(entry: entry, color: ink, track: ink.opacity(0.25))
                    .scaleEffect(y: 0.5).padding(.horizontal, 7).allowsHitTesting(false)
            }
        }
    }
}

/// Stands in when there is no track list, and says why.
struct NoTracksView: View {
    let entry: Entry

    var body: some View {
        if entry.isStopped {
            MessageView(title: "No album playing", detail: "Play one to see its songs")
        } else if entry.library == nil {
            LibraryGate(library: nil) { _ in EmptyView() }
        } else {
            MessageView(title: "No track list", detail: "Spotify has none for this item")
        }
    }
}

/// The right half of every extra-large widget.
struct AlbumPanel: View {
    let entry: Entry

    var body: some View {
        if let album = entry.album {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(album.title).font(.system(size: 16, weight: .bold)).lineLimit(1)
                        Text("\(album.artist) · \(album.tracks.count) \(album.tracks.count == 1 ? "song" : "songs")")
                            .font(.system(size: 12, weight: .medium)).opacity(0.85).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    ExtrasView(entry: entry, parts: [.shuffle, .repeat, .like])
                }
                TrackList(entry: entry, album: album, height: 270).padding(.top, 8).padding(.horizontal, -6)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 22)
            .padding(.top, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            NoTracksView(entry: entry)
        }
    }
}
