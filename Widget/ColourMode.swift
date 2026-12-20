import AppIntents

/// Where a widget takes its colours from.
enum ColourMode: String, AppEnum {
    case match, dark, light, red, orange, yellow, green, blue, pink

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Colours"
    static let caseDisplayRepresentations: [ColourMode: DisplayRepresentation] = [
        .match: "Match Cover", .dark: "Always Dark", .light: "Always Light",
        .red: "Red", .orange: "Orange", .yellow: "Yellow", .green: "Green", .blue: "Blue", .pink: "Pink",
    ]

    fileprivate var fixedAccent: [Double]? {
        switch self {
        case .match, .dark, .light: nil
        case .red: [0.97, 0.42, 0.38]
        case .orange: [0.98, 0.6, 0.26]
        case .yellow: [0.97, 0.82, 0.3]
        case .green: [0.45, 0.83, 0.5]
        case .blue: [0.45, 0.68, 0.98]
        case .pink: [0.97, 0.52, 0.76]
        }
    }
}

extension Palette {
    func adjusted(to mode: ColourMode) -> Palette {
        if let accent = mode.fixedAccent { return Palette(base: accent.map { $0 * 0.24 }, accent: accent) }
        switch mode {
        case .dark:
            return Palette(base: [0.08, 0.08, 0.09], accent: accent)
        case .light:
            let base = [0.95, 0.94, 0.92]
            var accent = accent
            while Palette.contrast(accent, base) < 4.5, accent.max()! > 0.05 { accent = accent.map { $0 * 0.94 } }
            return Palette(base: base, accent: accent)
        default:
            return self
        }
    }
}
