# Security

Please report a security problem privately, through
[Report a vulnerability](https://github.com/AmrSabbagh35/recordsill/security/advisories/new),
and not in a public issue.

Only the latest release gets fixes. The parts that matter most are the Spotify
login (`App/SpotifyAPI.swift`, `App/SpotifyAccount.swift`), the Keychain
(`App/Keychain.swift`) and the widget's sandbox (`project.yml`).
