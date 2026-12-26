import SwiftUI

/// The cover's colours, slowly flowing while music plays.
struct LivingBackground: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let palette: Palette
    let isPlaying: Bool
    let isVisible: Bool
    @State private var motion = FlowMotion()

    var body: some View {
        let colours = Self.colours(of: palette)
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !isPlaying || !isVisible || reduceMotion)) { context in
            let t = motion.phase(at: context.date)
            MeshGradient(
                width: 3, height: 4,
                points: [
                    [0, 0], [0.5, 0], [1, 0],
                    [0, wave(0.33, t, 0.9, 0)], [wave(0.5, t, 0.7, 1), wave(0.35, t, 0.8, 2)], [1, wave(0.3, t, 1.1, 3)],
                    [0, wave(0.66, t, 0.8, 4)], [wave(0.5, t, 0.9, 5), wave(0.68, t, 0.6, 6)], [1, wave(0.7, t, 0.7, 7)],
                    [0, 1], [0.5, 1], [1, 1],
                ],
                colors: [
                    colours[1], colours[0], colours[2],
                    colours[0], colours[2], colours[1],
                    colours[2], colours[1], colours[0],
                    colours[0], colours[3], colours[1],
                ])
        }
        .animation(.easeInOut(duration: 1.2), value: palette)
        .accessibilityHidden(true)
    }

    private func wave(_ middle: Double, _ t: Double, _ rate: Double, _ offset: Double) -> Float {
        Float(middle + 0.13 * sin(t * rate + offset))
    }

    /// Never so bright that white text on top gets hard to read.
    static func colours(of palette: Palette) -> [Color] {
        func blend(_ share: Double) -> [Double] {
            var share = share
            var result = palette.base
            repeat {
                result = zip(palette.base, palette.accent).map { $0 + ($1 - $0) * share }
                share -= 0.03
            } while share > 0 && Palette.contrast(result, [1, 1, 1]) < 5.5
            return result
        }
        return [palette.base, blend(0.5), blend(0.28), palette.base.map { $0 * 0.55 }].map {
            Color(red: $0[0], green: $0[1], blue: $0[2])
        }
    }
}

/// Time that only passes while frames are drawn, so a pause does not jump.
@MainActor
private final class FlowMotion {
    private var phase = 0.0
    private var last: Date?

    func phase(at date: Date) -> Double {
        phase += min(max(last.map { date.timeIntervalSince($0) } ?? 0, 0), 0.1) * 0.55
        last = date
        return phase
    }
}
