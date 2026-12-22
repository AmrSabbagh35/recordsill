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
            MeshGradient(width: 3, height: 4, points: [
                [0, 0], [0.5, 0], [1, 0],
                [0, wave(0.33, t, 0.9, 0)], [wave(0.5, t, 0.7, 1), wave(0.35, t, 0.8, 2)], [1, wave(0.3, t, 1.1, 3)],
                [0, wave(0.66, t, 0.8, 4)], [wave(0.5, t, 0.9, 5), wave(0.68, t, 0.6, 6)], [1, wave(0.7, t, 0.7, 7)],
                [0, 1], [0.5, 1], [1, 1],
            ], colors: [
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
            var share = share, result = palette.base
            repeat {
                result = zip(palette.base, palette.accent).map { $0 + ($1 - $0) * share }
                share -= 0.03
            } while share > 0 && Palette.contrast(result, [1, 1, 1]) < 5.5
            return result
        }
        return [palette.base, blend(0.5), blend(0.28), palette.base.map { $0 * 0.55 }].map { Color(red: $0[0], green: $0[1], blue: $0[2]) }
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

/// Hearts and sparks thrown out when a song is liked.
struct LikeBurst: View {
    let colour: Color
    let trigger: Int
    @State private var start: Date?
    private static let length = 1.1

    var body: some View {
        TimelineView(.animation(paused: start == nil)) { context in
            Canvas { canvas, size in
                guard let start else { return }
                let time = context.date.timeIntervalSince(start)
                guard time < Self.length else { return }
                Self.draw(in: &canvas, size: size, time: time, colour: colour, seed: trigger)
            }
        }
        .frame(width: 150, height: 150)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: trigger) { _, new in
            start = .now
            Task { try? await Task.sleep(for: .seconds(Self.length)); if trigger == new { start = nil } }
        }
    }

    static func draw(in canvas: inout GraphicsContext, size: CGSize, time: Double, colour: Color, seed: Int) {
        let middle = CGPoint(x: size.width / 2, y: size.height / 2)
        // A ring first, then the pieces, which slow down and start to fall.
        let ring = min(time / 0.45, 1), reach = 34 * (1 - pow(1 - ring, 3))
        canvas.stroke(Path(ellipseIn: CGRect(x: middle.x - reach, y: middle.y - reach, width: reach * 2, height: reach * 2)),
                      with: .color(colour.opacity(1 - ring)), lineWidth: 5 * (1 - ring) + 0.1)
        let heart = canvas.resolve(Text(Image(systemName: "heart.fill")).font(.system(size: 11)).foregroundStyle(colour))
        for piece in 0..<16 {
            func random(_ salt: Double) -> Double { let x = sin(Double(piece) * 12.9898 + salt * 78.233 + Double(seed)) * 43758.5453; return x - floor(x) }
            let angle = (Double(piece) + random(1) * 0.7) / 16 * 2 * .pi
            let far = (38 + 30 * random(2)) * (1 - exp(-4.5 * time))
            let place = CGPoint(x: middle.x + cos(angle) * far, y: middle.y + sin(angle) * far + 34 * time * time)
            var part = canvas
            part.opacity = max(0, 1 - pow(time / length, 2.2))
            part.translateBy(x: place.x, y: place.y)
            let size = (0.6 + 0.7 * random(3)) * min(1, time * 9)
            if piece.isMultiple(of: 2) {
                part.rotate(by: .radians((random(4) - 0.5) * 3 * time))
                part.scaleBy(x: size, y: size)
                part.draw(heart, at: .zero)
            } else {
                part.fill(Path(ellipseIn: CGRect(x: -2 * size, y: -2 * size, width: 4 * size, height: 4 * size)), with: .color(.white))
            }
        }
    }
}

/// Tells whether the window is on screen. The menu bar player keeps its views
/// while closed, and would otherwise go on drawing them.
struct WindowVisibility: NSViewRepresentable {
    @Binding var isVisible: Bool

    func makeNSView(context: Context) -> Watcher { Watcher { isVisible = $0 } }
    func updateNSView(_ view: Watcher, context: Context) {}

    final class Watcher: NSView {
        private let report: (Bool) -> Void
        private var observer: NSObjectProtocol?

        init(report: @escaping (Bool) -> Void) { self.report = report; super.init(frame: .zero) }
        @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

        override func viewDidMoveToWindow() {
            observer.map(NotificationCenter.default.removeObserver)
            observer = nil
            guard let window else { return send(false) }
            observer = NotificationCenter.default.addObserver(forName: NSWindow.didChangeOcclusionStateNotification, object: window, queue: .main) { [weak self, weak window] _ in
                MainActor.assumeIsolated { self?.send(window?.occlusionState.contains(.visible) == true) }
            }
            send(window.occlusionState.contains(.visible))
        }

        // Later, because this can arrive while SwiftUI is updating.
        private func send(_ visible: Bool) { DispatchQueue.main.async { [report] in report(visible) } }
        deinit { observer.map(NotificationCenter.default.removeObserver) }
    }
}
