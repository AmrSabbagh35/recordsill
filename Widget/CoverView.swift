import SwiftUI

/// The cover runs off the edges and fades into its own colour.
struct CoverView: View {
    let entry: Entry

    var body: some View {
        HStack(spacing: 0) {
            CoverImage(image: entry.artwork, placeholderSize: 34)
                .frame(width: 172)
                .mask(LinearGradient(stops: [.init(color: .black, location: 0.62), .init(color: .clear, location: 1)],
                                     startPoint: .leading, endPoint: .trailing))
            VStack(alignment: .leading, spacing: 0) {
                TrackText(entry: entry)
                Spacer(minLength: 6)
                ProgressBar(entry: entry, color: entry.palette.accentColor).padding(.bottom, 8)
                ControlsView(entry: entry).frame(maxWidth: .infinity)
            }
            .padding(.vertical, 16)
            .padding(.leading, 4)
            .padding(.trailing, 18)
        }
        .foregroundStyle(.white)
    }
}

struct SmallCoverView: View {
    let entry: Entry

    var body: some View {
        FadedCover(entry: entry, clearUntil: 0.35, solidFrom: 0.8)
            .overlay(alignment: .bottom) {
                HStack(alignment: .bottom, spacing: 6) {
                    TrackText(entry: entry, titleSize: 14, titleLines: entry.state.title.withoutCredits.linesInSmallWidget)
                    Spacer(minLength: 0)
                    PlayButton(entry: entry, size: 32, fill: entry.palette.accentColor, foreground: entry.palette.onAccent)
                }
                .padding(13)
            }
            .foregroundStyle(.white)
    }
}

struct LargeCoverView: View {
    let entry: Entry

    var body: some View {
        FadedCover(entry: entry, clearUntil: 0.45, solidFrom: 0.78)
            .overlay(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .bottom, spacing: 12) {
                        TrackText(entry: entry, titleSize: 22)
                        Spacer(minLength: 0)
                        ControlsView(entry: entry, size: 42, spacing: 2)
                    }
                    ProgressBar(entry: entry, color: entry.palette.accentColor)
                }
                .padding(20)
            }
            .foregroundStyle(.white)
    }
}

private struct FadedCover: View {
    let entry: Entry
    let clearUntil: Double
    let solidFrom: Double

    var body: some View {
        let base = entry.palette.baseColor
        CoverImage(image: entry.artwork, placeholderSize: 40)
            .overlay {
                LinearGradient(stops: [.init(color: base.opacity(0), location: clearUntil),
                                       .init(color: base.opacity(0.85), location: (clearUntil + solidFrom) / 2 + 0.06),
                                       .init(color: base, location: solidFrom)],
                               startPoint: .top, endPoint: .bottom)
            }
    }
}
