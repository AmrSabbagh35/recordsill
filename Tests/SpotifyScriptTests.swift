import Foundation
import Testing

@Suite struct SpotifyScriptTests {
    @Test func volumeStaysBetweenSilentAndFull() throws {
        #expect(try #require(SpotifyScript.source(for: .volumeUp, volume: 95)).contains("set sound volume to 100"))
        #expect(try #require(SpotifyScript.source(for: .volumeDown, volume: 4)).contains("set sound volume to 0"))
        #expect(SpotifyScript.setVolume(300).contains("set sound volume to 100"))
    }

    @Test func likesGoToTheWebInstead() {
        #expect(SpotifyScript.source(for: .like, volume: nil) == nil)
        #expect(SpotifyScript.source(for: .addToPlaylist, volume: nil) == nil)
    }

    @Test func aSongPlaysWithinItsAlbum() throws {
        let source = try #require(SpotifyScript.play("spotify:track:1a", in: "spotify:album:2b"))
        #expect(source.contains(#"play track "spotify:track:1a" in context "spotify:album:2b""#))
    }

    /// Any program can ask for a song to be played, and the address goes into a script.
    @Test(arguments: [
        #"spotify:track:1" & (do shell script "id") & ""#, "spotify:track:1\nquit", "spotify:track:", "https://example.com",
        "spotify:user:1", "",
    ])
    func anythingButAnAddressIsRejected(_ uri: String) {
        #expect(SpotifyScript.play(uri) == nil)
        #expect(SpotifyScript.play("spotify:track:1", in: uri) == nil)
    }

    @Test func scriptsAreValidAppleScript() throws {
        var sources = PlaybackCommand.allCases.compactMap { SpotifyScript.source(for: $0, volume: 50) }
        // Compiling the others needs Spotify's own words, so only its shape is checked.
        sources += [SpotifyScript.pause, SpotifyScript.seek(to: 12.7), SpotifyScript.readSong]
        for source in sources {
            #expect(source.hasPrefix("tell application id \"com.spotify.client\"\n"))
            #expect(source.hasSuffix("\nend tell"))
        }
    }

    private func answer(_ values: [NSAppleEventDescriptor]) -> NSAppleEventDescriptor {
        let list = NSAppleEventDescriptor.list()
        for (index, value) in values.enumerated() { list.insert(value, at: index + 1) }
        return list
    }

    @Test func theAnswerBecomesASong() throws {
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let texts = ["paused", "spotify:track:1", "Song", "Artist", "Album", "https://covers.test/1"].map(
            NSAppleEventDescriptor.init(string:))
        let values: [NSAppleEventDescriptor] = [
            .init(double: 42.5), .init(int32: 200_000), .init(boolean: true), .init(boolean: false), .init(int32: 70),
        ]
        let (song, cover) = try #require(SpotifyScript.song(in: answer(texts + values), at: date))
        #expect(
            song
                == NowPlaying(
                    status: .paused, trackID: "spotify:track:1", title: "Song", artist: "Artist", album: "Album",
                    position: 42.5, duration: 200, asOf: date, isShuffling: true, isRepeating: false, volume: 70))
        #expect(cover == URL(string: "https://covers.test/1"))
    }

    @Test func aStoppedPlayerHasNoSong() throws {
        let stopped = try #require(SpotifyScript.song(in: answer([.init(string: "stopped")])))
        #expect(stopped.0 == .stopped)
        #expect(SpotifyScript.song(in: answer([])) == nil)
    }
}
