import Foundation

/// Everything that can be picked by name: for pinning, Siri and the designs
/// that show many covers at once.
struct Catalog: Codable, Equatable {
    var albums: [Library.Item] = []
    var playlists: [Library.Item] = []
    /// Newest liked songs.
    var tracks: [Library.Item] = []

    var pickable: [Library.Item] { playlists + albums }
    var artworkFiles: Set<String> { Set(pickable.compactMap(\.artworkFile)) }
}

/// What was played on each day, on any device, built from Spotify's recently
/// played list. Kept only on this Mac.
struct Diary: Codable, Equatable {
    struct Entry: Codable, Equatable {
        var uri: String
        var title: String
        var artist: String
        var artworkFile: String?
        var palette: Palette?
        var plays: Int
    }

    /// Albums per day, keyed as "2026-12-20" in local time.
    var days: [String: [Entry]] = [:]
    var lastPlay: Date?

    static func key(for date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
    }

    func top(on date: Date) -> Entry? { days[Self.key(for: date)]?.max { $0.plays < $1.plays } }
    func plays(on date: Date) -> Int { days[Self.key(for: date)]?.reduce(0) { $0 + $1.plays } ?? 0 }

    /// Only each day's most played cover is ever shown.
    var artworkFiles: Set<String> { Set(days.values.compactMap { $0.max { $0.plays < $1.plays }?.artworkFile }) }

    /// The covers a month view around `date` can show.
    func artworkFiles(near date: Date) -> Set<String> {
        let nearby = (-45...7).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: date) }
        return Set(nearby.compactMap { top(on: $0)?.artworkFile })
    }

    mutating func add(_ entry: Entry, at date: Date) {
        let key = Self.key(for: date)
        if let index = days[key]?.firstIndex(where: { $0.uri == entry.uri }) {
            days[key]![index].plays += 1
        } else {
            days[key, default: []].append(entry)
        }
        lastPlay = max(lastPlay ?? date, date)
        // A little over a year is plenty for a calendar.
        for old in days.keys.sorted().dropLast(400) { days[old] = nil }
    }
}
