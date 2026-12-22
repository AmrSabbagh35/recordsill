import SwiftUI

/// The top of the menu bar player: the cover, or the record behind it.
struct PlayerHero: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let state: NowPlaying
    let album: Album?
    let accent: Color
    /// False while the player is closed, so that nothing is drawn for nobody.
    let isVisible: Bool
    @AppStorage("showsRecord") private var showsRecord = false
    @State private var shown: NSImage?
    @State private var previous: NSImage?
    @State private var ink = 1.0
    @State private var seed = 0.0
    @State private var drops = 0

    nonisolated static let size = CGSize(width: 320, height: 250)

    var body: some View {
        Button { withAnimation(reduceMotion ? nil : .spring(duration: 0.9, bounce: 0.22)) { showsRecord.toggle() } } label: {
            FlipCard(turn: showsRecord ? 180 : 0) {
                cover
            } back: {
                RecordView(state: state, album: album, cover: shown, accent: accent, isVisible: isVisible && showsRecord)
            }
            .frame(width: Self.size.width, height: Self.size.height)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(showsRecord ? "Show the cover" : "Show the record")
        .accessibilityLabel(showsRecord ? "Show the cover" : "Show the record")
        .onAppear { shown = Self.image(state.artworkFile) }
        .onChange(of: state.artworkFile) { _, file in change(to: Self.image(file)) }
        .onChange(of: state.status) { old, new in
            if old != .stopped, new != .stopped, !reduceMotion { drops += 1 }
        }
    }

    private var cover: some View {
        ZStack {
            if ink < 1, let previous {
                CoverPicture(image: previous).modifier(InkPull(progress: ink, seed: seed, size: Self.size))
            }
            CoverPicture(image: shown).modifier(InkReveal(progress: ink, seed: seed, size: Self.size, glow: accent))
        }
        .keyframeAnimator(initialValue: 10.0, trigger: drops) { view, time in
            view.layerEffect(ShaderLibrary.ripple(.float2(Self.size), .float2(Self.size.width / 2, Self.size.height / 2), .float(time)),
                             maxSampleOffset: CGSize(width: 14, height: 14), isEnabled: time < 2)
        } keyframes: { _ in
            KeyframeTrack { MoveKeyframe(0.0); LinearKeyframe(2.0, duration: 2) }
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipped()
        // Fades into the moving background, before the title so that white text
        // stays readable on bright covers.
        .mask(LinearGradient(stops: [.init(color: .black, location: 0.35), .init(color: .clear, location: 0.84)], startPoint: .top, endPoint: .bottom))
    }

    private func change(to image: NSImage?) {
        previous = shown
        shown = image
        seed = .random(in: 0..<50)
        ink = 0
        withAnimation(.easeInOut(duration: reduceMotion ? 0.3 : 1.5)) { ink = 1 } completion: { if ink == 1 { previous = nil } }
    }

    private static func image(_ file: String?) -> NSImage? {
        file.flatMap { NSImage(contentsOf: SharedStore.directory.appendingPathComponent($0)) }
    }
}

private struct CoverPicture: View {
    let image: NSImage?

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image).resizable().scaledToFill()
            } else {
                ZStack {
                    Color.white.opacity(0.08)
                    Image(systemName: "music.note").font(.system(size: 44)).opacity(0.5)
                }
            }
        }
        .frame(width: PlayerHero.size.width, height: PlayerHero.size.height)
        .clipped()
    }
}

struct InkReveal: ViewModifier, Animatable {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var progress: Double
    let seed: Double
    let size: CGSize
    let glow: Color
    var animatableData: Double { get { progress } set { progress = newValue } }

    func body(content: Content) -> some View {
        if reduceMotion {
            content.opacity(progress)
        } else {
            content.colorEffect(ShaderLibrary.inkReveal(.float2(size), .float(progress), .float(seed), .color(glow)), isEnabled: progress < 1)
        }
    }
}

