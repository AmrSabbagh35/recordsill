import AppKit
import ImageIO

extension Entry {
    /// What a design needs right now, from the files the menu bar app writes.
    static func current(for design: Design, pinned ids: [String] = []) -> Entry {
        let store = SharedStore.standard
        let state = store.loadState() ?? .stopped
        var entry = Entry(
            date: .now,
            state: state,
            artwork: state.artworkFile.flatMap { NSImage(contentsOf: store.artworkURL($0)) },
            hostIsRunning: !NSRunningApplication.runningApplications(withBundleIdentifier: Identifiers.hostApp).isEmpty,
            library: store.loadLibrary(),
            album: store.loadAlbum().flatMap { $0.matches(state) ? $0 : nil },
            collections: store.loadCollections(),
            details: store.loadDetails(),
            catalog: store.loadCatalog(),
            diary: design == .diary ? store.loadDiary() : nil)
        entry.pin(ids, in: design)
        entry.loadCovers(for: design, from: store)
        return entry
    }

    /// Favourites chosen for this widget take the place of the newest items.
    private mutating func pin(_ ids: [String], in design: Design) {
        let pinned = ids.compactMap { id in catalog?.pickable.first { $0.uri == id } }
        guard !pinned.isEmpty else { return }
        switch design {
        case .shelf, .spines: library?.albums = Array(pinned.prefix(Library.albumCount))
        case .playlists, .radio: collections?.playlists = Array(pinned.prefix(Collections.count))
        case .mosaic: catalog?.albums = pinned
        default: break
        }
    }

    /// Loads only the covers the design draws, because widgets have little memory.
    private mutating func loadCovers(for design: Design, from store: SharedStore) {
        let files = Set(items(shownBy: design).compactMap(\.artworkFile)).union(diary?.artworkFiles(near: .now) ?? [])
        // These show dozens of covers at once.
        let isDense = design == .mosaic || design == .diary
        for file in files {
            let url = store.artworkURL(file)
            if isDense {
                let source = CGImageSourceCreateWithURL(url as CFURL, nil)
                covers[file] = CGImage.thumbnail(of: source, maxPixels: 120).map { NSImage(cgImage: $0, size: .zero) }
            } else {
                covers[file] = NSImage(contentsOf: url)
            }
        }
    }

    private func items(shownBy design: Design) -> [Library.Item] {
        switch design {
        case .shelf, .spines: (library?.albums ?? []) + (library?.tracks ?? [])
        case .playlists: collections?.playlists ?? []
        case .recent, .film: collections?.recent ?? []
        case .mosaic: Array((catalog?.albums ?? library?.albums ?? []).prefix(36))
        case .stats: collections?.topArtists ?? []
        default: []
        }
    }
}
