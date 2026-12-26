// Draws the app icon in every size macOS needs:
//   swiftc -o /tmp/make-icon scripts/icon/main.swift && /tmp/make-icon App/Assets.xcassets/AppIcon.appiconset
import AppKit
import SwiftUI

struct Icon: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.98, green: 0.62, blue: 0.42), Color(red: 0.86, green: 0.3, blue: 0.36)],
                startPoint: .topLeading, endPoint: .bottomTrailing)
            record.frame(width: 690, height: 690).offset(x: -52, y: 56)
            tonearm
        }
        .frame(width: 824, height: 824)
        .clipShape(RoundedRectangle(cornerRadius: 186, style: .continuous))
        .shadow(color: .black.opacity(0.3), radius: 14, y: 10)
        .frame(width: 1024, height: 1024)
    }

    private var record: some View {
        ZStack {
            Circle().fill(Color(red: 0.11, green: 0.08, blue: 0.1)).shadow(color: .black.opacity(0.35), radius: 24, y: 16)
            ForEach(0..<7, id: \.self) { ring in
                Circle().strokeBorder(.white.opacity(0.09), lineWidth: 4).padding(26 + CGFloat(ring) * 27)
            }
            Circle().fill(
                AngularGradient(
                    stops: [
                        .init(color: .clear, location: 0.04), .init(color: .white.opacity(0.2), location: 0.12),
                        .init(color: .clear, location: 0.2),
                        .init(color: .clear, location: 0.54), .init(color: .white.opacity(0.2), location: 0.62),
                        .init(color: .clear, location: 0.7),
                    ], center: .center))
            Circle().fill(Color(red: 1, green: 0.86, blue: 0.6)).frame(width: 258, height: 258)
            Circle().fill(Color(red: 0.11, green: 0.08, blue: 0.1)).frame(width: 46, height: 46)
        }
    }

    private var tonearm: some View {
        let cream = Color(red: 1, green: 0.96, blue: 0.9)
        return ZStack {
            Path { path in
                path.move(to: CGPoint(x: 700, y: 118))
                path.addLine(to: CGPoint(x: 560, y: 560))
            }
            .stroke(cream, style: StrokeStyle(lineWidth: 30, lineCap: .round))
            RoundedRectangle(cornerRadius: 14).fill(cream).frame(width: 66, height: 112).rotationEffect(.degrees(24)).position(
                x: 548, y: 590)
            Circle().fill(cream).frame(width: 128, height: 128).position(x: 700, y: 118)
            Circle().fill(Color(red: 0.86, green: 0.3, blue: 0.36)).frame(width: 48, height: 48).position(x: 700, y: 118)
        }
        .shadow(color: .black.opacity(0.4), radius: 12, x: 4, y: 12)
        .frame(width: 824, height: 824)
    }
}

@MainActor func writeIcons(to folder: URL) throws {
    var images: [[String: String]] = []
    for points in [16, 32, 128, 256, 512] {
        for scale in [1, 2] {
            let renderer = ImageRenderer(content: Icon())
            renderer.scale = CGFloat(points * scale) / 1024
            let name = "icon-\(points)@\(scale)x.png"
            try NSBitmapImageRep(cgImage: renderer.cgImage!).representation(using: .png, properties: [:])!.write(
                to: folder.appendingPathComponent(name))
            images.append(["idiom": "mac", "size": "\(points)x\(points)", "scale": "\(scale)x", "filename": name])
        }
    }
    let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
    try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys]).write(
        to: folder.appendingPathComponent("Contents.json"))
}
try MainActor.assumeIsolated { try writeIcons(to: URL(fileURLWithPath: CommandLine.arguments[1])) }
