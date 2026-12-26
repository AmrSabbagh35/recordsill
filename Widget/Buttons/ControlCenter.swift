import AppIntents
import SwiftUI
import WidgetKit

// Buttons for Control Center and the menu bar.

private struct ControlState {
    var isPlaying = false
    var isLiked = false
    var isShuffling = false
}

private struct ControlProvider: ControlValueProvider {
    let previewValue = ControlState(isPlaying: true)

    func currentValue() async throws -> ControlState {
        let state = SharedStore.standard.loadState() ?? .stopped
        let details = SharedStore.standard.loadDetails()
        return ControlState(
            isPlaying: state.status == .playing, isLiked: details?.trackID == state.trackID && details?.isLiked == true,
            isShuffling: state.isShuffling == true)
    }
}

struct PlayPauseControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "PlayPauseControl", provider: ControlProvider()) { state in
            ControlWidgetButton(action: PlaybackIntent(.playPause)) {
                Label(state.isPlaying ? "Pause" : "Play", systemImage: state.isPlaying ? "pause.fill" : "play.fill")
            }
        }
        .displayName("Play or Pause")
    }
}

struct NextControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "NextControl") {
            ControlWidgetButton(action: PlaybackIntent(.next)) { Label("Next Song", systemImage: "forward.fill") }
        }
        .displayName("Next Song")
    }
}

struct PreviousControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "PreviousControl") {
            ControlWidgetButton(action: PlaybackIntent(.previous)) { Label("Previous Song", systemImage: "backward.fill") }
        }
        .displayName("Previous Song")
    }
}

struct LikeControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "LikeControl", provider: ControlProvider()) { state in
            ControlWidgetButton(action: PlaybackIntent(.like)) {
                Label(state.isLiked ? "Liked" : "Like", systemImage: state.isLiked ? "heart.fill" : "heart")
            }
        }
        .displayName("Like Song")
    }
}

struct ShuffleControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "ShuffleControl", provider: ControlProvider()) { state in
            ControlWidgetButton(action: PlaybackIntent(.shuffle)) {
                Label(state.isShuffling ? "Shuffle On" : "Shuffle Off", systemImage: "shuffle")
            }
        }
        .displayName("Shuffle")
    }
}
