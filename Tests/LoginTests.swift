import Foundation
import Testing

@MainActor
@Suite struct LoginTests {
    /// The example from RFC 7636, appendix B.
    @Test func loginSendsTheRightChallengeAndNoSecret() throws {
        let url = SpotifyAPI.authorizeURL(clientID: "id", verifier: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk", state: "state")
        let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        let query = Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value) })
        #expect(query["code_challenge"] == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
        #expect(query["code_challenge_method"] == "S256")
        #expect(query["redirect_uri"] == "spotifywidget://callback")
        #expect(query["client_secret"] == nil)
        #expect(!url.absoluteString.contains("dBjftJeZ4CVP"))
    }

    @Test func onlyRealClientIDsAreAccepted() {
        let world = TestWorld()
        let login = SpotifyLogin(world.services)
        #expect(login.clientIDIsValid)
        login.clientID = "not an ID"
        #expect(!login.clientIDIsValid)
    }

    // MARK: The browser's answer

    private func callback(to login: SpotifyLogin, _ query: String) throws -> URL {
        let items = URLComponents(url: login.begin(), resolvingAgainstBaseURL: false)?.queryItems
        let state = try #require(items?.first { $0.name == "state" }?.value)
        return URL(string: "spotifywidget://callback?\(query)&state=\(state)")!
    }

    @Test func aFinishedLoginIsSaved() async throws {
        let world = TestWorld(keychain: .missing)
        world.spotify.answerTokens(refreshToken: "new")
        let login = SpotifyLogin(world.services)
        #expect(try await login.finish(with: callback(to: login, "code=abc")) == .finished)
        #expect(world.keychain.content == .token("new"))
        #expect(login.hasExtraAccess && login.canEditPlaylists)
        #expect(try await login.accessToken() == "access")
        #expect(world.spotify.count("POST token") == 1)
    }

    @Test func aLoginSomeoneElseStartedIsIgnored() async throws {
        let world = TestWorld(keychain: .missing)
        let login = SpotifyLogin(world.services)
        _ = login.begin()
        #expect(try await login.finish(with: URL(string: "spotifywidget://callback?code=abc&state=forged")!) == .ignored)
        #expect(world.spotify.requests.isEmpty)
    }

    @Test func sayingNoInTheBrowserCancels() async throws {
        let world = TestWorld()
        let login = SpotifyLogin(world.services)
        #expect(try await login.finish(with: callback(to: login, "error=access_denied")) == .cancelled)
    }

    // MARK: Renewing access

    /// macOS may ask for a password each time the keychain is opened. Version
    /// 0.1.0 opened it every hour, and once for every part of the app at once.
    @Test func theKeychainIsReadOncePerLaunch() async throws {
        let world = TestWorld()
        world.spotify.answerTokens(expiresIn: 60)
        let login = SpotifyLogin(world.services)
        async let first = login.accessToken()
        async let second = login.accessToken()
        async let third = login.accessToken()
        _ = try await (first, second, third)
        #expect(world.spotify.count("POST token") == 1)

        _ = try await login.accessToken()
        #expect(world.spotify.count("POST token") == 2)
        #expect(world.keychain.loads == 1)
        #expect(world.keychain.saves == 1)
    }

    @Test func aReplacedRefreshTokenIsSaved() async throws {
        let world = TestWorld()
        world.spotify.answerTokens(refreshToken: "second", expiresIn: 60)
        let login = SpotifyLogin(world.services)
        _ = try await login.accessToken()
        #expect(world.keychain.content == .token("second"))
        world.spotify.answerTokens(refreshToken: "third", expiresIn: 60)
        _ = try await login.accessToken()
        #expect(world.keychain.content == .token("third"))
        #expect(world.keychain.loads == 1)
    }

    @Test func accessIsKeptUntilItRunsOut() async throws {
        let world = TestWorld()
        let login = SpotifyLogin(world.services)
        _ = try await login.accessToken()
        _ = try await login.accessToken()
        #expect(world.spotify.count("POST token") == 1)
    }

    @Test func aRefusalIsNotAskedAgain() async {
        let world = TestWorld(keychain: .refused)
        let login = SpotifyLogin(world.services)
        for _ in 0..<2 {
            await #expect(throws: SpotifyAPI.Failure.self) { try await login.accessToken() }
        }
        #expect(world.keychain.loads == 1)
        #expect(world.spotify.requests.isEmpty)
    }

    @Test func forgettingDuringARenewalLeavesNothingBehind() async throws {
        let world = TestWorld()
        let login = SpotifyLogin(world.services)
        world.spotify.before["POST token"] = { await login.forget() }
        await #expect(throws: SpotifyAPI.Failure.self) { try await login.accessToken() }
        #expect(world.keychain.content == .missing)
        #expect(!login.hasExtraAccess)
    }
}
