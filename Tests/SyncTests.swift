import Foundation
import Testing

@MainActor
@Suite struct SyncTests {
    private static func album(_ id: String) -> String {
        #"{"uri":"spotify:album:\#(id)","name":"Album \#(id)","artists":[{"name":"Artist"}],"images":[{"url":"https://covers.test/\#(id)","width":300}]}"#
    }

    private static func play(_ album: String, at time: String) -> String {
        #"{"track":{"album":\#(Self.album(album))},"played_at":"\#(time)"}"#
    }

    private func world() -> TestWorld {
        let world = TestWorld()
        let spotify = world.spotify
        spotify.answer("GET me", #"{"id":"me"}"#)
        spotify.answer("GET me/albums", #"{"items":[{"album":\#(Self.album("a"))},{"album":null}]}"#)
        spotify.answer(
            "GET me/tracks",
            #"{"items":[{"track":{"uri":"spotify:track:t","name":"Song","artists":[{"name":"One"},{"name":"Two"}]}}]}"#)
        spotify.answer(
            "GET me/playlists",
            """
            {"items":[{"uri":"spotify:playlist:mine","name":"Mine","owner":{"id":"me","display_name":"Me"}},null,
            {"uri":"spotify:playlist:theirs","name":"Theirs","owner":{"id":"them","display_name":"Them"}}]}
            """)
        spotify.answer("GET me/top/artists", #"{"items":[{"uri":"spotify:artist:x","name":"Artist"}]}"#)
        spotify.answer("GET me/top/tracks", #"{"items":[]}"#)
        spotify.answer(
            "GET me/player/recently-played",
            #"{"items":[\#(Self.play("b", at: "2026-12-20T11:30:00.123Z")),\#(Self.play("b", at: "2026-12-20T11:00:00Z")),\#(Self.play("a", at: "2026-12-20T10:00:00.000Z"))]}"#
        )
        return world
    }

    private func finishSync(_ account: SpotifyAccount) async {
        await eventually("The sync did not finish") { !account.isSyncing }
    }

    @Test func everythingIsSavedForTheWidgets() async throws {
        let world = world()
        let account = try world.connectedAccount()
        account.start()
        await finishSync(account)

        #expect(account.message == nil)
        let library = try #require(world.store.loadLibrary())
        #expect(library.albums.map(\.title) == ["Album a"])
        #expect(library.albums.first?.artworkFile == "a.jpg")
        #expect(library.tracks.first?.artist == "One, Two")
        let collections = try #require(world.store.loadCollections())
        #expect(collections.playlists?.map(\.artist) == ["Me", "Them"])
        #expect(collections.recent?.map(\.uri) == ["spotify:album:b", "spotify:album:a"])
        #expect(account.ownPlaylists.map(\.title) == ["Mine"])
        #expect(world.store.loadCatalog()?.albums.count == 1)
        #expect(account.diaryDays == 1)
    }

    @Test func anUnchangedLibraryLeavesTheWidgetsAlone() async throws {
        let world = world()
        let account = try world.connectedAccount()
        account.start()
        await finishSync(account)
        let reloads = world.widgetReloads
        #expect(reloads > 0)
        account.sync()
        await finishSync(account)
        #expect(world.widgetReloads == reloads)
    }

    @Test func aPlayIsWrittenDownOnce() async throws {
        let world = world()
        let account = try world.connectedAccount()
        account.start()
        await finishSync(account)
        account.sync()
        await finishSync(account)
        let entries = try #require(world.store.loadDiary()?.days.values.joined())
        #expect(
            Dictionary(uniqueKeysWithValues: entries.map { ($0.uri, $0.plays) }) == ["spotify:album:a": 1, "spotify:album:b": 2])
    }

    @Test func oneRefusedFeatureDoesNotStopTheOthers() async throws {
        let world = world()
        world.spotify.answer("GET me/top/artists", code: 403, #"{"error":{"message":"No"}}"#)
        let account = try world.connectedAccount()
        account.start()
        await finishSync(account)
        #expect(account.status == .connected)
        #expect(world.store.loadCollections()?.topArtists == nil)
        #expect(world.store.loadCollections()?.playlists?.count == 2)
    }

    @Test func lessAccessStillShowsTheLibrary() async throws {
        let world = world()
        world.spotify.answerTokens(scopes: ["user-library-read"])
        let account = try world.connectedAccount()
        account.start()
        await finishSync(account)
        #expect(account.needsReconnect)
        #expect(world.store.loadLibrary()?.albums.count == 1)
        #expect(world.store.loadCollections() == nil)
        #expect(world.spotify.count("GET me/top/artists") == 0)
    }

    @Test func anExpiredLoginDisconnectsButKeepsTheDiary() async throws {
        let world = world()
        try world.store.saveDiary(Diary(days: ["2026-12-01": []]))
        world.spotify.answer("POST token", code: 400, #"{"error":"invalid_grant","error_description":"Revoked"}"#)
        let account = try world.connectedAccount()
        account.start()
        await finishSync(account)
        #expect(account.status == .disconnected)
        #expect(account.message == SpotifyAPI.Failure.loginExpired.localizedDescription)
        #expect(world.store.loadLibrary() == nil)
        #expect(world.store.loadDiary() != nil)
    }

    @Test func aNetworkProblemKeepsWhatWasThere() async throws {
        let world = world()
        world.spotify.answer("GET me/albums", code: 500, "")
        let account = try world.connectedAccount()
        account.start()
        await finishSync(account)
        #expect(account.status == .connected)
        #expect(account.message != nil)
        #expect(world.store.loadLibrary() != nil)
        #expect(world.keychain.content == .token("saved"))
    }

    @Test func disconnectingRemovesEverything() async throws {
        let world = world()
        let account = try world.connectedAccount()
        account.start()
        await finishSync(account)
        account.disconnect()
        #expect(world.keychain.content == .missing)
        #expect(world.store.loadLibrary() == nil)
        #expect(world.store.loadCollections() == nil)
        #expect(world.store.loadCatalog() == nil)
        #expect(world.store.loadDiary() == nil)
        #expect(account.ownPlaylists.isEmpty)
    }

    @Test(arguments: ["POST token", "GET me/albums", "GET me/top/tracks", "GET me"])
    func disconnectingDuringASyncLeavesNothingBehind(_ request: String) async throws {
        let world = world()
        let account = try world.connectedAccount()
        world.spotify.before[request] = { await account.disconnect() }
        account.start()
        await finishSync(account)
        #expect(account.status == .disconnected)
        #expect(account.message == nil)
        #expect(world.store.loadLibrary() == nil)
        #expect(world.store.loadCatalog() == nil)
        #expect(world.store.loadDiary() == nil)
        #expect(account.ownPlaylists.isEmpty)
    }
}
