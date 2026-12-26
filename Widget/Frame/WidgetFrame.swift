import SwiftUI
import WidgetKit

/// What every design shares: the helper-app check, the background, and the
/// picture version for a dimmed desktop.
struct WidgetFrame: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: Entry

    var body: some View {
        Group {
            if !entry.hostIsRunning {
                MessageView(title: "Recordsill is not running", detail: "Click to start it").foregroundStyle(.white)
            } else {
                Group {
                    if renderingMode == .accented, let snapshot = entry.snapshot {
                        dimmed(snapshot)
                    } else {
                        DesignView(design: entry.design, family: family, entry: entry)
                    }
                }
                .modifier(Entrance(design: entry.design, song: entry.state.trackID))
            }
        }
        .widgetURL(URL(string: "spotifywidget://open"))
        .containerBackground(for: .widget) {
            entry.hostIsRunning ? entry.design.background(entry.palette) : Palette.neutral.baseColor
        }
    }

    private func dimmed(_ snapshot: NSImage) -> some View {
        Image(nsImage: snapshot).resizable().widgetAccentedRenderingMode(.fullColor)
            .accessibilityHidden(true)
            .overlay {
                // The real design again, see-through, so its buttons still work.
                DesignView(design: entry.design, family: family, entry: entry)
                    .environment(\.progressDrawing, .space)
                    .opacity(0.02)
                    .overlayPreferenceValue(ProgressBarBounds.self) { anchors in
                        GeometryReader { area in
                            if entry.state.playingInterval != nil {
                                ForEach(anchors.indices, id: \.self) { index in
                                    let frame = area[anchors[index]]
                                    ProgressBar(entry: entry, color: .white)
                                        .frame(width: frame.width, height: frame.height)
                                        .offset(x: frame.minX, y: frame.minY)
                                }
                            }
                        }
                    }
                    .overlayPreferenceValue(ClockBounds.self) { place in
                        GeometryReader { area in
                            if let place {
                                let frame = area[place.bounds]
                                LiveTime(size: place.size).foregroundStyle(.white)
                                    .frame(width: frame.width, height: frame.height, alignment: .leading)
                                    .offset(x: frame.minX, y: frame.minY)
                            }
                        }
                    }
            }
    }
}
