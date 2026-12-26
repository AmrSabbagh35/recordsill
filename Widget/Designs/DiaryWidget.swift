import AppIntents
import SwiftUI
import WidgetKit

struct DiaryWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .diary, DiaryIntent.self, kind: "DiaryWidget",
            description: "A calendar where each day wears the cover it heard most.")
    }
}

struct DiaryIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .diary) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// A calendar where each day wears the cover it heard most.
struct DiaryView: View {
    let entry: Entry
    let family: WidgetFamily
    private let calendar = Calendar.current

    var body: some View {
        CollectionGate(entry: entry, items: entry.diary == nil ? entry.collections == nil ? nil : [] : [placeholder]) { _ in
            switch family {
            case .systemSmall: today
            case .systemLarge: month
            default: weeks
            }
        }
    }

    /// The gate wants a list; the diary itself is what matters here.
    private let placeholder = Library.Item(uri: "", title: "", artist: "")

    private var today: some View {
        let top = entry.diary?.top(on: entry.date)
        let plays = entry.diary?.plays(on: entry.date) ?? 0
        return VStack(alignment: .leading, spacing: 6) {
            if let top {
                play(top) {
                    cover(top).frame(maxWidth: .infinity, maxHeight: .infinity).clipShape(RoundedRectangle(cornerRadius: 8))
                }
            } else {
                RoundedRectangle(cornerRadius: 8).fill(entry.palette.inkColor.opacity(0.1)).overlay {
                    Image(systemName: "moon.zzz").opacity(0.6)
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(entry.date.formatted(.dateTime.weekday(.wide))).font(.system(size: 13, weight: .bold))
                Text(plays == 1 ? "1 song today" : "\(plays) songs today").font(.system(size: 11)).opacity(0.85)
            }
        }
        .padding(13)
    }

    private var weeks: some View {
        let start = calendar.date(byAdding: .day, value: -14, to: startOfWeek(entry.date))!
        return VStack(spacing: 3) {
            weekdays
            grid(from: start, rows: 3, size: CGSize(width: 43, height: 38), dimsOtherMonths: false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var month: some View {
        let first = calendar.dateInterval(of: .month, for: entry.date)!.start
        let start = startOfWeek(first)
        let days = calendar.dateComponents([.day], from: start, to: calendar.dateInterval(of: .month, for: entry.date)!.end).day!
        let rows = (days + 6) / 7
        return VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text(entry.date.formatted(.dateTime.month(.wide))).font(.system(size: 22, weight: .heavy)).foregroundStyle(
                    entry.palette.accentColor)
                Spacer()
                let total =
                    entry.diary?.days.filter { $0.key.hasPrefix(Diary.key(for: entry.date).prefix(7)) }.values.joined().reduce(0)
                { $0 + $1.plays } ?? 0
                Text(total == 1 ? "1 song" : "\(total) songs").font(.system(size: 12, weight: .semibold)).opacity(0.85)
            }
            weekdays
            grid(
                from: start, rows: rows, size: CGSize(width: 41, height: (248 - CGFloat(rows - 1) * 3) / CGFloat(rows)),
                dimsOtherMonths: true)
        }
        .padding(.horizontal, 18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var weekdays: some View {
        let names = calendar.veryShortStandaloneWeekdaySymbols
        return HStack(spacing: 3) {
            ForEach(0..<7, id: \.self) { index in
                Text(names[(index + calendar.firstWeekday - 1) % 7]).font(.system(size: 11, weight: .semibold)).opacity(0.8)
                    .frame(width: family == .systemLarge ? 41 : 43)
            }
        }
    }

    private func startOfWeek(_ date: Date) -> Date { calendar.dateInterval(of: .weekOfYear, for: date)!.start }

    private func grid(from start: Date, rows: Int, size: CGSize, dimsOtherMonths: Bool) -> some View {
        VStack(spacing: 3) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 3) {
                    ForEach(0..<7, id: \.self) { column in
                        let date = calendar.date(byAdding: .day, value: row * 7 + column, to: start)!
                        day(date, isDimmed: dimsOtherMonths && !calendar.isDate(date, equalTo: entry.date, toGranularity: .month))
                            .frame(width: size.width, height: size.height)
                    }
                }
            }
        }
    }

    @ViewBuilder private func day(_ date: Date, isDimmed: Bool) -> some View {
        let number = calendar.component(.day, from: date)
        let isToday = calendar.isDate(date, inSameDayAs: entry.date)
        if let top = entry.diary?.top(on: date) {
            play(top) {
                cover(top)
                    .overlay(alignment: .topLeading) {
                        Text("\(number)").font(.system(size: 11, weight: .heavy)).foregroundStyle(.white).padding(.horizontal, 3)
                            .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 3)).padding(2)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .overlay {
                        if isToday { RoundedRectangle(cornerRadius: 5).strokeBorder(entry.palette.accentColor, lineWidth: 2.5) }
                    }
            }
        } else {
            RoundedRectangle(cornerRadius: 5).fill(entry.palette.inkColor.opacity(isDimmed ? 0.03 : 0.08))
                .overlay {
                    Text("\(number)").font(.system(size: 12, weight: isToday ? .heavy : .medium)).opacity(isDimmed ? 0.35 : 0.75)
                }
                .overlay {
                    if isToday { RoundedRectangle(cornerRadius: 5).strokeBorder(entry.palette.accentColor, lineWidth: 2.5) }
                }
        }
    }

    private func cover(_ album: Diary.Entry) -> some View {
        CoverImage(image: album.artworkFile.flatMap { entry.covers[$0] }, placeholderSize: 14).background(
            entry.palette.inkColor.opacity(0.1))
    }

    private func play(_ album: Diary.Entry, @ViewBuilder content: @escaping () -> some View) -> some View {
        AlbumButton(album: .init(uri: album.uri, title: album.title, artist: album.artist), content: content)
    }
}
