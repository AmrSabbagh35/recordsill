import CryptoKit
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Downloads cover art, stores a small copy for the widgets and picks colours.
enum ArtworkCache {
    struct Artwork { let file: String; let palette: Palette? }

    private static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 4
        return URLSession(configuration: config)
    }()

    static func artwork(for url: URL, maxPixels: Int) async -> Artwork? {
        guard url.scheme == "https" else { return nil }
        let hash = SHA256.hash(data: Data("\(url.absoluteString)@\(maxPixels)".utf8)).prefix(12).map { String(format: "%02x", $0) }.joined()
        let file = "art-\(hash).jpg"
        let destination = SharedStore.directory.appendingPathComponent(file)

        if let image = thumbnail(from: try? Data(contentsOf: destination), maxPixels: maxPixels) {
            return Artwork(file: file, palette: Palette(image: image))
        }
        guard let (data, _) = try? await session.data(from: url), let image = thumbnail(from: data, maxPixels: maxPixels) else { return nil }
        try? FileManager.default.createDirectory(at: SharedStore.directory, withIntermediateDirectories: true)
        guard write(image, to: destination) else { return nil }
        // Take colours from the stored JPEG, not the download: compression
        // shifts them slightly, and new colours would count as a new state.
        let stored = thumbnail(from: try? Data(contentsOf: destination), maxPixels: maxPixels) ?? image
        return Artwork(file: file, palette: Palette(image: stored))
    }

    /// Widgets have a tight memory limit, so never hand them the full image.
    private static func thumbnail(from data: Data?, maxPixels: Int) -> CGImage? {
        guard let data, let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ] as CFDictionary)
    }

    private static func write(_ image: CGImage, to url: URL) -> Bool {
        let data = NSMutableData()
        guard let target = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil) else { return false }
        CGImageDestinationAddImage(target, image, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        guard CGImageDestinationFinalize(target) else { return false }
        return (try? (data as Data).write(to: url, options: .atomic)) != nil
    }

    /// Deletes old covers, except the newest few and any the widget still shows.
    static func prune(inUse: Set<String>, keepingNewest limit: Int = 20) {
        let manager = FileManager.default
        let files = (try? manager.contentsOfDirectory(at: SharedStore.directory,
                                                      includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        func modified(_ url: URL) -> Date {
            (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
        }
        files.filter { $0.lastPathComponent.hasPrefix("art-") && !inUse.contains($0.lastPathComponent) }
            .sorted { modified($0) > modified($1) }
            .dropFirst(limit)
            .forEach { try? manager.removeItem(at: $0) }
    }
}
