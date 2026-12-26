import AppIntents

/// Where a widget takes its colours from.
enum ColourMode: String, AppEnum {
    case match, dayNight, dark, light, red, orange, yellow, green, blue, pink

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Colours"
    static let caseDisplayRepresentations: [ColourMode: DisplayRepresentation] = [
        .match: "Match Cover", .dayNight: "Light by Day, Dark at Night", .dark: "Always Dark", .light: "Always Light",
        .red: "Red", .orange: "Orange", .yellow: "Yellow", .green: "Green", .blue: "Blue", .pink: "Pink",
    ]

    fileprivate var fixedAccent: [Double]? {
        switch self {
        case .match, .dayNight, .dark, .light: nil
        case .red: [0.97, 0.42, 0.38]
        case .orange: [0.98, 0.6, 0.26]
        case .yellow: [0.97, 0.82, 0.3]
        case .green: [0.45, 0.83, 0.5]
        case .blue: [0.45, 0.68, 0.98]
        case .pink: [0.97, 0.52, 0.76]
        }
    }

    /// Day runs from 7:00 to 19:00 local time.
    static let dayHours = 7..<19

    /// The colours to use at a moment: day and night become light or dark.
    func resolved(at date: Date) -> ColourMode {
        guard self == .dayNight else { return self }
        return Self.dayHours.contains(Calendar.current.component(.hour, from: date)) ? .light : .dark
    }

    /// When day and night next change places, or nil for every other choice.
    func nextChange(after date: Date) -> Date? {
        guard self == .dayNight else { return nil }
        let calendar = Calendar.current
        return [Self.dayHours.lowerBound, Self.dayHours.upperBound]
            .compactMap {
                calendar.nextDate(
                    after: date, matching: DateComponents(hour: $0, minute: 0, second: 0), matchingPolicy: .nextTime)
            }
            .min()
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
