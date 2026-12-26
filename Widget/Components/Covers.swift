import AppIntents
import SwiftUI
import WidgetKit

/// Fills whatever frame it is given.
struct CoverImage: View {
    let image: NSImage?
    var placeholderSize: CGFloat = 22

    var body: some View {
        Color.clear
            .overlay {
                if let image {
                    Image(nsImage: image).resizable().widgetAccentedRenderingMode(.fullColor).scaledToFill()
                } else {
                    Rectangle().fill(.white.opacity(0.1))
                    Image(systemName: "music.note").font(.system(size: placeholderSize)).foregroundStyle(.white.opacity(0.6))
                }
            }
            .clipped()
            .accessibilityHidden(true)
    }
}

/// A cover that plays its album.
struct AlbumButton<Content: View>: View {
    let album: Library.Item
    @ViewBuilder let content: () -> Content

    var body: some View {
        Button(intent: PlayItemIntent(uri: album.uri), label: content)
            .buttonStyle(.plain)
            .accessibilityLabel(album.artist.isEmpty ? "Play \(album.title)" : "Play \(album.title) by \(album.artist)")
    }
}
