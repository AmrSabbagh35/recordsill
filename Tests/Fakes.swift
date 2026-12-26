import Foundation
import Testing

/// Answers requests in Spotify's place and remembers them.
final class FakeSpotify: @unchecked Sendable {
    struct Answer {
        var code = 200
        var body = "{}"
    }

    private let lock = NSLock()
    private var answers: [String: Answer] = [:]
    private var seen: [String] = []
    /// Runs before a request is answered, to let something happen meanwhile.
    var before: [String: @Sendable () async -> Void] = [:]

    /// Paths of all requests so far, such as "GET me/albums".
    var requests: [String] { lock.withLock { seen } }
    func count(_ request: String) -> Int { requests.count { $0 == request } }

    func answer(_ request: String, code: Int = 200, _ body: String) {
        lock.withLock { answers[request] = Answer(code: code, body: body) }
    }

    /// `expiresIn` counts a minute less, so 60 has run out at once.
    func answerTokens(
        refreshToken: String? = nil, expiresIn: Int = 3600, scopes: [String] = SpotifyAPI.extraScopes + SpotifyAPI.playlistScopes
    ) {
        let refresh = refreshToken.map { #","refresh_token":"\#($0)""# } ?? ""
        answer(
            "POST token",
            #"{"access_token":"access","expires_in":\#(expiresIn),"scope":"\#(scopes.joined(separator: " "))"\#(refresh)}"#)
    }

    func respond(to request: URLRequest) async throws -> (Data, URLResponse) {
        let url = request.url!
        let path = url.path().replacingOccurrences(of: "/v1/", with: "").replacingOccurrences(of: "/api/token", with: "token")
        let name = "\(request.httpMethod ?? "GET") \(path)"
        await before[name]?()
        let answer = lock.withLock {
            seen.append(name)
            return answers[name] ?? Answer(code: 404, body: #"{"error":{"message":"No answer for \#(name)"}}"#)
        }
        return (Data(answer.body.utf8), HTTPURLResponse(url: url, statusCode: answer.code, httpVersion: nil, headerFields: nil)!)
    }
}

/// A keychain that can refuse, and counts how often it was opened.
final class FakeKeychain: TokenStore, @unchecked Sendable {
    private let lock = NSLock()
    private var item: SavedToken
    private var counts = (loads: 0, saves: 0)

    init(_ item: SavedToken = .token("saved")) { self.item = item }

    var content: SavedToken { lock.withLock { item } }
    var loads: Int { lock.withLock { counts.loads } }
    var saves: Int { lock.withLock { counts.saves } }

    func load() -> SavedToken {
        lock.withLock {
            counts.loads += 1
            return item
        }
    }

    func save(_ token: String) -> Bool {
        lock.withLock {
            counts.saves += 1
            item = .token(token)
        }
        return true
    }

    func delete() { lock.withLock { item = .missing } }
}

/// An account in a folder and settings of its own, far from the real ones.
@MainActor
final class TestWorld {
    let spotify = FakeSpotify()
    let keychain: FakeKeychain
    let store = SharedStore(directory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
    let defaults: UserDefaults
    private let suite = "recordsill-tests-\(UUID().uuidString)"
    private(set) var widgetReloads = 0

    init(keychain item: SavedToken = .token("saved")) {
        keychain = FakeKeychain(item)
        defaults = UserDefaults(suiteName: suite)!
        defaults.set(String(repeating: "a", count: 32), forKey: "clientID")
        spotify.answerTokens()
    }

    isolated deinit {
        defaults.removePersistentDomain(forName: suite)
        try? FileManager.default.removeItem(at: store.directory)
    }

    var services: AccountServices {
        AccountServices(
            api: SpotifyAPI { [spotify] in try await spotify.respond(to: $0) },
            tokens: keychain,
            store: store,
            defaults: defaults,
            artwork: { ArtworkCache.Artwork(file: "\($0.lastPathComponent).jpg", palette: nil) },
            reloadWidgets: { [weak self] in self?.widgetReloads += 1 },
            reloadControls: {})
    }

    /// An account that was connected when the app last ran.
    func connectedAccount() throws -> SpotifyAccount {
        try store.saveLibrary(Library(albums: [], tracks: []))
        return SpotifyAccount(services)
    }
}

/// Waits for something another task is about to do.
@MainActor
func eventually(_ what: Comment, _ condition: () -> Bool, at location: SourceLocation = #_sourceLocation) async {
    for _ in 0..<300 {
        if condition() { return }
        try? await Task.sleep(for: .milliseconds(10))
    }
    Issue.record(what, sourceLocation: location)
}
