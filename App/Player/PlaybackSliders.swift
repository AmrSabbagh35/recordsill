import SwiftUI

/// Follows the song, and jumps to where it is dropped.
struct SeekBar: View {
    let state: NowPlaying
    let accent: Color
    let isVisible: Bool
    let seek: (Double) -> Void
    @State private var dragged: Double?

    var body: some View {
        TimelineView(.periodic(from: .now, by: isVisible && state.status == .playing ? 0.5 : 60)) { context in
            let duration = state.duration ?? 0
            let position = dragged ?? state.progress(at: context.date) * duration
            VStack(spacing: 1) {
                Slider(value: Binding(get: { position }, set: { dragged = $0 }), in: 0...max(duration, 1)) { isEditing in
                    guard !isEditing, let target = dragged else { return }
                    seek(target)
                    // Hold the thumb in place until Spotify reports the jump.
                    Task {
                        try? await Task.sleep(for: .milliseconds(500))
                        dragged = nil
                    }
                }
                .controlSize(.small).tint(accent).accessibilityLabel("Position")
                HStack {
                    Text(timeText(position))
                    Spacer()
                    Text(timeText(duration))
                }
                .font(.system(size: 11)).monospacedDigit().opacity(0.8)
            }
        }
    }
}

struct VolumeBar: View {
    let volume: Int
    let accent: Color
    let set: (Int) -> Void
    @State private var dragged: Double?

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "speaker.fill").font(.system(size: 11)).opacity(0.8)
            Slider(value: Binding(get: { dragged ?? Double(volume) }, set: { dragged = $0 }), in: 0...100) { isEditing in
                guard !isEditing, let target = dragged else { return }
                set(Int(target.rounded()))
                Task {
                    try? await Task.sleep(for: .milliseconds(500))
                    dragged = nil
                }
            }
            .controlSize(.small).tint(accent).accessibilityLabel("Volume")
            Image(systemName: "speaker.wave.3.fill").font(.system(size: 11)).opacity(0.8)
        }
    }
}

func timeText(_ seconds: Double) -> String {
    Duration.seconds(seconds).formatted(.time(pattern: seconds >= 3600 ? .hourMinuteSecond : .minuteSecond))
}
