import SwiftUI

struct MessageView: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: "music.note").font(.title2).opacity(0.7)
            Text(title).font(.system(size: 14, weight: .semibold))
            Text(detail).font(.system(size: 12)).opacity(0.8)
        }
        .multilineTextAlignment(.center)
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Shows a library design, or what to do when there is no library to show.
struct LibraryGate<Content: View>: View {
    @Environment(\.progressDrawing) private var drawing
    let library: Library?
    @ViewBuilder let content: (Library) -> Content

    var body: some View {
        if let library {
            if library.albums.isEmpty {
                MessageView(title: "No saved albums yet", detail: "Save one in Spotify to see it here")
            } else {
                content(library)
            }
        } else if drawing == .snapshot {
            // Links cannot be drawn into a picture.
            connect
        } else {
            Link(destination: URL(string: "spotifywidget://settings")!) { connect }
        }
    }

    private var connect: some View { MessageView(title: "Add your albums", detail: "Click to connect Spotify") }
}

/// Shows a list from the account, or explains why there is none.
struct CollectionGate<Content: View>: View {
    @Environment(\.progressDrawing) private var drawing
    let entry: Entry
    let items: [Library.Item]?
    @ViewBuilder let content: ([Library.Item]) -> Content

    var body: some View {
        if entry.library == nil {
            LibraryGate(library: nil) { _ in EmptyView() }
        } else if let items {
            if items.isEmpty {
                MessageView(title: "Nothing here yet", detail: "Listen to more in Spotify")
            } else {
                content(items)
            }
        } else if drawing == .snapshot {
            reconnect
        } else {
            Link(destination: URL(string: "spotifywidget://settings")!) { reconnect }
        }
    }

    private var reconnect: some View { MessageView(title: "More access needed", detail: "Click to connect again") }
}
