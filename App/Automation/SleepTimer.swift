import Foundation

/// Pauses the music after a while, or when the current song ends.
@MainActor @Observable
final class SleepTimer {
    enum Mode: Equatable {
        case off
        case until(Date)
        case endOfSong
    }

    private(set) var mode = Mode.off
    private var task: Task<Void, Never>?
    private var state = NowPlaying.stopped
    private var songAtStart = ""
    var onFire: (() -> Void)?

    func start(minutes: Int) { set(.until(.now.addingTimeInterval(Double(minutes) * 60))) }

    func startUntilEndOfSong() {
        songAtStart = state.trackID
        set(.endOfSong)
    }

    func cancel() { set(.off) }

    /// Seeking, pausing or skipping moves the end of the song.
    func changed(to state: NowPlaying) {
        self.state = state
        guard mode == .endOfSong else { return }
        // Skipping ahead means the user still wants this song to be the last.
        songAtStart = state.trackID
        schedule()
    }

    private func set(_ mode: Mode) {
        self.mode = mode
        schedule()
    }

    private func schedule() {
        task?.cancel()
        let deadline: Date? =
            switch mode {
            case .off: nil
            case .until(let date): date
            // Slightly early, so the next song does not start.
            case .endOfSong: state.playingInterval?.upperBound.addingTimeInterval(-0.6)
            }
        guard let deadline else { return }
        task = Task { [weak self] in
            // Wall-clock sleep, so time spent with the lid closed counts.
            try? await Task.sleep(until: .now + .seconds(max(deadline.timeIntervalSinceNow, 0)), clock: .continuous)
            guard !Task.isCancelled, let self else { return }
            mode = .off
            onFire?()
        }
    }
}
