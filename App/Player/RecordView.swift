import SwiftUI

/// The album as a record: one band per song, as wide as the song is long, with
/// the needle where the music has got to. It spins up and runs down by itself.
struct RecordView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let state: NowPlaying
    let album: Album?
    let cover: NSImage?
    let accent: Color
    let isVisible: Bool
    @State private var motion = RecordMotion()
    @State private var isSettled = true

    private let radius: CGFloat = 94
    private let centre = CGPoint(x: 150, y: 102)
    private let pivot = CGPoint(x: 280, y: 28)
    private var isPlaying: Bool { state.status == .playing }

    /// Where each song starts, and the playing one, as shares of the side.
    private var bands: (gaps: [Double], song: ClosedRange<Double>) {
        guard let album, let index = album.index(of: state) else { return ([0], 0...1) }
        let total = max(album.tracks.reduce(0) { $0 + $1.duration }, 1)
        var start = 0.0
        let gaps = album.tracks.map { track in
            defer { start += track.duration / total }
            return start
        }
        return (gaps, gaps[index]...min(gaps[index] + album.tracks[index].duration / total, 1))
    }

    var body: some View {
        let bands = bands
        TimelineView(.animation(paused: !isVisible || isSettled || reduceMotion)) { context in
            let playedTo =
                bands.song.lowerBound + (bands.song.upperBound - bands.song.lowerBound) * state.progress(at: context.date)
            let motion = motion.moved(
                to: context.date, isPlaying: isPlaying, grooveTarget: isPlaying ? 0.95 - 0.53 * playedTo : 1.14,
                jumps: reduceMotion || !isVisible)
            ZStack(alignment: .topLeading) {
                Circle().fill(.black.opacity(0.35)).blur(radius: 14).frame(width: radius * 2, height: radius * 2).position(
                    x: centre.x, y: centre.y + 10)
                Circle().fill(.black)
                    .colorEffect(
                        ShaderLibrary.record(
                            .float2(radius * 2, radius * 2), .float(-0.9 + 0.025 * sin(motion.angle * .pi / 180)),
                            .float(playedTo),
                            .float2(bands.song.lowerBound, bands.song.upperBound), .color(accent),
                            .floatArray(bands.gaps.map(Float.init)))
                    )
                    .frame(width: radius * 2, height: radius * 2)
                    .position(centre)
                Group {
                    if let cover { Image(nsImage: cover).resizable().scaledToFill() } else { accent }
                }
                .frame(width: radius * 0.76, height: radius * 0.76)
                .clipShape(Circle())
                .overlay { Circle().fill(Color(white: 0.06)).frame(width: 7, height: 7) }
                .rotationEffect(.degrees(motion.angle))
                .position(centre)
                tonearm(groove: motion.groove * radius)
            }
        }
        .accessibilityHidden(true)
        .task(id: isPlaying) {
            isSettled = false
            guard !isPlaying else { return }
            // Long enough to run down; after that there is nothing to draw.
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled { isSettled = true }
        }
    }

    private func tonearm(groove: CGFloat) -> some View {
        let dx = centre.x - pivot.x
        let dy = centre.y - pivot.y
        let distance = hypot(dx, dy)
        let arm = distance * 0.93
        // Triangle pivot, centre, needle, with all three sides known.
        let cosine = (distance * distance + arm * arm - groove * groove) / (2 * distance * arm)
        let angle = atan2(dy, dx) - acos(min(max(cosine, -1), 1))
        let metal = LinearGradient(colors: [Color(white: 0.95), Color(white: 0.68)], startPoint: .top, endPoint: .bottom)
        return ZStack {
            Circle().fill(.black.opacity(0.4)).frame(width: 28, height: 28)
            // Drawn pointing right from the pivot, then turned as one piece.
            ZStack {
                Capsule().fill(metal).frame(width: arm + 14, height: 3).offset(x: (arm - 14) / 2)
                RoundedRectangle(cornerRadius: 2).fill(metal).frame(width: 16, height: 8).rotationEffect(.degrees(20)).offset(
                    x: arm)
                RoundedRectangle(cornerRadius: 3).fill(Color(white: 0.5)).frame(width: 12, height: 11).offset(x: -13)
            }
            .rotationEffect(.radians(angle))
            .shadow(color: .black.opacity(0.5), radius: 3, x: 2, y: 5)
            Circle().fill(metal).frame(width: 14, height: 14)
            Circle().fill(Color(white: 0.4)).frame(width: 5, height: 5)
        }
        .frame(width: 0, height: 0)
        .position(pivot)
    }
}

/// Speed and position of the record and its arm, carried from frame to frame.
@MainActor
final class RecordMotion {
    private(set) var angle = 0.0
    private(set) var speed = 0.0
    /// Distance of the needle from the centre, as a share of the radius.
    private(set) var groove = 1.14
    private var last: Date?
    /// 33⅓ turns a minute.
    static let fullSpeed = 200.0

    func moved(to date: Date, isPlaying: Bool, grooveTarget: Double, jumps: Bool) -> RecordMotion {
        defer { last = date }
        if jumps {
            groove = grooveTarget
            speed = 0
            return self
        }
        // A gap means the player was closed, not that a long frame passed.
        let step = min(max(last.map { date.timeIntervalSince($0) } ?? 0, 0), 0.1)
        speed += ((isPlaying ? Self.fullSpeed : 0) - speed) * (1 - exp(-step * 1.9))
        angle = (angle + speed * step).truncatingRemainder(dividingBy: 360)
        groove += (grooveTarget - groove) * (1 - exp(-step * 4.5))
        return self
    }
}
