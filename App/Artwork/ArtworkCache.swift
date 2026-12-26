import CryptoKit
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Downloads cover art, stores a small copy for the widgets and picks colours.
enum ArtworkCache {
    struct Artwork {
        let file: String
        let palette: Palette?
    }

    private static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 4
        return URLSession(configuration: config)
    }()

    static func artwork(for url: URL, maxPixels: Int, in store: SharedStore = .standard) async -> Artwork? {
        guard url.scheme == "https" else { return nil }
        let hash = SHA256.hash(data: Data("\(url.absoluteString)@\(maxPixels)".utf8)).prefix(12).map {
            String(format: "%02x", $0)
        }.joined()
        let file = "art-\(hash).jpg"
        let destination = store.artworkURL(file)

        if let image = thumbnail(at: destination, maxPixels: maxPixels) {
            return Artwork(file: file, palette: Palette(image: image))
        }
        guard let (data, _) = try? await session.data(from: url),
            let image = CGImage.thumbnail(of: CGImageSourceCreateWithData(data as CFData, nil), maxPixels: maxPixels)
        else { return nil }
        try? FileManager.default.createDirectory(at: store.directory, withIntermediateDirectories: true)
        guard write(image, to: destination) else { return nil }
        // Take colours from the stored JPEG, not the download: compression
        // shifts them slightly, and new colours would count as a new state.
        let stored = thumbnail(at: destination, maxPixels: maxPixels) ?? image
        return Artwork(file: file, palette: Palette(image: stored))
    }

    private static func thumbnail(at url: URL, maxPixels: Int) -> CGImage? {
        .thumbnail(of: CGImageSourceCreateWithURL(url as CFURL, nil), maxPixels: maxPixels)
    }

    private static func write(_ image: CGImage, to url: URL) -> Bool {
        let data = NSMutableData()
        guard let target = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil) else {
            return false
        }
        CGImageDestinationAddImage(target, image, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        guard CGImageDestinationFinalize(target) else { return false }
        return (try? (data as Data).write(to: url, options: .atomic)) != nil
    }

    /// Deletes old covers, except the newest few and any the widget still shows.
    static func prune(inUse: Set<String>, keepingNewest limit: Int = 20, in store: SharedStore = .standard) {
        let manager = FileManager.default
        let files =
            (try? manager.contentsOfDirectory(
                at: store.directory,
                includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        func modified(_ url: URL) -> Date {
            (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
        }
        let unused = files.filter { $0.lastPathComponent.hasPrefix("art-") && !inUse.contains($0.lastPathComponent) }
        for file in unused.sorted(by: { modified($0) > modified($1) }).dropFirst(limit) {
            try? manager.removeItem(at: file)
        }
    }
}
