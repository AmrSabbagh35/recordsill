import AppIntents
import Foundation

/// Runs inside the widget extension when a button is clicked.
struct PlaybackIntent: AppIntent {
    static let title: LocalizedStringResource = "Control Spotify Playback"
    static let isDiscoverable = false

    @Parameter(title: "Command") var command: String

    init() {}
    init(_ command: PlaybackCommand) { self.command = command.rawValue }

    func perform() async throws -> some IntentResult {
        guard let command = PlaybackCommand(rawValue: command) else { return .result() }
        try await askHostApp(command.notification)
        return .result()
    }
}

/// Plays an album or track from the library section.
struct PlayItemIntent: AppIntent {
    static let title: LocalizedStringResource = "Play from Spotify Library"
    static let isDiscoverable = false

    @Parameter(title: "Spotify URI") var uri: String

    init() {}
    init(uri: String) { self.uri = uri }

    func perform() async throws -> some IntentResult {
        try await askHostApp(PlayItemRequest.notification, object: uri)
        return .result()
    }
}

/// Turns a page in a long track list.
struct TurnPageIntent: AppIntent {
    static let title: LocalizedStringResource = "Turn Track List Page"
    static let isDiscoverable = false

    @Parameter(title: "Direction") var direction: String

    init() {}
    init(_ request: PageRequest) { direction = request.rawValue }

    func perform() async throws -> some IntentResult {
        if let request = PageRequest(rawValue: direction) { try await askHostApp(request.notification) }
        return .result()
    }
}

/// Posts a request and waits briefly for the host app to publish a new state,
/// because WidgetKit redraws the widget as soon as the intent returns.
private func askHostApp(_ name: Notification.Name, object: String? = nil) async throws {
    let before = (SharedStore.standard.loadState(), SharedStore.standard.loadAlbum(), SharedStore.standard.loadDetails())
    DistributedNotificationCenter.default().postNotificationName(
        name, object: object, userInfo: nil, deliverImmediately: true)
    for _ in 0..<20 {
        try await Task.sleep(for: .milliseconds(100))
        if (SharedStore.standard.loadState(), SharedStore.standard.loadAlbum(), SharedStore.standard.loadDetails()) != before {
            break
        }
    }
}
