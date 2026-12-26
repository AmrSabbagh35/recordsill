import Foundation

/// Everything that can be picked by name: for pinning, Siri and the designs
/// that show many covers at once.
struct Catalog: Codable, Equatable {
    var albums: [Library.Item] = []
    var playlists: [Library.Item] = []
    /// Newest liked songs.
    var tracks: [Library.Item] = []

    var pickable: [Library.Item] { playlists + albums }
    var artworkFiles: Set<String> { Set(pickable.compactMap(\.artworkFile)) }
}
