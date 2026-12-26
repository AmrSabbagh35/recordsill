import Foundation

/// The playback snapshot the host app writes and the widget reads.
struct NowPlaying: Codable, Equatable {
    enum Status: String, Codable { case playing, paused, stopped }

    var status: Status
    var trackID = ""
    var title = ""
    var artist = ""
    var album = ""
    /// File name inside the shared folder.
    var artworkFile: String?
    /// Colours taken from the artwork.
    var palette: Palette?
    /// Seconds into the track at the moment `asOf`.
    var position: Double?
    var duration: Double?
    var asOf: Date?
    var isShuffling: Bool?
    var isRepeating: Bool?
    /// 0...100
    var volume: Int?

    static let stopped = NowPlaying(status: .stopped)

    /// When the track would have started had it played without a pause.
    private var startDate: Date? {
        guard let position, let asOf else { return nil }
        return asOf.addingTimeInterval(-position)
    }

    /// Start and expected end, available only while playing.
    var playingInterval: ClosedRange<Date>? {
        guard status == .playing, let startDate, let duration, duration > 1 else { return nil }
        return startDate...startDate.addingTimeInterval(duration)
    }

    /// How much of the track has played at `date`, in 0...1.
    func progress(at date: Date) -> Double {
        guard let position, let duration, duration > 1 else { return 0 }
        let elapsed = playingInterval.map { date.timeIntervalSince($0.lowerBound) } ?? position
        return min(max(elapsed / duration, 0), 1)
    }

    /// True when the widgets would look the same. Position moves on its own
    /// while playing, so only a jump such as a seek counts as a change.
    func looksSame(as other: NowPlaying) -> Bool {
        func withoutTime(_ state: NowPlaying) -> NowPlaying {
            var copy = state
            copy.position = nil
            copy.asOf = nil
            copy.volume = nil
            return copy
        }
        guard withoutTime(self) == withoutTime(other) else { return false }
        // Spotify often reports a volume one lower than the one it was given.
        guard abs((volume ?? 0) - (other.volume ?? 0)) < 2 else { return false }
        if status == .playing, let a = startDate, let b = other.startDate { return abs(a.timeIntervalSince(b)) < 2 }
        return abs((position ?? 0) - (other.position ?? 0)) < 2
    }
}
