import SwiftUI

struct PressStyle: ButtonStyle {
    @State private var isHovering = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(isHovering ? 0.08 : 0)
            .scaleEffect(configuration.isPressed ? 0.92 : isHovering ? 1.05 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
            .animation(.easeOut(duration: 0.15), value: isHovering)
            .onHover { isHovering = $0 }
    }
}

struct PanelButton: View {
    @Environment(\.isEnabled) private var isEnabled
    let symbol: String
    let label: String
    let size: CGFloat
    var colour = Color.white
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).contentTransition(.symbolEffect(.replace)).font(.system(size: size, weight: .semibold))
                .foregroundStyle(colour.opacity(isEnabled ? 1 : 0.35))
                .frame(width: 32, height: 32).contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(label)
    }
}
