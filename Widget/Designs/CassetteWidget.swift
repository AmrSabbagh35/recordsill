import AppIntents
import SwiftUI
import WidgetKit

struct CassetteWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .cassette, CassetteIntent.self, kind: "CassetteWidget",
            description: "A mixtape with a handwritten label. Tape winds from reel to reel as the song plays.")
    }
}

struct CassetteIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .cassette) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// A mixtape with a handwritten label.
struct CassetteView: View {
    let entry: Entry
    let family: WidgetFamily

    var body: some View {
        switch family {
        case .systemSmall: CassetteTape(entry: entry, isCompact: true)
        case .systemLarge: LargeCassetteView(entry: entry)
        default: CassetteTape(entry: entry)
        }
    }
}

/// The whole widget is the cassette. The transport buttons sit in the raised
/// section where a real tape has its guide holes.
private struct CassetteTape: View {
    let entry: Entry
    /// Square version with only the play button.
    var isCompact = false

    var body: some View {
        ZStack(alignment: .top) {
            screws
            label.padding(.horizontal, isCompact ? 14 : 22).padding(.top, 12)
            Group {
                if isCompact {
                    PlayButton(entry: entry, size: 30, fill: entry.palette.accentColor, foreground: entry.palette.onAccent)
                } else {
                    ControlsView(entry: entry, size: 30, spacing: 16)
                }
            }
            .frame(width: isCompact ? 104 : 214, height: 42)
            .background {
                Trapezoid().fill(.black.opacity(0.25))
                Trapezoid().stroke(.white.opacity(0.14), lineWidth: 1)
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
    }

    private var label: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: -3) {
                Text(entry.isStopped ? "Nothing playing" : entry.state.title.withoutCredits)
                    .font(.custom("Noteworthy-Bold", size: 17)).lineLimit(1)
                Rectangle().fill(ink.opacity(0.25)).frame(height: 1)
                Text(entry.isStopped ? "Press play" : entry.state.artist)
                    .font(.custom("Noteworthy-Light", size: 13)).lineLimit(1).padding(.top, 3)
            }
            .foregroundStyle(ink)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            ZStack {
                VStack(spacing: 0) {
                    Rectangle().fill(entry.palette.accentColor)
                    Rectangle().fill(entry.palette.accentColor.mix(with: entry.palette.baseColor, by: 0.3))
                    Rectangle().fill(entry.palette.accentColor.mix(with: entry.palette.baseColor, by: 0.6))
                }
                window
            }
            .frame(height: 52)
        }
        .frame(height: 104)
        .background(paper)
        .clipShape(RoundedRectangle(cornerRadius: 7))
    }

    private var window: some View {
        HStack(spacing: isCompact ? 24 : 46) {
            Reel(progress: 1 - entry.progress, turn: entry.progress)
            Reel(progress: entry.progress, turn: entry.progress)
        }
        .frame(width: isCompact ? 112 : 168, height: 38)
        .background(Color(white: 0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(.white.opacity(0.25), lineWidth: 1) }
        .accessibilityHidden(true)
    }

    private var screws: some View {
        VStack {
            HStack {
                screw
                Spacer()
                screw
            }
            Spacer()
            HStack {
                screw
                Spacer()
                screw
            }
        }
        .padding(9)
        .accessibilityHidden(true)
    }

    private var screw: some View {
        Circle().fill(.black.opacity(0.35)).frame(width: 8, height: 8)
            .overlay { Rectangle().fill(.white.opacity(0.4)).frame(width: 5, height: 1).rotationEffect(.degrees(40)) }
    }
}

private let ink = Color(red: 0.12, green: 0.12, blue: 0.2)
private let paper = Color(red: 0.95, green: 0.93, blue: 0.87)

/// The tape with its paper insert, where liked songs are the track list.
private struct LargeCassetteView: View {
    let entry: Entry

    var body: some View {
        VStack(spacing: 0) {
            CassetteTape(entry: entry).frame(height: 164)
            Rectangle().fill(.black.opacity(0.35)).frame(height: 2)
            if let tracks = entry.library?.tracks, !tracks.isEmpty {
                insert(tracks)
            } else {
                LibraryGate(library: entry.library) { _ in
                    MessageView(title: "No liked songs yet", detail: "Like one in Spotify to see it here")
                }
            }
        }
    }

    private func insert(_ tracks: [Library.Item]) -> some View {
        HStack(spacing: 0) {
            entry.palette.accentColor.frame(width: 22)
            VStack(alignment: .leading, spacing: 0) {
                Text("Liked songs").font(.custom("Noteworthy-Bold", size: 15)).frame(height: 34)
                ForEach(tracks) { track in
                    let isCurrent = track.uri == entry.state.trackID
                    Rectangle().fill(ink.opacity(0.25)).frame(height: 1)
                    Button(intent: PlayItemIntent(uri: track.uri)) {
                        HStack(spacing: 8) {
                            Text(track.title.withoutCredits).font(.custom("Noteworthy-Bold", size: 15)).lineLimit(1)
                                .layoutPriority(1)
                            Spacer(minLength: 8)
                            Text(track.artist).font(.custom("Noteworthy-Light", size: 13)).lineLimit(1)
                            if isCurrent { Image(systemName: "speaker.wave.2.fill").font(.system(size: 11)) }
                        }
                        .frame(height: 34)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Play \(track.title) by \(track.artist)")
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(ink)
            .padding(.leading, 14)
            .padding(.trailing, 18)
            .padding(.top, 8)
        }
        .background(paper)
    }
}

/// A hub wrapped in tape. `progress` is the share of the tape on this reel.
private struct Reel: View {
    let progress: Double
    let turn: Double

    var body: some View {
        // Tape length is proportional to area, so the radius follows its root.
        let tape = 2 * (15.0 * 15 + (32.0 * 32 - 15 * 15) * progress).squareRoot()
        ZStack {
            Circle().fill(Color(red: 0.33, green: 0.2, blue: 0.14)).frame(width: tape, height: tape)
            Circle().strokeBorder(.white.opacity(0.1), lineWidth: 1).frame(width: tape, height: tape)
            Circle().fill(Color(white: 0.93)).frame(width: 26, height: 26)
            Circle().fill(Color(white: 0.1)).frame(width: 15, height: 15)
            ForEach(0..<6, id: \.self) { tooth in
                Rectangle().fill(Color(white: 0.93)).frame(width: 2.5, height: 5).offset(y: -6).rotationEffect(
                    .degrees(Double(tooth) * 60))
            }
        }
        .rotationEffect(.degrees(turn * 1000))
        .frame(width: 34, height: 34)
    }
}

private struct Trapezoid: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX + 12, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX - 12, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}
