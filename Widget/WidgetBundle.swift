import SwiftUI
import WidgetKit

// A bundle holds at most ten widgets, so this one is made of several.
@main
struct RecordsillWidgetBundle: WidgetBundle {
    var body: some Widget {
        PlayerWidgets().body
        GadgetWidgets().body
        LibraryWidgets().body
        ControlWidgets().body
    }
}

private struct PlayerWidgets: WidgetBundle {
    var body: some Widget {
        TracksWidget()
        CoverWidget()
        PosterWidget()
        NewspaperWidget()
        TicketWidget()
        ClockWidget()
        MinimalWidget()
        OriginalWidget()
    }
}

private struct GadgetWidgets: WidgetBundle {
    var body: some Widget {
        TurntableWidget()
        CassetteWidget()
        CDWidget()
        ClickWheelWidget()
        BoomboxWidget()
        JukeboxWidget()
        RadioWidget()
    }
}

private struct LibraryWidgets: WidgetBundle {
    var body: some Widget {
        ShelfWidget()
        SpinesWidget()
        MosaicWidget()
        PlaylistsWidget()
        RecentWidget()
        FilmWidget()
        QueueWidget()
        StatsWidget()
        DiaryWidget()
    }
}

private struct ControlWidgets: WidgetBundle {
    var body: some Widget {
        PlayPauseControl()
        NextControl()
        PreviousControl()
        LikeControl()
        ShuffleControl()
    }
}