struct InkPull: ViewModifier, Animatable {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var progress: Double
    let seed: Double
    let size: CGSize
    var animatableData: Double { get { progress } set { progress = newValue } }

    func body(content: Content) -> some View {
        content.distortionEffect(ShaderLibrary.inkPull(.float2(size), .float(progress), .float(seed)),
                                 maxSampleOffset: CGSize(width: 40, height: 40), isEnabled: !reduceMotion)
    }
}

/// Turns over like a sleeve in the hand, showing only the side facing you.
private struct FlipCard<Front: View, Back: View>: View, Animatable {
    var turn: Double
    @ViewBuilder let front: Front
    @ViewBuilder let back: Back
    var animatableData: Double { get { turn } set { turn = newValue } }

    var body: some View {
        let showsBack = turn > 90
        ZStack {
            front.opacity(showsBack ? 0 : 1)
            back.opacity(showsBack ? 1 : 0).rotation3DEffect(.degrees(180), axis: (0, 1, 0))
        }
        .scaleEffect(1 - 0.14 * sin(min(max(turn, 0), 180) * .pi / 180))
        .rotation3DEffect(.degrees(turn), axis: (0, 1, 0), perspective: 0.6)
    }
}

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
        let gaps = album.tracks.map { track in defer { start += track.duration / total }; return start }
        return (gaps, gaps[index]...min(gaps[index] + album.tracks[index].duration / total, 1))
    }

    var body: some View {
        let bands = bands
        TimelineView(.animation(paused: !isVisible || isSettled || reduceMotion)) { context in
            let playedTo = bands.song.lowerBound + (bands.song.upperBound - bands.song.lowerBound) * state.progress(at: context.date)
            let motion = motion.moved(to: context.date, isPlaying: isPlaying, grooveTarget: isPlaying ? 0.95 - 0.53 * playedTo : 1.14, jumps: reduceMotion || !isVisible)
            ZStack(alignment: .topLeading) {
                Circle().fill(.black.opacity(0.35)).blur(radius: 14).frame(width: radius * 2, height: radius * 2).position(x: centre.x, y: centre.y + 10)
                Circle().fill(.black)
                    .colorEffect(ShaderLibrary.record(.float2(radius * 2, radius * 2), .float(-0.9 + 0.025 * sin(motion.angle * .pi / 180)), .float(playedTo),
                                                      .float2(bands.song.lowerBound, bands.song.upperBound), .color(accent),
                                                      .floatArray(bands.gaps.map(Float.init))))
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
        let dx = centre.x - pivot.x, dy = centre.y - pivot.y
        let distance = hypot(dx, dy), arm = distance * 0.93
        // Triangle pivot, centre, needle, with all three sides known.
        let cosine = (distance * distance + arm * arm - groove * groove) / (2 * distance * arm)
        let angle = atan2(dy, dx) - acos(min(max(cosine, -1), 1))
        let metal = LinearGradient(colors: [Color(white: 0.95), Color(white: 0.68)], startPoint: .top, endPoint: .bottom)
        return ZStack {
            Circle().fill(.black.opacity(0.4)).frame(width: 28, height: 28)
            // Drawn pointing right from the pivot, then turned as one piece.
            ZStack {
                Capsule().fill(metal).frame(width: arm + 14, height: 3).offset(x: (arm - 14) / 2)
                RoundedRectangle(cornerRadius: 2).fill(metal).frame(width: 16, height: 8).rotationEffect(.degrees(20)).offset(x: arm)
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
        if jumps { groove = grooveTarget; speed = 0; return self }
        // A gap means the player was closed, not that a long frame passed.
        let step = min(max(last.map { date.timeIntervalSince($0) } ?? 0, 0), 0.1)
        speed += ((isPlaying ? Self.fullSpeed : 0) - speed) * (1 - exp(-step * 1.9))
        angle = (angle + speed * step).truncatingRemainder(dividingBy: 360)
        groove += (grooveTarget - groove) * (1 - exp(-step * 4.5))
        return self
    }
}
