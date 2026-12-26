import ImageIO

extension CGImage {
    /// A small copy. Widgets have a tight memory limit, so they never get to
    /// see a full image.
    static func thumbnail(of source: CGImageSource?, maxPixels: Int) -> CGImage? {
        guard let source else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
