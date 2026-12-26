# How it works

Recordsill is two programs that share one folder.

```mermaid
flowchart LR
    Spotify[Spotify app] -- "song changed" --> App[Menu bar app]
    App -- "play, pause, skip" --> Spotify
    API[Spotify Web API] -- "library, likes, queue" --> App
    App -- "writes JSON and covers" --> Folder[(Shared folder)]
    Folder -- "reads" --> Widget[Widgets]
    Widget -- "button pressed" --> App
```

**The menu bar app** (`App/`) hears about every song change through the
notification Spotify's Mac app sends, and controls it with AppleScript. It loads
the library from the Web API, saves everything as JSON and image files, and
tells macOS to redraw the widgets.

**The widgets** (`Widget/`) are a sandboxed extension. They read the folder, draw,
and send button presses back as distributed notifications. They never use the
network.

`Shared/` holds the data types both sides use.

## Where to look

| To change | Look in |
| --- | --- |
| Reading and controlling Spotify | `App/Spotify/SpotifyBridge.swift`, and the scripts it sends in `SpotifyScript.swift` |
| Web API calls | `App/Spotify/API/` |
| Logging in and the keychain | `App/Account/SpotifyLogin.swift`, `Keychain.swift` |
| What a sync loads and saves | `App/Account/LibraryLoader.swift` |
| Likes, the queue and adding to playlists | `App/Account/CurrentSong.swift` |
| Colours taken from covers | `App/Artwork/PaletteExtraction.swift` |
| The player and its effects | `App/Player/` |
| Settings and shortcuts | `App/Settings/` |
| The files both programs share | `Shared/SharedStore.swift`, `Shared/Models/` |
| One design: its gallery entry, menu and drawing | its file in `Widget/Designs/` |
| The list of designs | `Widget/Frame/Design.swift` |
| Light, dark and fixed colours | `Widget/Frame/ColourMode.swift` |
| Animation when the song changes | `Widget/Frame/Entrance.swift` |
| What a widget loads, and when it redraws | `Widget/Timeline/` |
| Parts several designs use | `Widget/Components/` |

`SpotifyAccount` ties the account together. Everything it needs from outside
comes in through `AccountServices`, so the tests can stand in for Spotify, the
keychain and macOS.

## Good to know

- **Widgets are still pictures.** macOS animates them only at the moment their
  content changes. Constant motion is possible only in the menu bar player.
- **Dimmed widgets.** When another app is in front, macOS draws widgets in one
  tint. Recordsill shows a finished picture of the design then, because pictures
  keep their colours.
- **A widget's `kind` must never change.** macOS would remove every placed copy.
  The same goes for the bundle identifiers, which is why they still say
  `spotifywidget`, the project's first name.
- **macOS remembers the widget list per build number**, so `scripts/install.sh`
  and `scripts/package.sh` give every build a new one.
- **Widgets have little memory.** Designs with many covers load small copies.
