# Before sharing this app

The app is built for personal use on one Mac. Passing it to others needs the
changes below. Rules checked in December 2026; read the linked pages again
before acting on them.

## Rules from Spotify

- **Name.** An app may not have "Spotify" in its name, start with "Spot", or
  sound similar. It may say that it works *for Spotify*.
- **Icon.** No Spotify green, circle-and-waves mark or lookalike.
- **Cover art.** Covers may not be cropped, drawn over or covered by controls.
  That rules out most designs here: Cover, Poster, Turntable, CD Case, Boombox,
  Record Spines and the menu bar player. Album Shelf, Click Wheel and Playlists
  come closest, as they show whole covers.
- **Attribution.** Covers and song details must appear with the Spotify logo
  and link back to Spotify.
- **Users.** A personal app allows five added users, each entered by hand in the
  developer dashboard, and its owner needs Premium.

Sources: [design guidelines](https://developer.spotify.com/documentation/design),
[developer policy](https://developer.spotify.com/policy),
[access tiers](https://developer.spotify.com/personal/documentation/web-api/concepts/access-tiers).

## Needed from Apple

1. A paid Apple Developer Program membership.
2. A Developer ID certificate instead of ad-hoc signing, with the hardened
   runtime on and the `com.apple.security.automation.apple-events` entitlement.
3. An App Group in place of the widget's temporary file exception.
4. Notarization, so the app opens on other Macs without a warning.

## Changes in this repository

- `project.yml`: app name, bundle identifiers, URL scheme, signing.
- `Shared/NowPlaying.swift`: the shared folder becomes the App Group container.
- New bundle identifiers mean placed widgets have to be added again.
- Each user needs the developer's Client ID built in, rather than typing one.

Neutral name ideas: *Sleeve Notes*, *B-Side*, *Needle Drop*. None has been
checked for trademarks or App Store conflicts.
