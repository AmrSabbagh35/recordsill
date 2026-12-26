import SwiftUI

extension Color {
    init(rgb: [Double]) { self.init(red: rgb[0], green: rgb[1], blue: rgb[2]) }
}

extension Palette {
    var baseColor: Color { Color(rgb: base) }
    var accentColor: Color { Color(rgb: accent) }
    /// Text colour for the background.
    var inkColor: Color { Self.contrast(base, [1, 1, 1]) >= 4.5 ? .white : Color(white: 0.1) }
    /// Black or white, whichever reads better on the accent.
    var onAccent: Color {
        Self.contrast(accent, [0.07, 0.07, 0.07]) >= Self.contrast(accent, [1, 1, 1]) ? Color(white: 0.07) : .white
    }
}
