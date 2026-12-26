import SwiftUI

/// Moves by itself while playing: the system animates the timer interval.
struct ProgressBar: View {
    @Environment(\.progressDrawing) private var drawing
    let entry: Entry
    let color: Color
    var track: Color?

    var body: some View {
        Group {
            if drawing == .space || (drawing == .snapshot && entry.isPlaying) {
                Color.clear
            } else if drawing == .live, let interval = entry.state.playingInterval {
                ProgressView(
                    timerInterval: interval, countsDown: false, label: { EmptyView() }, currentValueLabel: { EmptyView() }
                )
                .progressViewStyle(.linear)
                .tint(color)
                // The system bar is 8 points tall; match the paused one.
                .scaleEffect(y: 0.62)
            } else {
                GeometryReader { area in
                    Capsule().fill(track ?? entry.palette.inkColor.opacity(0.2))
                    if !entry.isStopped {
                        Capsule().fill(color).frame(width: max(5, area.size.width * entry.progress))
                    }
                }
                .frame(height: 5)
            }
        }
        .frame(height: 6)
        .anchorPreference(key: ProgressBarBounds.self, value: .bounds) { [$0] }
        .accessibilityHidden(true)
    }
}

/// How a progress bar draws itself.
enum ProgressDrawing {
    /// A system bar that moves by itself.
    case live
    /// Plain shapes, left out while playing because the live bar goes on top.
    case snapshot
    /// Nothing, only the room it takes.
    case space
    /// Plain shapes showing the position at the entry's date.
    case fixed
}

private struct ProgressDrawingKey: EnvironmentKey { static let defaultValue = ProgressDrawing.live }

extension EnvironmentValues {
    var progressDrawing: ProgressDrawing {
        get { self[ProgressDrawingKey.self] }
        set { self[ProgressDrawingKey.self] = newValue }
    }
}

/// Where the design put its progress bars.
struct ProgressBarBounds: PreferenceKey {
    static let defaultValue: [Anchor<CGRect>] = []
    static func reduce(value: inout [Anchor<CGRect>], nextValue: () -> [Anchor<CGRect>]) { value += nextValue() }
}
