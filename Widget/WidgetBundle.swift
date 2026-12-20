import SwiftUI
import WidgetKit

// A bundle holds at most ten widgets, so it is split in two.
@main
struct SpotifyWidgetBundle: WidgetBundle {
    var body: some Widget {
        PlayerWidgets().body
        MoreWidgets().body
    }
}

private struct PlayerWidgets: WidgetBundle {
    var body: some Widget {
        TracksWidget()
        ShelfWidget()
        CoverWidget()
        TurntableWidget()
        CassetteWidget()
        PosterWidget()
        SpinesWidget()
        TicketWidget()
    }
}

private struct MoreWidgets: WidgetBundle {
    var body: some Widget {
        ClickWheelWidget()
        BoomboxWidget()
        CDWidget()
        PlaylistsWidget()
        RecentWidget()
        QueueWidget()
        StatsWidget()
        OriginalWidget()
    }
}
