import Foundation
import Testing

@Suite struct PlaybackTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func state(_ status: NowPlaying.Status, at position: Double, asOf date: Date? = nil) -> NowPlaying {
        NowPlaying(status: status, trackID: "spotify:track:1", title: "Song", position: position, duration: 200, asOf: date ?? now)
    }

    @Test func progressMovesOnlyWhilePlaying() {
        let later = now.addingTimeInterval(50)
        #expect(state(.playing, at: 50).progress(at: later) == 0.5)
        #expect(state(.paused, at: 50).progress(at: later) == 0.25)
    }

    @Test func progressStaysInRange() {
        #expect(state(.playing, at: 190).progress(at: now.addingTimeInterval(600)) == 1)
        #expect(state(.playing, at: 0).progress(at: now.addingTimeInterval(-5)) == 0)
        #expect(NowPlaying.stopped.progress(at: now) == 0)
    }

    @Test func onlyASeekCountsAsAChangeOfPosition() {
        let start = state(.playing, at: 10)
        #expect(start.looksSame(as: state(.playing, at: 40, asOf: now.addingTimeInterval(30))))
        #expect(!start.looksSame(as: state(.playing, at: 90, asOf: now.addingTimeInterval(30))))
        #expect(!start.looksSame(as: state(.paused, at: 10)))
    }

    @Test func volumeOffByOneIsIgnored() {
        var a = state(.paused, at: 10), b = a
        (a.volume, b.volume) = (50, 49)
        #expect(a.looksSame(as: b))
        b.volume = 40
        #expect(!a.looksSame(as: b))
    }

    @Test func currentSongIsFoundByIDThenByTitle() {
        let album = Album(uri: "album", title: "Album", artist: "Artist", tracks: [
            .init(uri: "spotify:track:0", title: "Intro", duration: 60),
            .init(uri: "spotify:track:1", title: "Song", duration: 200),
        ])
        var playing = state(.playing, at: 0)
        #expect(album.index(of: playing) == 1)
        // Another edition's copy of the same song.
        playing.trackID = "spotify:track:other"
        playing.album = "Album"
        #expect(album.index(of: playing) == 1)
        playing.album = "Another Album"
        #expect(album.index(of: playing) == nil)
    }
}

@Suite struct DiaryTests {
    private func entry(_ uri: String) -> Diary.Entry { .init(uri: uri, title: uri, artist: "Artist", plays: 1) }

    @Test func mostPlayedAlbumWinsTheDay() {
        var diary = Diary()
        let day = Date(timeIntervalSince1970: 1_800_000_000)
        ["a", "b", "b"].forEach { diary.add(entry($0), at: day) }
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
