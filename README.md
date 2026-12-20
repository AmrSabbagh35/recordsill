# Spotify Widget

Desktop widgets and a menu bar player for the Spotify Mac app. For personal use;
see [docs/sharing.md](docs/sharing.md) before giving it to anyone else.

## Build and install

Needs Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
./scripts/install.sh
```

Playback works at once, after macOS asks to let the app control Spotify. Albums,
playlists and likes need a Spotify developer app: add `spotifywidget://callback`
as a redirect URI, then paste its Client ID in the app's settings.

## How it fits together

- `App/` is the menu bar app. It follows Spotify through its notifications and
  AppleScript, loads account data from the Web API, and saves both to
  `~/Library/Application Support/SpotifyWidget`.
- `Widget/` is the sandboxed extension. It reads that folder, draws, and sends
  button presses back to the app as distributed notifications.
- `Shared/` holds the data types both use.

To add a design, write its view, then add it to `Design`, `Widgets.swift` and
`WidgetBundle.swift`.
