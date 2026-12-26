import CoreGraphics
import Foundation

extension Palette {
    /// Averages the cover for `base`, and takes its strongest hue for `accent`.
    init?(image: CGImage) {
        let side = 32
        var bytes = [UInt8](repeating: 0, count: side * side * 4)
        guard
            let context = CGContext(
                data: &bytes, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        context.interpolationQuality = .medium
        context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))

        var average = [0.0, 0, 0]
        var hues = [(weight: Double, rgb: [Double])](repeating: (0, [0, 0, 0]), count: 12)
        for i in stride(from: 0, to: bytes.count, by: 4) {
            let rgb = (0..<3).map { Double(bytes[i + $0]) / 255 }
            for c in 0..<3 { average[c] += rgb[c] / Double(side * side) }
            let high = rgb.max()!
            let low = rgb.min()!
            let chroma = high - low
            guard high > 0.25, chroma / high > 0.3 else { continue }
            let sector: Double
            if high == rgb[0] {
                sector = (rgb[1] - rgb[2]) / chroma
            } else if high == rgb[1] {
                sector = 2 + (rgb[2] - rgb[0]) / chroma
            } else {
                sector = 4 + (rgb[0] - rgb[1]) / chroma
            }
            let bucket = Int((sector + 6).truncatingRemainder(dividingBy: 6) * 2) % 12
            let weight = chroma * chroma
            hues[bucket].weight += weight
            for c in 0..<3 { hues[bucket].rgb[c] += rgb[c] * weight }
        }

        let scale = min(1, 0.26 / max(average.max()!, 0.01))
        let base = average.map { $0 * scale }
        let strongest = hues.max { $0.weight < $1.weight }!
        // Nearly grey covers get a warm off-white instead of a random hue.
        var accent = [0.91, 0.88, 0.82]
        if strongest.weight > 4 {
            // Averaging dulls the hue, so restore its brightness and saturation.
            let mean = strongest.rgb.map { $0 / strongest.weight }
            let bright = mean.map { $0 * 0.97 / mean.max()! }
            accent = bright.map { max(0.97 - (0.97 - $0) * 1.3, 0.12) }
        }
        while Palette.contrast(accent, base) < 4.8, accent.min()! < 0.98 {
            accent = accent.map { $0 + (1 - $0) * 0.05 }
        }
        self.init(base: base, accent: accent)
    }
}
