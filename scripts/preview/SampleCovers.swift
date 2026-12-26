import AppKit
import SwiftUI

/// Album covers drawn in code, for bands that do not exist.
struct SampleCover: View {
    let index: Int

    private func rgb(_ hex: Int) -> Color {
        Color(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }

    private var colours: [Color] {
        let sets = [
            [0x14213D, 0xF2A541, 0xE4572E], [0xF1E9DA, 0x2E294E, 0xD7263D], [0x0B3C49, 0x4FB3BF, 0xF4E9CD],
            [0x3A1772, 0xF26CA7, 0xF9C80E], [0xD9E4DD, 0x1F6F5C, 0xF26419], [0x111111, 0xE8E3D9, 0xC1121F],
            [0xF7B267, 0x7A2048, 0xF4845F], [0x1B4332, 0x95D5B2, 0xFFD166], [0x22223B, 0x9A8C98, 0xF2E9E4],
            [0xBFD7EA, 0x0B3954, 0xFF6663], [0x5F0F40, 0xFB8B24, 0xE36414], [0xEDEDE9, 0x3D405B, 0x81B29A],
        ]
        return sets[index % sets.count].map(rgb)
    }

    var body: some View {
        let c = colours
        Canvas { context, size in
            let s = size.width
            func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: (x - r) * s, y: (y - r) * s, width: 2 * r * s, height: 2 * r * s))
            }
            func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
                Path(CGRect(x: x * s, y: y * s, width: w * s, height: h * s))
            }
            context.fill(rect(0, 0, 1, 1), with: .color(c[0]))
            switch index % 12 {
            case 0:  // Sun over water
                context.fill(
                    circle(0.5, 0.45, 0.27),
                    with: .linearGradient(
                        Gradient(colors: [c[1], c[2]]), startPoint: CGPoint(x: 0, y: s * 0.18),
                        endPoint: CGPoint(x: 0, y: s * 0.72)))
                for i in 0..<9 {
                    context.fill(rect(0, 0.5 + Double(i) * 0.055, 1, 0.012 + Double(i) * 0.004), with: .color(c[0]))
                }
            case 1:  // Split circles
                context.fill(rect(0, 0, 0.5, 1), with: .color(c[1]))
                context.fill(circle(0.5, 0.5, 0.3), with: .color(c[2]))
                context.fill(circle(0.5, 0.5, 0.13), with: .color(c[0]))
            case 2:  // Waves
                for i in 0..<9 {
                    var wave = Path()
                    let y = 0.24 + Double(i) * 0.09
                    wave.move(to: CGPoint(x: 0, y: y * s))
                    for x in stride(from: 0.0, through: 1, by: 0.01) {
                        wave.addLine(to: CGPoint(x: x * s, y: (y + sin(x * 9 + Double(i) * 0.7) * 0.035) * s))
                    }
                    wave.addLine(to: CGPoint(x: s, y: s))
                    wave.addLine(to: CGPoint(x: 0, y: s))
                    context.fill(wave, with: .color(i % 2 == 0 ? c[1].opacity(0.35 + Double(i) * 0.06) : c[0]))
                }
                context.fill(circle(0.74, 0.17, 0.08), with: .color(c[2]))
            case 3:  // Neon arcs
                for i in 0..<6 {
                    context.stroke(
                        circle(0.5, 1, 0.2 + Double(i) * 0.13), with: .color(i % 2 == 0 ? c[1] : c[2]), lineWidth: s * 0.05)
                }
            case 4:  // Leaves
                for i in 0..<5 {
                    var leaf = Path()
                    let x = 0.14 + Double(i) * 0.18
                    leaf.move(to: CGPoint(x: x * s, y: 0.86 * s))
                    leaf.addQuadCurve(
                        to: CGPoint(x: x * s, y: (0.2 + Double(i % 2) * 0.14) * s),
                        control: CGPoint(x: (x - 0.17) * s, y: 0.5 * s))
                    leaf.addQuadCurve(to: CGPoint(x: x * s, y: 0.86 * s), control: CGPoint(x: (x + 0.17) * s, y: 0.5 * s))
                    context.fill(leaf, with: .color(i == 2 ? c[2] : c[1]))
                }
            case 5:  // Falling blocks
                for i in 0..<6 {
                    var turned = context
                    turned.translateBy(x: s * (0.2 + 0.12 * Double(i)), y: s * (0.16 + 0.135 * Double(i)))
                    turned.rotate(by: .degrees(Double(i) * 13))
                    turned.fill(
                        Path(CGRect(x: -s * 0.13, y: -s * 0.05, width: s * 0.26, height: s * 0.1)),
                        with: .color(i == 3 ? c[2] : c[1]))
                }
            case 6:  // Dunes
                for i in 0..<4 {
                    var dune = Path()
                    let y = 0.42 + Double(i) * 0.15
                    dune.move(to: CGPoint(x: 0, y: y * s))
                    dune.addCurve(
                        to: CGPoint(x: s, y: (y + (i % 2 == 0 ? 0.1 : -0.07)) * s),
                        control1: CGPoint(x: 0.3 * s, y: (y - 0.18) * s), control2: CGPoint(x: 0.65 * s, y: (y + 0.2) * s))
                    dune.addLine(to: CGPoint(x: s, y: s))
                    dune.addLine(to: CGPoint(x: 0, y: s))
                    context.fill(dune, with: .color((i % 2 == 0 ? c[2] : c[1]).opacity(0.75)))
                }
                context.fill(circle(0.28, 0.2, 0.09), with: .color(c[1]))
            case 7:  // Night windows
                for x in 0..<5 {
                    for y in 0..<6 {
                        context.fill(
                            rect(0.12 + Double(x) * 0.16, 0.1 + Double(y) * 0.14, 0.1, 0.09),
                            with: .color((x * 3 + y * 5) % 7 < 2 ? c[2] : c[1].opacity(0.25)))
                    }
                }
            case 8:  // Moon phases
                for i in 0..<3 {
                    let x = 0.22 + Double(i) * 0.28
                    context.fill(circle(x, 0.5, 0.115), with: .color(c[2]))
                    if i != 1 { context.fill(circle(x + (i == 0 ? 0.06 : -0.06), 0.5, 0.11), with: .color(c[0])) }
                }
            case 9:  // Paper boat
                var boat = Path()
                boat.addLines([
                    CGPoint(x: 0.2 * s, y: 0.58 * s), CGPoint(x: 0.8 * s, y: 0.58 * s), CGPoint(x: 0.66 * s, y: 0.74 * s),
                    CGPoint(x: 0.34 * s, y: 0.74 * s),
                ])
                boat.closeSubpath()
                var sail = Path()
                sail.addLines([
                    CGPoint(x: 0.5 * s, y: 0.24 * s), CGPoint(x: 0.68 * s, y: 0.55 * s), CGPoint(x: 0.5 * s, y: 0.55 * s),
                ])
                sail.closeSubpath()
                context.fill(rect(0, 0.7, 1, 0.3), with: .color(c[1]))
                context.fill(boat, with: .color(c[2]))
                context.fill(sail, with: .color(.white))
            case 10:  // Sunburst
                for i in 0..<18 where i % 2 == 0 {
                    var ray = Path()
                    let a = Double(i) / 18 * 2 * .pi
                    let b = Double(i + 1) / 18 * 2 * .pi
                    ray.addLines([
                        CGPoint(x: s / 2, y: s / 2), CGPoint(x: s / 2 + cos(a) * s, y: s / 2 + sin(a) * s),
                        CGPoint(x: s / 2 + cos(b) * s, y: s / 2 + sin(b) * s),
                    ])
                    context.fill(ray, with: .color(c[2]))
                }
                context.fill(circle(0.5, 0.5, 0.19), with: .color(c[1]))
            default:  // Terraces
                for i in 0..<5 {
                    context.fill(
                        rect(0.1 + Double(i) * 0.16, 0.76 - Double(i) * 0.14, 0.16, 0.14 + Double(i) * 0.14),
                        with: .color(i % 2 == 0 ? c[1] : c[2]))
                }
            }
        }
        .frame(width: 600, height: 600)
    }
}
