import AppIntents
import SwiftUI
import WidgetKit

struct NewspaperWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .newspaper, NewspaperIntent.self, kind: "NewspaperWidget",
            description: "The song makes the front page.")
    }
}

struct NewspaperIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .newspaper) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// The song as front-page news.
struct NewspaperView: View {
    let entry: Entry
    let family: WidgetFamily
    private let ink = Color(white: 0.1)

    private var headline: String { entry.isStopped ? "All Quiet Tonight" : entry.state.title.withoutCredits }
    private var byline: String { entry.isStopped ? "Press play to start Spotify" : "By \(entry.state.artist)" }

    var body: some View {
        Group {
            switch family {
            case .systemSmall: small
            case .systemLarge: large
            default: medium
            }
        }
        .foregroundStyle(ink)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.95, green: 0.93, blue: 0.88))
    }

    private var small: some View {
        VStack(spacing: 4) {
            masthead(size: 15)
            rule
            Text(headline).font(.system(size: 17, weight: .black, design: .serif)).lineLimit(2).minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
            photo.frame(height: 58).overlay(alignment: .bottomTrailing) { play(28).padding(5) }
        }
        .padding(13)
    }

    private var medium: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                masthead(size: 19)
                rule
                Text(headline).font(.system(size: 21, weight: .black, design: .serif)).lineLimit(2).minimumScaleFactor(0.75)
                Text(byline).font(.system(size: 12, design: .serif).italic()).lineLimit(1)
                Spacer(minLength: 0)
                controls(30)
            }
            photo.frame(width: 128)
        }
        .padding(15)
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 6) {
            masthead(size: 30).frame(maxWidth: .infinity)
            rule
            HStack {
                Text(entry.date.formatted(date: .complete, time: .omitted))
                Spacer()
                if let album = entry.album, let index = album.index(of: entry.state) {
                    Text("No. \(index + 1) of \(album.tracks.count)")
                }
            }
            .font(.system(size: 11, design: .serif))
            rule
            Text(headline).font(.system(size: 30, weight: .black, design: .serif)).lineLimit(2).minimumScaleFactor(0.7)
            Text(byline).font(.system(size: 13, design: .serif).italic()).lineLimit(1)
            HStack(alignment: .top, spacing: 14) {
                VStack(spacing: 6) {
                    photo.frame(width: 150).frame(maxHeight: .infinity)
                    controls(30)
                }
                Rectangle().fill(ink.opacity(0.4)).frame(width: 0.5)
                column
            }
        }
        .padding(18)
    }

    /// The album's other songs, starting after this one.
    @ViewBuilder private var column: some View {
        if let album = entry.album, let current = album.index(of: entry.state) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Also on \(album.title)").font(.system(size: 12, weight: .bold, design: .serif)).lineLimit(2).padding(
                    .bottom, 3)
                let following = (1..<max(album.tracks.count, 1)).map { (current + $0) % album.tracks.count }.prefix(7)
                ForEach(following, id: \.self) { index in
                    Button(intent: PlayItemIntent(uri: album.tracks[index].uri)) {
                        Text(album.tracks[index].title.withoutCredits).font(.system(size: 12, design: .serif)).lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading).frame(height: 18).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Play \(album.tracks[index].title)")
                }
                Spacer(minLength: 0)
            }
        } else {
            Text("More news as soon as an album is playing.").font(.system(size: 12, design: .serif)).frame(
                maxWidth: .infinity, alignment: .leading)
        }
    }

    private func masthead(size: CGFloat) -> some View {
        Text("The Evening Groove").font(.system(size: size, weight: .heavy, design: .serif)).lineLimit(1).minimumScaleFactor(0.6)
    }

    private var rule: some View { Rectangle().fill(ink).frame(height: 1) }

    private var photo: some View {
        CoverImage(image: entry.artwork, placeholderSize: 30).background(Color(white: 0.45)).saturation(0).contrast(1.15).border(
            ink, width: 1)
    }

    private func play(_ size: CGFloat) -> some View {
        PlayButton(entry: entry, size: size, fill: ink, foreground: .white)
    }

    private func controls(_ size: CGFloat) -> some View {
        ControlsView(entry: entry, size: size, spacing: 0, foreground: ink, playFill: ink, playForeground: .white)
    }
}
