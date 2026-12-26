import Foundation

/// The AppleScript this app sends to the Spotify app, and how to read the answer.
enum SpotifyScript {
    /// Nil for commands that go to the Web API instead. Volume moves from
    /// `volume`, the last one Spotify reported.
    static func source(for command: PlaybackCommand, volume: Int?) -> String? {
        let action =
            switch command {
            case .playPause: "playpause"
            case .next: "next track"
            case .previous: "previous track"
            case .shuffle: "set shuffling to not shuffling"
            case .repeat: "set repeating to not repeating"
            case .volumeUp: "set sound volume to \(limited((volume ?? 50) + 10))"
            case .volumeDown: "set sound volume to \(limited((volume ?? 50) - 10))"
            case .like, .addToPlaylist: String?.none
            }
        return action.map(tell)
    }

    static let pause = tell("pause")

    static func seek(to seconds: Double) -> String { tell("set player position to \(Int(seconds))") }

    static func setVolume(_ volume: Int) -> String { tell("set sound volume to \(limited(volume))") }

    /// Within `context`, usually an album, so that it carries on when the song
    /// ends. Nil unless both are plain Spotify addresses, because they become
    /// part of a script and must not be able to add anything to it.
    static func play(_ uri: String, in context: String? = nil) -> String? {
        guard isAddress(uri), context.map(isAddress) ?? true else { return nil }
        return tell("play track \"\(uri)\"" + (context.map { " in context \"\($0)\"" } ?? ""))
    }

    /// Asks for everything `song(in:)` understands.
    static let readSong = tell(
        """
        if player state is playing then
            set s to "playing"
        else if player state is paused then
            set s to "paused"
        else
            return {"stopped"}
        end if
        set t to current track
        return {s, id of t, name of t, artist of t, album of t, artwork url of t, player position, duration of t, shuffling, repeating, sound volume}
        """)

    /// The song and the address of its cover. Nil if the answer is empty.
    static func song(in answer: NSAppleEventDescriptor, at date: Date = .now) -> (NowPlaying, URL?)? {
        guard answer.numberOfItems > 0 else { return nil }
        func text(_ index: Int) -> String { answer.atIndex(index)?.stringValue ?? "" }
        guard answer.numberOfItems == 11, let status = NowPlaying.Status(rawValue: text(1)) else { return (.stopped, nil) }
        var song = NowPlaying(status: status, trackID: text(2), title: text(3), artist: text(4), album: text(5))
        song.position = answer.atIndex(7)?.doubleValue
        // Spotify's dictionary says seconds, but it reports milliseconds.
        song.duration = answer.atIndex(8).map { $0.doubleValue / 1000 }
        song.asOf = date
        song.isShuffling = answer.atIndex(9)?.booleanValue
        song.isRepeating = answer.atIndex(10)?.booleanValue
        song.volume = answer.atIndex(11).map { Int($0.int32Value) }
        return (song, URL(string: text(6)))
    }

    /// A block, not a one-line tell, so that names such as "shuffling" are read
    /// from Spotify.
    private static func tell(_ action: String) -> String {
        "tell application id \"\(Identifiers.spotify)\"\n\(action)\nend tell"
    }

    private static func isAddress(_ uri: String) -> Bool {
        uri.wholeMatch(of: /spotify:(track|album|playlist|artist):[A-Za-z0-9]+/) != nil
    }

    private static func limited(_ volume: Int) -> Int { min(max(volume, 0), 100) }
}
