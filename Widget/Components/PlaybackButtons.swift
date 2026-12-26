import AppIntents
import SwiftUI

/// Previous, play or pause, next. Skipping is disabled when nothing is loaded.
struct ControlsView: View {
    let entry: Entry
    var size: CGFloat = 36
    var spacing: CGFloat = 8
    var foreground: Color?
    var playFill: Color?
    var playForeground: Color?

    var body: some View {
        HStack(spacing: spacing) {
            skip(.previous, "backward.fill", "Previous track")
            PlayButton(
                entry: entry, size: size, fill: playFill ?? entry.palette.accentColor,
                foreground: playForeground ?? entry.palette.onAccent)
            skip(.next, "forward.fill", "Next track")
        }
    }

    private func skip(_ command: PlaybackCommand, _ symbol: String, _ label: String) -> some View {
        Button(intent: PlaybackIntent(command)) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle((foreground ?? entry.palette.inkColor).opacity(entry.isStopped ? 0.35 : 1))
                .frame(width: size * 0.9, height: size)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(entry.isStopped)
        .accessibilityLabel(label)
    }
}

struct PlayButton: View {
    let entry: Entry
    let size: CGFloat
    let fill: Color
    let foreground: Color

    var body: some View {
        Button(intent: PlaybackIntent(.playPause)) {
            Image(systemName: entry.isPlaying ? "pause.fill" : "play.fill")
                .contentTransition(.symbolEffect(.replace))
                .font(.system(size: size * 0.42, weight: .bold))
                .foregroundStyle(foreground)
                .frame(width: size, height: size)
                .background(fill, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(entry.isPlaying ? "Pause" : "Play")
    }
}

/// Shuffle, repeat, volume and like. Active ones take the accent colour;
/// ones that cannot work right now are dimmed.
struct ExtrasView: View {
    enum Part: String, Codable { case shuffle, `repeat`, volume, add, like }

    let entry: Entry
    var parts: [Part] = [.shuffle, .repeat, .volume, .add, .like]
    var size: CGFloat = 28
    var axis = Axis.horizontal
    var foreground: Color?
    var active: Color?

    var body: some View {
        let layout = axis == .horizontal ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
        layout {
            ForEach(parts, id: \.self) { part in
                switch part {
                case .shuffle:
                    button(
                        .shuffle, "shuffle", entry.state.isShuffling == true ? "Turn shuffle off" : "Turn shuffle on",
                        isOn: entry.state.isShuffling, isEnabled: !entry.isStopped)
                case .repeat:
                    button(
                        .repeat, "repeat", entry.state.isRepeating == true ? "Turn repeat off" : "Turn repeat on",
                        isOn: entry.state.isRepeating, isEnabled: !entry.isStopped)
                case .volume:
                    button(
                        .volumeDown, "speaker.minus.fill", "Volume down", isOn: false,
                        isEnabled: !entry.isStopped && entry.state.volume != 0)
                    button(
                        .volumeUp, "speaker.plus.fill", "Volume up", isOn: false,
                        isEnabled: !entry.isStopped && (entry.state.volume ?? 0) < 99)
                case .add:
                    let isAdded = entry.isAdded == true
                    button(
                        .addToPlaylist, isAdded ? "checkmark" : "text.badge.plus",
                        isAdded ? "Added to playlist" : "Add to playlist",
                        isOn: isAdded, isEnabled: entry.isAdded != nil)
                case .like:
                    button(
                        .like, entry.isLiked == true ? "heart.fill" : "heart",
                        entry.isLiked == true ? "Remove from Liked Songs" : "Save to Liked Songs",
                        isOn: entry.isLiked, isEnabled: entry.isLiked != nil)
                }
            }
        }
    }

    private func button(_ command: PlaybackCommand, _ symbol: String, _ label: String, isOn: Bool?, isEnabled: Bool) -> some View
    {
        Button(intent: PlaybackIntent(command)) {
            Image(systemName: symbol)
                .contentTransition(.symbolEffect(.replace))
                .font(.system(size: size * 0.46, weight: .semibold))
                .foregroundStyle(
                    isOn == true
                        ? active ?? entry.palette.accentColor
                        : (foreground ?? entry.palette.inkColor).opacity(isEnabled ? 0.85 : 0.3)
                )
                .frame(width: size, height: size)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .accessibilityLabel(label)
    }
}
