import Foundation
import Testing

@Suite struct DiaryTests {
    private func entry(_ uri: String) -> Diary.Entry { .init(uri: uri, title: uri, artist: "Artist", plays: 1) }

    @Test func mostPlayedAlbumWinsTheDay() {
        var diary = Diary()
        let day = Date(timeIntervalSince1970: 1_800_000_000)
        for album in ["a", "b", "b"] { diary.add(entry(album), at: day) }
        #expect(diary.top(on: day)?.uri == "b")
        #expect(diary.plays(on: day) == 3)
    }

    @Test func daysOlderThanAYearAreDropped() {
        var diary = Diary()
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        for day in 0..<410 { diary.add(entry("a"), at: Calendar.current.date(byAdding: .day, value: day, to: start)!) }
        #expect(diary.days.count == 400)
        #expect(diary.top(on: start) == nil)
    }
}
