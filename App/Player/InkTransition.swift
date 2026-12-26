import SwiftUI

/// The next cover spreading like ink, drawn by `inkReveal` in Effects.metal.
struct InkReveal: ViewModifier, Animatable {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var progress: Double
    let seed: Double
    let size: CGSize
    let glow: Color
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        if reduceMotion {
            content.opacity(progress)
        } else {
            content.colorEffect(
                ShaderLibrary.inkReveal(.float2(size), .float(progress), .float(seed), .color(glow)), isEnabled: progress < 1)
        }
    }
}

/// The cover before it, pulled along by the ink.
struct InkPull: ViewModifier, Animatable {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var progress: Double
    let seed: Double
    let size: CGSize
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content.distortionEffect(
            ShaderLibrary.inkPull(.float2(size), .float(progress), .float(seed)),
            maxSampleOffset: CGSize(width: 40, height: 40), isEnabled: !reduceMotion)
    }
}
