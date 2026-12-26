import Foundation
import Testing

@MainActor
@Suite struct CurrentSongTests {
    private let world = TestWorld()
    private let song = NowPlaying(status: .playing, trackID: "spotify:track:t1", title: "Song", artist: "Artist", album: "Album")

    private func connectedSong() -> CurrentSong {
        let spotify = world.spotify
        spotify.answer(
            "GET tracks/t1", #"{"album":{"uri":"spotify:album:a1","name":"Album","artists":[{"name":"Artist"}]}}"#)
        spotify.answer(
            "GET albums/a1/tracks",
            #"{"items":[{"uri":"spotify:track:t0","name":"Intro","duration_ms":60000},{"uri":"spotify:track:t1","name":"Song","duration_ms":200500}],"next":null}"#
        )
        spotify.answer("GET me/library/contains", "[false]")
        spotify.answer(
            "GET me/player/queue", #"{"queue":[{"uri":"spotify:track:t2","name":"Next","artists":[{"name":"Artist"}]}]}"#)
        spotify.answer("GET me/player/currently-playing", #"{"context":{"uri":"spotify:album:a1"}}"#)
        let login = SpotifyLogin(world.services)
        let current = CurrentSong(world.services, login: login)
        current.isConnected = true
        return current
    }

    @Test func aNewSongBringsItsAlbumLikeAndQueue() async throws {
        let current = connectedSong()
        current.changed(to: song)
        await eventually("No details") { world.store.loadDetails() != nil }
        #expect(current.album?.tracks.map(\.duration) == [60, 200.5])
        #expect(current.isLiked == false)
        let details = try #require(world.store.loadDetails())
        #expect(details.queue?.map(\.title) == ["Next"])
        #expect(details.contextURI == "spotify:album:a1")
        #expect(details.isAdded == nil)
    }

    @Test func aLikeShowsAtOnceAndIsTakenBackIfRefused() async {
        let current = connectedSong()
        current.changed(to: song)
        await eventually("No details") { world.store.loadDetails() != nil }

        world.spotify.answer("PUT me/library", "")
        current.toggleLike()
        #expect(current.isLiked == true)
        await eventually("The like was not sent") { world.spotify.count("PUT me/library") == 1 }

        world.spotify.answer("DELETE me/library", code: 500, "")
        current.toggleLike()
        #expect(current.isLiked == false)
        await eventually("The like did not come back") { current.isLiked == true }
        #expect(world.store.loadDetails()?.isLiked == true)
    }

    @Test func theWidgetsButtonAddsASongOnce() async {
        let current = connectedSong()
        world.spotify.answer("POST playlists/p1/items", "")
        current.quickPlaylist = "spotify:playlist:p1"
        current.changed(to: song)
        await eventually("No details") { world.store.loadDetails()?.isAdded == false }
        current.add()
        await eventually("The song was not added") { world.store.loadDetails()?.isAdded == true }
        current.add()
        #expect(current.lastAdded == song.trackID)
        #expect(world.spotify.count("POST playlists/p1/items") == 1)
    }

    @Test func nothingIsAddedWithoutAPlaylist() async throws {
        let current = connectedSong()
        current.changed(to: song)
        await eventually("No details") { world.store.loadDetails() != nil }
        current.add()
        try await Task.sleep(for: .milliseconds(50))
        #expect(!world.spotify.requests.contains { $0.hasPrefix("POST playlists") })
    }

    @Test func aNewSongReturnsToItsOwnPage() throws {
        let current = connectedSong()
        try world.store.saveAlbum(
            Album(
                uri: "spotify:album:a1", title: "Album", artist: "Artist",
                tracks: [.init(uri: song.trackID, title: "Song", duration: 200)]))
        current.turnPage(.next)
        #expect(world.store.loadAlbum()?.pageShift == 1)
        current.changed(to: song)
        #expect(world.store.loadAlbum()?.pageShift == 0)
    }

    @Test func nothingIsLoadedWithoutAnAccount() async throws {
        let current = connectedSong()
        current.isConnected = false
        current.changed(to: song)
        try await Task.sleep(for: .milliseconds(500))
        #expect(world.spotify.requests.isEmpty)
    }
}
