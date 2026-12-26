import Foundation

/// Saved albums and liked tracks, written by the host app after each sync.
/// The file only exists while a Spotify account is connected.
struct Library: Codable, Equatable {
    struct Item: Codable, Equatable, Identifiable {
        var uri: String
        var title: String
        var artist: String
        var artworkFile: String?
        var palette: Palette?
        var id: String { uri }
    }

    static let albumCount = 4
    static let trackCount = 3

    var albums: [Item]
    var tracks: [Item]

    var artworkFiles: Set<String> { Set((albums + tracks).compactMap(\.artworkFile)) }

    func contains(uri: String) -> Bool { (albums + tracks).contains { $0.uri == uri } }
}
