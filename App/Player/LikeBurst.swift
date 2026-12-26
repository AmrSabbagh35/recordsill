import SwiftUI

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
            Task {
                try? await Task.sleep(for: .seconds(Self.length))
                if trigger == new { start = nil }
            }
        }
    }

    static func draw(in canvas: inout GraphicsContext, size: CGSize, time: Double, colour: Color, seed: Int) {
        let middle = CGPoint(x: size.width / 2, y: size.height / 2)
        // A ring first, then the pieces, which slow down and start to fall.
        let ring = min(time / 0.45, 1)
        let reach = 34 * (1 - pow(1 - ring, 3))
        canvas.stroke(
            Path(ellipseIn: CGRect(x: middle.x - reach, y: middle.y - reach, width: reach * 2, height: reach * 2)),
            with: .color(colour.opacity(1 - ring)), lineWidth: 5 * (1 - ring) + 0.1)
        let heart = canvas.resolve(Text(Image(systemName: "heart.fill")).font(.system(size: 11)).foregroundStyle(colour))
        for piece in 0..<16 {
            func random(_ salt: Double) -> Double {
                let x = sin(Double(piece) * 12.9898 + salt * 78.233 + Double(seed)) * 43758.5453
                return x - floor(x)
            }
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
                part.fill(
                    Path(ellipseIn: CGRect(x: -2 * size, y: -2 * size, width: 4 * size, height: 4 * size)), with: .color(.white))
            }
        }
    }
}
