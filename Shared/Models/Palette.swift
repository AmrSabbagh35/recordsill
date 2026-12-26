import Foundation

/// Two colours from a cover, as RGB in 0...1.
struct Palette: Codable, Equatable {
    /// Dark enough for white text.
    var base: [Double]
    /// The cover's most vivid colour, light enough to read on `base`.
    var accent: [Double]

    static let neutral = Palette(base: [0.12, 0.13, 0.14], accent: [0.91, 0.88, 0.82])

    /// WCAG contrast ratio between two colours.
    static func contrast(_ a: [Double], _ b: [Double]) -> Double {
        func luminance(_ rgb: [Double]) -> Double {
            let linear = rgb.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
            return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
        }
        let (x, y) = (luminance(a), luminance(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }
}
