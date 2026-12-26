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

Format the code before you commit. GitHub checks it, with the formatter that comes
with Xcode:

```bash
./scripts/format.sh
```

## Add a design

1. Copy a file in `Widget/Designs/`. `MinimalWidget.swift` is a short example. It
   holds the design's widget, its Edit Widget menu and its view, for small, medium
   and large. Extra large then works by itself. Pick the `kind` with care: it can
   never change.
2. Add a case and a name to `Design` in `Widget/Frame/Design.swift`. The compiler
   then asks for its line in `DesignView.swift`.
3. List the widget in `Widget/WidgetBundle.swift`.
4. If it shows covers from the library, name them in `items(shownBy:)` in
   `Widget/Timeline/EntryLoader.swift`.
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
