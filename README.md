# Recordsill

Desktop widgets and a menu bar player for the Spotify app on your Mac. Pick a
turntable, a mixtape, a newspaper front page or one of 20 other designs, and
control the music from it.

![Seven Recordsill widgets: a turntable, cassette, poster, CD, click wheel, newspaper and radio dial](docs/images/hero.jpg)

*The music in these pictures is invented and the covers are drawn in code. Your
widgets show what you are really playing.*

- [Install](#install)
- [Connect your Spotify library](#connect-your-spotify-library)
- [Designs](#designs)
- [Menu bar player](#menu-bar-player)
- [Shortcuts, Control Center and Siri](#shortcuts-control-center-and-siri)
- [Privacy](#privacy)
- [Problems and fixes](#problems-and-fixes)
- [Contribute](#contribute)

## What you need

- macOS 26 or later. It has been used on macOS 27.3 with Apple silicon; the
  download also contains an Intel version, which nobody has tried yet.
- The [Spotify desktop app](https://www.spotify.com/download/mac/).
- For albums, playlists, likes and search: a free Spotify developer app of your
  own, which needs Spotify Premium. Playing, pausing and skipping work without it.

## Install

### Download

1. Get `Recordsill.zip` from the [latest release](https://github.com/AmrSabbagh35/recordsill/releases/latest),
   open it, and move **Recordsill** to your Applications folder.
2. Open it. macOS will block it, because the app is not notarized by Apple: that
   needs a paid developer account, which this project does not have.
3. If you are happy to trust it, open **System Settings › Privacy & Security**,
   scroll down to Security, and click **Open Anyway** next to Recordsill.
4. A music note appears in the menu bar. Click it, choose **Allow Spotify
   Control…**, and agree when macOS asks.

Would you rather not trust a download? Build it yourself, below. You can also
check that a download was built by GitHub from this source code:

```bash
gh attestation verify Recordsill.zip --repo AmrSabbagh35/recordsill
```

### Build it yourself

You need Xcode 27 with its Metal toolchain, and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
```

```bash
xcodebuild -downloadComponent MetalToolchain
```

```bash
git clone https://github.com/AmrSabbagh35/recordsill.git && cd recordsill && ./scripts/install.sh
```

The script builds the app, puts it in Applications and opens it. Run it again to
update. No Apple account is needed.

### Add a widget

1. Right-click the desktop and choose **Edit Widgets**.
2. Search for **Recordsill** and drag a design to the desktop.
3. To change its design, colours or pinned albums, right-click the widget and
   choose **Edit Widget**.

### Uninstall

Quit Recordsill from the gear menu in its player and delete it from
Applications. To remove its data too, choose **Disconnect** in its settings
first, then delete `~/Library/Application Support/SpotifyWidget`.

## Connect your Spotify library

Without this step you get the current song and the playback buttons. With it you
also get albums, playlists, likes, search, recent albums, the queue, top artists
and the listening diary.

You register a small app with Spotify and give Recordsill its ID. It takes about
five minutes: follow the [step-by-step guide](docs/connect-spotify.md).

## Designs

Every design comes in small, medium, large and extra large. Extra large puts the
album's full track list beside it.

### For the song that is playing

![Cover, Turntable, Cassette, Poster, Concert Ticket, Click Wheel, Boombox, CD Case, Newspaper, Film Strip, Minimal and Clock](docs/images/now-playing.jpg)

### For your library

![Album Tracks, Album Shelf, Record Spines, Playlists, Recently Played, Up Next, Top Artists, Cover Mosaic, Jukebox, Radio Dial and Listening Diary](docs/images/library.jpg)

Click an album, playlist or song in these to play it.

### Sizes

![Two small widgets beside an extra large boombox with a track list](docs/images/sizes.jpg)

### Colours

![A cassette in the cover's colours, light, dark and green](docs/images/colours.jpg)

Widgets take their colours from the album cover. You can also choose light,
dark, light by day and dark at night, or one of six fixed colours.

## Menu bar player

![A cover melting into the next, a ripple, and a spinning record](docs/images/player.jpg)

Click the music note in the menu bar for a full player: seek, volume, shuffle,
repeat, like, search, the album's songs, adding to a playlist and a sleep timer.

Click the cover and it turns into a record. Its bands are the album's songs, as
wide as the songs are long, and the needle stands where the music is. The
animations stop when the player is closed, and follow the **Reduce Motion**
setting.

## Shortcuts, Control Center and Siri

These keys work in every app. Change them or turn them off in **Settings ›
Shortcuts**.

| Action | Keys |
| --- | --- |
| Play or pause | ⌃⌥⌘P |
| Next song | ⌃⌥⌘→ |
| Previous song | ⌃⌥⌘← |
| Volume up | ⌃⌥⌘↑ |
| Volume down | ⌃⌥⌘↓ |
| Like or unlike | ⌃⌥⌘L |
| Add to playlist | ⌃⌥⌘A |

Recordsill also adds buttons to Control Center, and actions to the Shortcuts app
for playing an album or playlist, skipping, liking and the sleep timer.

## Privacy

- There is no server, no analytics and no tracking. The app talks only to
  Spotify, using your own developer app.
- Your Spotify login is kept in the macOS Keychain. The app never sees your
  password, and never asks for a client secret.
- Covers, your library list and the listening diary stay on this Mac, in
  `~/Library/Application Support/SpotifyWidget`.
- The widgets run in Apple's sandbox. They can read that one folder and cannot
  use the internet.

## Problems and fixes

**The widget says "Recordsill is not running".** The menu bar app does the work,
so it has to be open. Click the widget to start it, and turn on **Open at Login**
in the player's gear menu.

**Buttons do nothing.** Open **System Settings › Privacy & Security ›
Automation** and allow Recordsill to control Spotify.

**macOS asks for a password to use the Keychain after an update.** The app has no
Apple certificate, so macOS sees each version as a new app. This is your Mac's
own prompt: enter your Mac password and choose **Allow**. It may ask twice, then
not again until the next update. Version 0.1.0 asked every hour; updating fixes
that.

**A design is missing or looks old after an update.** macOS remembers widget
lists. Close and reopen Edit Widgets; if that does not help, log out and in.

**Likes, playlists or search say access is needed.** Open **Settings › Account**
and choose **Connect Again**.

**There are no lyrics or recommendations.** Spotify does not give them to new
developer apps.

## Contribute

New designs are welcome. [CONTRIBUTING.md](CONTRIBUTING.md) explains the setup
and how to add one, and [docs/how-it-works.md](docs/how-it-works.md) explains the
code. For how versions are published, see [docs/releasing.md](docs/releasing.md).

## Not made by Spotify

Recordsill is an independent project. It is not affiliated with, endorsed by or
sponsored by Spotify AB. Spotify is a trademark of Spotify AB. Album covers and
song details belong to their owners and are not part of this repository.

Several designs crop album covers or draw over them, which
[Spotify's design guidelines](https://developer.spotify.com/documentation/design)
do not allow. Keep that in mind before you build a product on this code; see
[docs/releasing.md](docs/releasing.md#spotifys-rules).

## Licence

[MIT](LICENSE)
