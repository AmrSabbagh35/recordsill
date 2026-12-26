import AppIntents
import SwiftUI
import WidgetKit

/// The looks a widget can have. Every design supports every size; in extra
/// large, the design sits beside the album's full track list.
enum Design: String, AppEnum {
    case tracks, cover, turntable, cassette, poster, spines, shelf
    case ticket
    case clickWheel = "ipod"
    case boombox, cd, playlists, recent, queue, stats
    case mosaic, jukebox, radio, film, newspaper, minimal, clock, diary

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Design"
    static let caseDisplayRepresentations: [Design: DisplayRepresentation] = [
        .tracks: "Album Tracks", .cover: "Cover", .turntable: "Turntable", .cassette: "Cassette",
        .poster: "Poster", .spines: "Record Spines", .shelf: "Album Shelf",
        .ticket: "Concert Ticket", .clickWheel: "Click Wheel", .boombox: "Boombox", .cd: "CD Case",
        .playlists: "Playlists", .recent: "Recently Played", .queue: "Up Next", .stats: "Top Artists",
        .mosaic: "Cover Mosaic", .jukebox: "Jukebox", .radio: "Radio Dial", .film: "Film Strip",
        .newspaper: "Newspaper", .minimal: "Minimal", .clock: "Clock", .diary: "Listening Diary",
    ]

    var name: LocalizedStringResource { Self.caseDisplayRepresentations[self]?.title ?? "\(rawValue)" }

    /// Designs that draw how far the song has got need entries along the way.
    var followsProgress: Bool { self == .turntable || self == .cassette }

    var showsDate: Bool { [.newspaper, .clock, .diary].contains(self) }

    func background(_ palette: Palette) -> Color {
        switch self {
        case .poster: palette.accentColor
        default: palette.baseColor
        }
    }
}
