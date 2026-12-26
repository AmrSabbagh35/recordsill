import AppIntents

/// An album or playlist the user can pick in a widget's settings, in the
/// Shortcuts app or by voice.
struct MusicEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Album or Playlist"
    static let defaultQuery = MusicQuery()

    let id: String
    let title: String
    let detail: String

    var displayRepresentation: DisplayRepresentation {
        detail.isEmpty
            ? DisplayRepresentation(title: "\(title)") : DisplayRepresentation(title: "\(title)", subtitle: "\(detail)")
    }

    init(_ item: Library.Item) {
        id = item.uri
        title = item.title
        detail = item.uri.contains(":playlist:") ? "Playlist" : item.artist
    }
}

struct MusicQuery: EntityStringQuery {
    private var all: [MusicEntity] { (SharedStore.standard.loadCatalog()?.pickable ?? []).map(MusicEntity.init) }

    func entities(for identifiers: [String]) async throws -> [MusicEntity] {
        let all = all
        return identifiers.compactMap { id in all.first { $0.id == id } }
    }

    func entities(matching string: String) async throws -> [MusicEntity] {
        all.filter { $0.title.localizedCaseInsensitiveContains(string) || $0.detail.localizedCaseInsensitiveContains(string) }
    }

    func suggestedEntities() async throws -> [MusicEntity] { all }
}
