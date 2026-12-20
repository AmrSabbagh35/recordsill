import SwiftUI
import WidgetKit

@main
struct SpotifyWidgetBundle: WidgetBundle {
    var body: some Widget {
        TracksWidget()
        ShelfWidget()
        CoverWidget()
        TurntableWidget()
        CassetteWidget()
        PosterWidget()
        SpinesWidget()
        OriginalWidget()
    }
}
