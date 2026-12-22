# Contributing

Bug reports, fixes and new designs are welcome. For a larger change, please open
an issue first so nobody works in vain.

## Set up

Follow [Build it yourself](README.md#build-it-yourself). To work in Xcode:

```bash
xcodegen generate && open Recordsill.xcodeproj
```

Edit `project.yml` rather than the Xcode project, which is generated and not kept
in Git. To run the tests:

```bash
xcodebuild test -project Recordsill.xcodeproj -scheme Recordsill -destination 'platform=macOS'
```

## Add a design

1. Write its view in `Widget/`, for small, medium and large. `TicketView.swift`
   is a short example.
2. Add a case to `Design` in `Widget/Design.swift`, with its name and view. Extra
   large then works by itself.
3. Add its intent and widget in `Widget/Widgets.swift`, and list it in
   `Widget/WidgetBundle.swift`. A bundle holds ten widgets at most, so they are
   nested. Pick the `kind` with care: it can never change.
4. If it needs covers, say which in `Entry.current` in `Widget/Provider.swift`.
5. Add it to the pictures in `scripts/preview/main.swift` and run
   `./scripts/preview.sh`.

Please check that a design:

- reads well with long titles, bright covers and very dark covers;
- keeps text at 11 points or more with a contrast of at least 4.5 to 1;
- has something sensible to show when nothing is playing and when no library is
  connected.

## Please do not commit

Real album covers, your Client ID, or files from
`~/Library/Application Support/SpotifyWidget`. The sample pictures use invented
music for that reason.
