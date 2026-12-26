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
        Button {
            withAnimation(reduceMotion ? nil : .spring(duration: 0.9, bounce: 0.22)) { showsRecord.toggle() }
        } label: {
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
            view.layerEffect(
                ShaderLibrary.ripple(.float2(Self.size), .float2(Self.size.width / 2, Self.size.height / 2), .float(time)),
                maxSampleOffset: CGSize(width: 14, height: 14), isEnabled: time < 2)
        } keyframes: { _ in
            KeyframeTrack {
                MoveKeyframe(0.0)
                LinearKeyframe(2.0, duration: 2)
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipped()
        // Fades into the moving background, before the title so that white text
        // stays readable on bright covers.
        .mask(
            LinearGradient(
                stops: [.init(color: .black, location: 0.35), .init(color: .clear, location: 0.84)], startPoint: .top,
                endPoint: .bottom))
    }

    private func change(to image: NSImage?) {
        previous = shown
        shown = image
        seed = .random(in: 0..<50)
        ink = 0
        withAnimation(.easeInOut(duration: reduceMotion ? 0.3 : 1.5)) {
            ink = 1
        } completion: {
            if ink == 1 { previous = nil }
        }
    }

    private static func image(_ file: String?) -> NSImage? {
        file.flatMap { NSImage(contentsOf: SharedStore.standard.artworkURL($0)) }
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

/// Turns over like a sleeve in the hand, showing only the side facing you.
private struct FlipCard<Front: View, Back: View>: View, Animatable {
    var turn: Double
    @ViewBuilder let front: Front
    @ViewBuilder let back: Back
    var animatableData: Double {
        get { turn }
        set { turn = newValue }
    }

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
