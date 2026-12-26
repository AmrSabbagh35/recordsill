import Foundation

/// Commands from the widget's buttons. They travel as distributed
/// notifications, which a sandboxed process may post if they carry no payload,
/// so each command has its own name.
enum PlaybackCommand: String, CaseIterable {
    case playPause, next, previous, shuffle, `repeat`, volumeUp, volumeDown, like, addToPlaylist

    var notification: Notification.Name { .init("dev.amr.spotifywidget.command.\(rawValue)") }
}

/// Asks the host app to play one library item. The item's URI travels as the
/// notification's object string, the only payload the sandbox allows.
enum PlayItemRequest {
    static let notification = Notification.Name("dev.amr.spotifywidget.play-item")
}

/// Turns the pages of a long track list.
enum PageRequest: String, CaseIterable {
    case next, previous

    var notification: Notification.Name { .init("dev.amr.spotifywidget.page.\(rawValue)") }
}
