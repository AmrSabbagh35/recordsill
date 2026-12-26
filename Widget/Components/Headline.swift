import SwiftUI

/// Sets text as large as its box allows, breaking only between words.
struct Headline: View {
    let text: String
    let box: CGSize
    var isCentered = false

    var body: some View {
        let fit = Self.fit(Self.shortened(text), in: box)
        let isRTL = text.unicodeScalars.contains { (0x0590...0x08FF).contains($0.value) }
        VStack(alignment: isCentered ? .center : isRTL ? .trailing : .leading, spacing: 0) {
            ForEach(Array(fit.lines.enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(.system(size: fit.size, weight: .black).width(.compressed))
                    .lineLimit(1)
                    .frame(height: fit.size * Self.leading(line))
            }
        }
        .frame(width: box.width, height: box.height, alignment: isCentered ? .center : isRTL ? .topTrailing : .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }

    /// Drops suffixes like "(from the album …)" or "- Remastered 2011".
    private static func shortened(_ title: String) -> String {
        let cut = [" (", " [", " - "].compactMap { title.range(of: $0)?.lowerBound }.min()
        let head = cut.map { String(title[..<$0]) } ?? title
        return (head.isEmpty ? title : head).uppercased()
    }

    /// Capitals have no descenders, so Latin lines can sit close together.
    private static func leading(_ line: String) -> CGFloat {
        line.unicodeScalars.allSatisfy { $0.value < 0x0250 } ? 0.84 : 1.35
    }

    private static func fit(_ text: String, in box: CGSize) -> (lines: [String], size: CGFloat) {
        let words = text.split(separator: " ").map(String.init)
        var result: (lines: [String], size: CGFloat) = ([text], 20)
        for size in stride(from: CGFloat(110), through: 20, by: -2) {
            let font = NSFont.systemFont(ofSize: size, weight: .black, width: .compressed)
            func width(_ string: String) -> CGFloat { (string as NSString).size(withAttributes: [.font: font]).width }
            var lines: [String] = []
            for word in words {
                if let last = lines.last, width(last + " " + word) <= box.width {
                    lines[lines.count - 1] = last + " " + word
                } else {
                    lines.append(word)
                }
            }
            result = (lines, size)
            let height = lines.reduce(CGFloat(0)) { $0 + size * leading($1) }
            if height <= box.height, lines.allSatisfy({ width($0) <= box.width }) { return result }
        }
        // Too long even at the smallest size: keep the lines that fit.
        result.lines = Array(result.lines.prefix(Int(box.height / (20 * 1.2))))
        return result
    }
}
