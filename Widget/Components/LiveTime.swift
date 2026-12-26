import SwiftUI

/// The time, kept right by the system. Left out of pictures, where it would
/// stand still; `WidgetFrame` draws it on top instead.
struct LiveTime: View {
    @Environment(\.progressDrawing) private var drawing
    let size: CGFloat

    var body: some View {
        Text(.now, style: .time)
            .font(.system(size: size, weight: .black).width(.compressed)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
            .opacity(drawing == .snapshot || drawing == .space ? 0 : 1)
            .anchorPreference(key: ClockBounds.self, value: .bounds) { ClockPlace(bounds: $0, size: size) }
    }
}

struct ClockPlace {
    let bounds: Anchor<CGRect>
    let size: CGFloat
}

struct ClockBounds: PreferenceKey {
    static let defaultValue: ClockPlace? = nil
    static func reduce(value: inout ClockPlace?, nextValue: () -> ClockPlace?) { value = value ?? nextValue() }
}
