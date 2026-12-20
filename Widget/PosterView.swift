import AppKit
import SwiftUI

struct PosterView: View {
    let entry: Entry

    var body: some View {
        let ink = entry.palette.onAccent
        ZStack(alignment: .topLeading) {
            CoverImage(image: entry.artwork, placeholderSize: 48)
                .background(entry.palette.baseColor)
                .frame(width: 222, height: 222)
                .clipShape(Circle())
                .position(x: 262, y: 262)
            Headline(text: entry.isStopped ? "Nothing playing" : entry.state.title, box: CGSize(width: 308, height: 138))
                .padding(.leading, 18)
                .padding(.top, 14)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.isStopped ? "Press play to start Spotify" : entry.state.artist)
                    .font(.system(size: 14, weight: .bold)).lineLimit(3)
                if !entry.isStopped { Text(entry.state.album).font(.system(size: 11, weight: .medium)).lineLimit(2) }
                Spacer(minLength: 0)
                ControlsView(entry: entry, size: 38, spacing: 2, foreground: ink, playFill: ink,
                             playForeground: entry.palette.accentColor)
            }
            .frame(width: 124, height: 152, alignment: .leading)
            .padding(.leading, 18)
            .padding(.bottom, 14)
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .foregroundStyle(ink)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .clipped()
    }
}

struct MediumPosterView: View {
    let entry: Entry

    var body: some View {
        let ink = entry.palette.onAccent
        ZStack(alignment: .topLeading) {
            CoverImage(image: entry.artwork, placeholderSize: 40)
                .background(entry.palette.baseColor)
                .frame(width: 190, height: 190)
                .clipShape(Circle())
                .position(x: 284, y: 96)
            VStack(alignment: .leading, spacing: 0) {
                Headline(text: entry.isStopped ? "Nothing playing" : entry.state.title, box: CGSize(width: 180, height: 80))
                Spacer(minLength: 0)
                Text(entry.isStopped ? "Press play" : entry.state.artist)
                    .font(.system(size: 12, weight: .bold)).lineLimit(1).frame(width: 168, alignment: .leading)
                ControlsView(entry: entry, size: 32, spacing: 2, foreground: ink, playFill: ink,
                             playForeground: entry.palette.accentColor)
                    .padding(.leading, -6)
                    .padding(.top, 5)
            }
            .padding(.leading, 16)
            .padding(.vertical, 12)
        }
        .foregroundStyle(ink)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .clipped()
    }
}

/// The cover doubles as the play button.
struct SmallPosterView: View {
    let entry: Entry

    var body: some View {
        ZStack(alignment: .topLeading) {
            Headline(text: entry.isStopped ? "Nothing playing" : entry.state.title, box: CGSize(width: 138, height: 74))
                .padding(.leading, 13)
                .padding(.top, 11)
            Text(entry.isStopped ? "Press play" : entry.state.artist)
                .font(.system(size: 12, weight: .bold)).lineLimit(2)
                .frame(width: 70, alignment: .leading)
                .padding(13)
                .frame(maxHeight: .infinity, alignment: .bottom)
            Button(intent: PlaybackIntent(.playPause)) {
                CoverImage(image: entry.artwork)
                    .background(entry.palette.baseColor)
                    .overlay { Color.black.opacity(0.35) }
                    .overlay {
                        Image(systemName: entry.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 22, weight: .bold)).foregroundStyle(.white)
                    }
                    .frame(width: 70, height: 70)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(entry.isPlaying ? "Pause" : "Play")
            .position(x: 122, y: 122)
        }
        .foregroundStyle(entry.palette.onAccent)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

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
