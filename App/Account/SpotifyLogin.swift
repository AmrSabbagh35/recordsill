import Foundation
import OSLog

/// Logs in to Spotify and keeps access going: Spotify's access tokens last an
/// hour, and a refresh token, kept in the keychain, gets the next one.
@MainActor @Observable
final class SpotifyLogin {
    enum Outcome { case ignored, cancelled, finished }

    var clientID: String {
        didSet { services.defaults.set(clientID, forKey: "clientID") }
    }
    private(set) var hasExtraAccess: Bool {
        didSet { services.defaults.set(hasExtraAccess, forKey: "hasExtraAccess") }
    }
    private(set) var canEditPlaylists: Bool {
        didSet { services.defaults.set(canEditPlaylists, forKey: "canEditPlaylists") }
    }

    private let services: AccountServices
    private let log = Logger(subsystem: Identifiers.hostApp, category: "account")
    private var attempt: (verifier: String, state: String)?
    private var access: (token: String, expires: Date)?
    /// Kept in memory, because reading the keychain can make macOS ask the user.
    private var refreshToken: String?
    /// Whether this run of the app has put `refreshToken` in the keychain.
    private var refreshTokenIsSaved = false
    /// Shared by everything that needs access at once, so macOS asks only once.
    private var renewal: Task<String, Error>?
    /// Counts logins and disconnects, so a slow refresh of an older login cannot
    /// replace a newer one or bring back a removed one.
    private var loginCount = 0
    /// Set once the user refuses, so that macOS does not ask again on every song.
    private var keychainWasRefused = false

    init(_ services: AccountServices) {
        self.services = services
        clientID = services.defaults.string(forKey: "clientID") ?? ""
        hasExtraAccess = services.defaults.bool(forKey: "hasExtraAccess")
        canEditPlaylists = services.defaults.bool(forKey: "canEditPlaylists")
    }

    /// Spotify client IDs are 32 hexadecimal characters.
    var clientIDIsValid: Bool { clientID.wholeMatch(of: /[0-9a-fA-F]{32}/) != nil }

    // MARK: Logging in and out

    /// The page to open in the browser.
    func begin() -> URL {
        let attempt = (verifier: SpotifyAPI.randomString(), state: SpotifyAPI.randomString())
        self.attempt = attempt
        return SpotifyAPI.authorizeURL(clientID: clientID, verifier: attempt.verifier, state: attempt.state)
    }

    /// Handles `spotifywidget://callback?code=…&state=…` from the browser.
    func finish(with url: URL) async throws -> Outcome {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func value(_ name: String) -> String? { items.first { $0.name == name }?.value }
        // The state must match the login we started, or someone else sent this.
        guard let attempt, value("state") == attempt.state else { return .ignored }
        self.attempt = nil
        guard let code = value("code") else { return .cancelled }
        let tokens = try await services.api.tokens(clientID: clientID, code: code, verifier: attempt.verifier)
        loginCount += 1
        keychainWasRefused = false
        await keep(tokens)
        return .finished
    }

    func forget() {
        services.tokens.delete()
        access = nil
        refreshToken = nil
        loginCount += 1
        hasExtraAccess = false
        canEditPlaylists = false
    }

    // MARK: Access

    func accessToken() async throws -> String {
        if let access, access.expires > .now { return access.token }
        if let renewal { return try await renewal.value }
        let task = Task { try await renewAccess() }
        renewal = task
        defer { renewal = nil }
        return try await task.value
    }

    private func renewAccess() async throws -> String {
        if keychainWasRefused { throw SpotifyAPI.Failure.keychainRefused }
        let login = loginCount
        do {
            let known = if let refreshToken { refreshToken } else { try await savedRefreshToken() }
            let tokens = try await services.api.tokens(clientID: clientID, refreshToken: known)
            guard login == loginCount else { throw SpotifyAPI.Failure.loginExpired }
            await keep(tokens)
            return tokens.accessToken
        } catch {
            // The user may have logged in again while this waited for an answer.
            if login != loginCount, let access { return access.token }
            throw error
        }
    }

    private func savedRefreshToken() async throws -> String {
        let login = loginCount
        let store = services.tokens
        // Off the main thread: the keychain may stop to ask the user.
        switch await Task.detached(operation: { store.load() }).value {
        case .token(let token):
            // Saved again after its first use, so that this version owns the item.
            if login == loginCount { (refreshToken, refreshTokenIsSaved) = (token, false) }
            return token
        case .missing: throw SpotifyAPI.Failure.loginExpired
        case .refused:
            keychainWasRefused = login == loginCount
            throw SpotifyAPI.Failure.keychainRefused
        }
    }

    /// Spotify may replace the refresh token on every use, so always keep the newest.
    private func keep(_ tokens: SpotifyAPI.Tokens) async {
        access = (tokens.accessToken, .now.addingTimeInterval(tokens.expiresIn - 60))
        if let scope = tokens.scope {
            let granted = Set(scope.split(separator: " ").map(String.init))
            hasExtraAccess = granted.isSuperset(of: SpotifyAPI.extraScopes)
            canEditPlaylists = granted.isSuperset(of: SpotifyAPI.playlistScopes)
        }
        if let newest = tokens.refreshToken, newest != refreshToken { (refreshToken, refreshTokenIsSaved) = (newest, false) }
        guard let refreshToken, !refreshTokenIsSaved else { return }
        let store = services.tokens
        let saved = await Task.detached { store.save(refreshToken) }.value
        if saved { log.notice("Saved the login to the keychain") } else { log.error("Could not save the login to the keychain") }
        // Spotify may have sent a newer one meanwhile.
        if self.refreshToken == refreshToken { refreshTokenIsSaved = saved }
    }
}
