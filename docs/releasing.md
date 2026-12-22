# Releasing a version

1. Move the notes under **Unreleased** in `CHANGELOG.md` to a new heading, such
   as `## 0.2.0`.
2. Set the same number as `MARKETING_VERSION` in `project.yml`, and commit.
3. Tag the commit and push the tag:

   ```bash
   git tag v0.2.0 && git push origin v0.2.0
   ```

GitHub then runs the tests, builds the app for Apple silicon and Intel, checks
that the tag, the changelog and the app agree on the number, and publishes
`Recordsill.zip` with its checksum and a signed record of where it was built. The
steps are in `.github/workflows/release.yml`.

To make the same file on your Mac, run `./scripts/package.sh`. It ends up in
`build/`.

## Signing

Releases are signed ad hoc, meaning without an Apple certificate, so macOS warns
people before the first start. Removing that warning needs:

1. A paid Apple Developer Program membership.
2. A Developer ID certificate, the hardened runtime, and the
   `com.apple.security.automation.apple-events` entitlement.
3. An App Group in place of the widget's temporary file exception.
4. Notarization as a step in the release workflow, with the credentials kept as
   GitHub secrets.

## Spotify's rules

Checked in December 2026; read the pages again before relying on this.

- **Name.** An app may not have "Spotify" in its name, start with "Spot" or sound
  similar. It may say that it works with Spotify.
- **Icon.** No Spotify green, circle-and-waves mark or lookalike.
- **Cover art.** Covers may not be cropped, drawn over or covered by controls.
  Most designs here do that. Album Shelf, Click Wheel and Playlists come closest
  to the rules, as they show whole covers.
- **Attribution.** Covers and song details must appear with the Spotify logo and
  link back to Spotify. Recordsill does not do this yet.
- **Users.** A personal developer app allows only a few people, each added by
  hand. That is why everyone registers their own.

Sources: [design guidelines](https://developer.spotify.com/documentation/design),
[developer policy](https://developer.spotify.com/policy).
