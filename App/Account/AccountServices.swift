import Foundation
import WidgetKit

/// Everything the account needs from outside, so that tests can stand in for
/// Spotify, the keychain and macOS.
struct AccountServices {
    var api = SpotifyAPI()
    var tokens: any TokenStore = Keychain()
    var store = SharedStore.standard
    var defaults = UserDefaults.standard
    var artwork: (URL) async -> ArtworkCache.Artwork? = { await ArtworkCache.artwork(for: $0, maxPixels: 360) }
    var reloadWidgets: () -> Void = { WidgetCenter.shared.reloadAllTimelines() }
    var reloadControls: () -> Void = { ControlCenter.shared.reloadAllControls() }
    /// Tells Siri and Shortcuts that there are other albums to choose from.
    var reloadShortcuts: () -> Void = {}
}
