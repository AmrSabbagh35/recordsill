import SwiftUI

/// How a design arrives when the song changes. Widgets are still pictures
/// between updates, so this moment is the only one they can animate.
struct Entrance: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let design: Design
    let song: String

    func body(content: Content) -> some View {
        if let transition = design.entrance, !reduceMotion {
            content
                // A new identity per song is what makes the old one leave.
                .id(song)
                .transition(transition)
                .animation(design.entranceTiming, value: song)
        } else {
            content
        }
    }
}

extension Design {
    /// Nil for designs whose own parts move: the tonearm swings, the radio's
    /// needle slides and the marked song walks down the list.
    var entrance: AnyTransition? {
        switch self {
        // Spins out of the distance, like headlines in old films.
        case .newspaper:
            .asymmetric(insertion: .modifier(active: Pose(scale: 0.05, degrees: -720), identity: Pose()), removal: .opacity)
        // The next frame is pulled into the gate.
        case .film: .push(from: .trailing)
        // A new tape drops in from above.
        case .cassette, .boombox: .asymmetric(insertion: .move(edge: .top), removal: .move(edge: .bottom))
        // Feeds out of the printer.
        case .ticket: .asymmetric(insertion: .move(edge: .top), removal: .opacity)
        // Slapped on the wall, slightly crooked before it settles.
        case .poster:
            .asymmetric(
                insertion: .modifier(active: Pose(scale: 1.5, degrees: 7, opacity: 0), identity: Pose()), removal: .opacity)
        // The disc spins as it is put in.
        case .cd:
            .asymmetric(
                insertion: .modifier(active: Pose(scale: 0.7, degrees: 90, opacity: 0), identity: Pose()),
                removal: .modifier(active: Pose(scale: 1.2, opacity: 0), identity: Pose()))
        // The screen slides on, as the menus did.
        case .clickWheel: .push(from: .trailing)
        case .cover, .minimal, .clock: .modifier(active: Pose(scale: 1.12, opacity: 0, blur: 14), identity: Pose())
        case .tracks, .turntable, .spines, .shelf, .playlists, .recent, .queue, .stats, .mosaic, .jukebox, .radio, .diary: nil
        }
    }

    var entranceTiming: Animation {
        switch self {
        case .newspaper: .spring(duration: 1.3, bounce: 0.15)
        case .cassette, .boombox: .spring(duration: 0.9, bounce: 0.3)
        case .poster: .spring(duration: 0.6, bounce: 0.4)
        case .ticket: .easeOut(duration: 1.4)
        default: .smooth(duration: 0.8)
        }
    }
}

private struct Pose: ViewModifier {
    var scale = 1.0
    var degrees = 0.0
    var opacity = 1.0
    var blur = 0.0

    func body(content: Content) -> some View {
        content.blur(radius: blur).scaleEffect(scale).rotationEffect(.degrees(degrees)).opacity(opacity)
    }
}
