import AppIntents
import AppKit
import SwiftUI
import WidgetKit

struct PosterWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .poster, PosterIntent.self, kind: "PosterWidget",
            description: "The song title as a gig poster, in the cover's strongest colour.")
    }
}

struct PosterIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .poster) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// The song title as a gig poster.
struct PosterView: View {
    let entry: Entry
    let family: WidgetFamily

    var body: some View {
        switch family {
        case .systemSmall: SmallPosterView(entry: entry)
        case .systemLarge: LargePosterView(entry: entry)
        default: MediumPosterView(entry: entry)
        }
    }
}

private struct LargePosterView: View {
    let entry: Entry

    var body: some View {
        let ink = entry.palette.onAccent
        ZStack(alignment: .topLeading) {
            CoverImage(image: entry.artwork, placeholderSize: 48)
                .background(entry.palette.baseColor)
                .frame(width: 222, height: 222)
                .clipShape(Circle())
                .position(x: 262, y: 262)
            Headline(text: entry.isStopped ? "Nothing playing" : entry.state.title, box: CGSize(width: 308, height: 138))
                .padding(.leading, 18)
                .padding(.top, 14)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.isStopped ? "Press play to start Spotify" : entry.state.artist)
                    .font(.system(size: 14, weight: .bold)).lineLimit(3)
                if !entry.isStopped { Text(entry.state.album).font(.system(size: 11, weight: .medium)).lineLimit(2) }
                Spacer(minLength: 0)
                ControlsView(
                    entry: entry, size: 38, spacing: 2, foreground: ink, playFill: ink,
                    playForeground: entry.palette.accentColor)
            }
            .frame(width: 124, height: 152, alignment: .leading)
            .padding(.leading, 18)
            .padding(.bottom, 14)
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .foregroundStyle(ink)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .clipped()
    }
}

private struct MediumPosterView: View {
    let entry: Entry

    var body: some View {
        let ink = entry.palette.onAccent
        ZStack(alignment: .topLeading) {
            CoverImage(image: entry.artwork, placeholderSize: 40)
                .background(entry.palette.baseColor)
                .frame(width: 190, height: 190)
                .clipShape(Circle())
                .position(x: 284, y: 96)
            VStack(alignment: .leading, spacing: 0) {
                Headline(text: entry.isStopped ? "Nothing playing" : entry.state.title, box: CGSize(width: 180, height: 80))
                Spacer(minLength: 0)
                Text(entry.isStopped ? "Press play" : entry.state.artist)
                    .font(.system(size: 12, weight: .bold)).lineLimit(1).frame(width: 168, alignment: .leading)
                ControlsView(
                    entry: entry, size: 32, spacing: 2, foreground: ink, playFill: ink,
                    playForeground: entry.palette.accentColor
                )
                .padding(.leading, -6)
                .padding(.top, 5)
            }
            .padding(.leading, 16)
            .padding(.vertical, 12)
        }
        .foregroundStyle(ink)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .clipped()
    }
}

/// The cover doubles as the play button.
private struct SmallPosterView: View {
    let entry: Entry

    var body: some View {
        ZStack(alignment: .topLeading) {
            Headline(text: entry.isStopped ? "Nothing playing" : entry.state.title, box: CGSize(width: 138, height: 74))
                .padding(.leading, 13)
                .padding(.top, 11)
            Text(entry.isStopped ? "Press play" : entry.state.artist)
                .font(.system(size: 12, weight: .bold)).lineLimit(2)
                .frame(width: 70, alignment: .leading)
                .padding(13)
                .frame(maxHeight: .infinity, alignment: .bottom)
            Button(intent: PlaybackIntent(.playPause)) {
                CoverImage(image: entry.artwork)
                    .background(entry.palette.baseColor)
                    .overlay { Color.black.opacity(0.35) }
                    .overlay {
                        Image(systemName: entry.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 22, weight: .bold)).foregroundStyle(.white)
                    }
                    .frame(width: 70, height: 70)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(entry.isPlaying ? "Pause" : "Play")
            .position(x: 122, y: 122)
        }
        .foregroundStyle(entry.palette.onAccent)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
