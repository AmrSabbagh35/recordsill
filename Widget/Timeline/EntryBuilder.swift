import AppKit
import OSLog
import WidgetKit

/// Turns saved data and the chosen design into timeline entries.
enum EntryBuilder {
    private static let log = Logger(subsystem: Identifiers.hostApp, category: "widget")

    static func snapshot(
        _ design: Design, _ colour: ColourMode = .match, pinned: [String] = [], family: WidgetFamily, size: CGSize,
        isPreview: Bool
    ) async -> Entry {
        var entry = Entry.current(for: design, pinned: pinned)
        entry.colour = colour
        if isPreview {
            // The gallery should always show the design, even with nothing playing.
            if entry.isStopped { entry.state = Entry.sample.state }
            entry.library = entry.library ?? Entry.sample.library
            entry.hostIsRunning = true
        }
        return await finish(entry, design, family, size)
    }

    static func timeline(
        _ design: Design, _ colour: ColourMode = .match, pinned: [String] = [], family: WidgetFamily, size: CGSize
    ) async -> Timeline<Entry> {
        var start = Entry.current(for: design, pinned: pinned)
        start.colour = colour
        let first = await finish(start, design, family, size)
        var entries = [first]
        // Extra entries belong to the same timeline, so they cost no reloads.
        // Each holds a picture, and widgets have little memory, so keep them few.
        if design.followsProgress, let interval = first.state.playingInterval {
            let step = max(30, (first.state.duration ?? 0) / 6)
            var date = first.date.addingTimeInterval(step)
            while date < interval.upperBound, entries.count < 7 {
                var next = first
                next.date = date
                entries.append(await finish(next, design, family, size))
                date += step
            }
        }
        // Day and night colours: one entry drawn for the moment they swap, and
        // a reload then, so the next swap is planned from fresh data.
        let change = colour.nextChange(after: first.date)
        if let change {
            var next = entries.last { $0.date <= change } ?? first
            next.date = change
            entries.append(await finish(next, design, family, size))
            entries.sort { $0.date < $1.date }
        }
        log.notice(
            "Timeline: \(design.rawValue, privacy: .public) \(family.description, privacy: .public), \(first.state.status.rawValue, privacy: .public), picture: \(first.snapshot != nil), host: \(first.hostIsRunning), library: \(first.library != nil), entries: \(entries.count)"
        )
        // The host app asks for a reload whenever something changes, so only
        // designs that show the date need one of their own.
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: .now))!
        let reload = [design.showsDate ? tomorrow : nil, change].compactMap { $0 }.min()
        return Timeline(entries: entries, policy: reload.map { .after($0) } ?? .never)
    }

    private static func finish(_ entry: Entry, _ design: Design, _ family: WidgetFamily, _ size: CGSize) async -> Entry {
        var entry = entry
        entry.design = design
        let ready = entry
        entry.snapshot = await MainActor.run {
            autoreleasepool { DesignView.snapshot(design, family: family, entry: ready, size: size) }
        }
        return entry
    }
}
