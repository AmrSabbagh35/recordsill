# Connect your Spotify library

Spotify only shares your library with registered apps, and lets a personal app
serve just a few people. So everyone who uses Recordsill registers their own. It
costs nothing beyond the Spotify Premium account Spotify asks of its owner.

## 1. Register an app with Spotify

1. Sign in at [developer.spotify.com/dashboard](https://developer.spotify.com/dashboard)
   with your normal Spotify account.
2. Choose **Create app**.
3. Give it any name and description, for example "My widgets".
4. Under **Redirect URIs**, add exactly this, then click **Add**:

   ```text
   spotifywidget://callback
   ```

5. Under the APIs you plan to use, tick **Web API**.
6. Read and accept Spotify's terms, then save.

## 2. Give Recordsill the Client ID

1. Open the new app's settings on the dashboard and copy its **Client ID**.
2. Click the music note in the menu bar, then the gear, then **Connect
   Library…**.
3. Paste the Client ID and click **Connect Spotify…**.
4. Your browser opens Spotify. Check what is being asked for and agree.
5. Back in Recordsill, the status changes to connected. If macOS asks about the
   Keychain, choose **Always Allow**.

Never paste the **client secret** anywhere. Recordsill does not need it.

## What it asks for, and why

| Permission | Used for |
| --- | --- |
| `user-library-read` | Saved albums and liked songs |
| `user-library-modify` | The like button |
| `playlist-read-private` | Playlists, Radio Dial and pinned playlists |
| `playlist-modify-private`, `playlist-modify-public` | Adding the current song to a playlist you choose |
| `user-read-recently-played` | Recently Played, Film Strip and the diary |
| `user-read-currently-playing`, `user-read-playback-state` | Up Next, and which playlist is playing |
| `user-top-read` | Top Artists |

## If something goes wrong

- **"INVALID_CLIENT: Invalid redirect URI"**: the address in the dashboard must
  match `spotifywidget://callback` exactly, with no slash at the end.
- **Spotify refused access**: the account you signed in with must own the
  developer app, or be added to it under **User Management**.
- **To stop**: choose **Disconnect** in Recordsill's settings, and remove the app
  at [spotify.com/account/apps](https://www.spotify.com/account/apps/).
