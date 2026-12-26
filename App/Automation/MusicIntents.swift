import AppIntents

// Actions for the Shortcuts app, Siri and Spotlight. They run inside the menu
// bar app, which macOS starts in the background when needed.

enum IntentFailure: Error, CustomLocalizedStringResourceConvertible {
    case notReady

    var localizedStringResource: LocalizedStringResource { "The app is still starting. Try again in a moment." }
}

@MainActor
private func app() throws -> AppDelegate {
    guard let delegate = AppDelegate.shared else { throw IntentFailure.notReady }
    return delegate
}

struct PlayMusicIntent: AppIntent {
    static let title: LocalizedStringResource = "Play Album or Playlist"
    static let description = IntentDescription("Plays one of your saved albums or playlists in Spotify.")

    @Parameter(title: "Music") var music: MusicEntity

    static var parameterSummary: some ParameterSummary { Summary("Play \(\.$music)") }

    @MainActor func perform() async throws -> some IntentResult {
        try app().bridge.playItem(music.id)
        return .result()
    }
}

struct PlayPauseIntent: AppIntent {
    static let title: LocalizedStringResource = "Play or Pause"
    @MainActor func perform() async throws -> some IntentResult {
        try app().bridge.perform(.playPause)
        return .result()
    }
}

struct NextSongIntent: AppIntent {
    static let title: LocalizedStringResource = "Next Song"
    @MainActor func perform() async throws -> some IntentResult {
        try app().bridge.perform(.next)
        return .result()
    }
}

struct LikeSongIntent: AppIntent {
    static let title: LocalizedStringResource = "Like or Unlike Song"
    @MainActor func perform() async throws -> some IntentResult {
        try app().bridge.perform(.like)
        return .result()
    }
}

struct SleepTimerIntent: AppIntent {
    static let title: LocalizedStringResource = "Set Sleep Timer"
    static let description = IntentDescription("Pauses the music after the given time.")

    @Parameter(title: "Minutes", default: 30, inclusiveRange: (1, 480)) var minutes: Int

    static var parameterSummary: some ParameterSummary { Summary("Pause the music in \(\.$minutes) minutes") }

    @MainActor func perform() async throws -> some IntentResult {
        try app().sleepTimer.start(minutes: minutes)
        return .result()
    }
}

struct MusicShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: PlayMusicIntent(),
            phrases: ["Play \(\.$music) with \(.applicationName)", "Play music with \(.applicationName)"],
            shortTitle: "Play Music", systemImageName: "play.circle")
        AppShortcut(
            intent: PlayPauseIntent(), phrases: ["Play or pause \(.applicationName)"], shortTitle: "Play or Pause",
            systemImageName: "playpause")
        AppShortcut(
            intent: NextSongIntent(), phrases: ["Next song with \(.applicationName)"], shortTitle: "Next Song",
            systemImageName: "forward.end")
        AppShortcut(
            intent: LikeSongIntent(), phrases: ["Like this song with \(.applicationName)"], shortTitle: "Like Song",
            systemImageName: "heart")
        AppShortcut(
            intent: SleepTimerIntent(), phrases: ["Set a \(.applicationName) sleep timer"], shortTitle: "Sleep Timer",
            systemImageName: "moon.zzz")
    }
}
