import AppIntents
import SwiftUI
import WidgetKit

struct RadioWidget: Widget {
    var body: some WidgetConfiguration {
        designWidget(
            .radio, RadioIntent.self, kind: "RadioWidget",
            description: "Tune in to your playlists. The needle stands at the one playing.")
    }
}

struct RadioIntent: DesignIntent {
    static let title: LocalizedStringResource = "Choose Design"
    @Parameter(title: "Design", default: .radio) var design: Design
    @Parameter(title: "Colours", default: .match) var colour: ColourMode
    @Parameter(title: "Favourites") var pinned: [MusicEntity]?
}

/// Playlists as stations on a lit dial. The needle stands at the one playing.
struct RadioView: View {
    let entry: Entry
    let family: WidgetFamily
    private let ink = Color(red: 0.2, green: 0.12, blue: 0.05)
    private let lit = LinearGradient(
        colors: [Color(red: 1, green: 0.9, blue: 0.64), Color(red: 0.98, green: 0.76, blue: 0.42)], startPoint: .top,
        endPoint: .bottom)

    var body: some View {
        CollectionGate(entry: entry, items: entry.collections?.playlists) { stations in
            let tuned = entry.isStopped ? nil : stations.firstIndex { $0.uri == entry.details?.contextURI }
            switch family {
            case .systemSmall: small(stations, tuned)
            case .systemLarge:
                VStack(spacing: 12) {
                    grille
                    dial(stations, tuned, height: 104)
                    HStack(spacing: 0) {
                        ControlsView(entry: entry, size: 40)
                        Spacer(minLength: 0)
                        ExtrasView(entry: entry, parts: [.shuffle, .volume, .like], size: 30)
                    }
                }
                .padding(16)
            default:
                VStack(spacing: 8) {
                    dial(stations, tuned, height: 90)
                    HStack(spacing: 8) {
                        TrackText(entry: entry, titleSize: 13, titleLines: 1)
                        Spacer(minLength: 0)
                        ControlsView(entry: entry, size: 32, spacing: 0)
                    }
                }
                .padding(14)
            }
        }
    }

    private var grille: some View {
        ZStack {
            VStack(spacing: 5) {
                ForEach(0..<15, id: \.self) { _ in Capsule().fill(entry.palette.inkColor.opacity(0.16)).frame(height: 4) }
            }
            HStack(spacing: 14) {
                CoverImage(image: entry.artwork).frame(width: 104, height: 104).clipShape(RoundedRectangle(cornerRadius: 8))
                TrackText(entry: entry, titleSize: 18)
                Spacer(minLength: 0)
            }
            .padding(12)
            .background(entry.palette.baseColor.opacity(0.88), in: RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal, 12)
        }
        .frame(maxHeight: .infinity)
    }

    private func dial(_ stations: [Library.Item], _ tuned: Int?, height: CGFloat) -> some View {
        GeometryReader { area in
            let shown = fitting(stations, in: area.size.width)
            let step = area.size.width / CGFloat(shown.count)
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    // Small marks along the scale, with a tall one at each station.
                    for mark in 1..<(shown.count * 10) {
                        let x = step * CGFloat(mark) / 10
                        let isStation = mark % 10 == 5
                        let length: CGFloat = isStation ? 14 : 8
                        context.fill(
                            Path(CGRect(x: x, y: size.height - length - 7, width: 1, height: length)),
                            with: .color(ink.opacity(isStation ? 0.9 : 0.5)))
                    }
                }
                HStack(spacing: 0) {
                    ForEach(Array(shown.enumerated()), id: \.element.id) { index, station in
                        AlbumButton(album: station) {
                            Text(station.title).font(.system(size: 11, weight: index == tuned ? .heavy : .semibold)).lineLimit(
                                height > 100 ? 4 : 3
                            )
                            .multilineTextAlignment(.center).foregroundStyle(ink)
                            .padding(.bottom, 24).padding(.top, 5).padding(.horizontal, 5)
                            .frame(width: step, height: area.size.height).contentShape(Rectangle())
                        }
                    }
                }
                if let tuned, tuned < shown.count {
                    Rectangle().fill(Color(red: 0.85, green: 0.12, blue: 0.1)).frame(width: 2.5)
                        .frame(height: 28).shadow(color: .black.opacity(0.4), radius: 1, x: 1)
                        .offset(x: step * (CGFloat(tuned) + 0.5) - 1.2, y: area.size.height - 30)
                }
            }
        }
        .frame(height: height)
        .background(lit)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(.black.opacity(0.45), lineWidth: 2) }
    }

    /// Up to five stations, fewer if a long word would be broken in two.
    private func fitting(_ stations: [Library.Item], in width: CGFloat) -> [Library.Item] {
        let font = NSFont.systemFont(ofSize: 11, weight: .heavy)
        for count in [5, 4] where stations.count >= count {
            let words = stations.prefix(count).flatMap { $0.title.split(separator: " ") }
            let widest = words.map { (String($0) as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
            if widest <= width / CGFloat(count) - 10 { return Array(stations.prefix(count)) }
        }
        return Array(stations.prefix(3))
    }

    /// A drum dial: stations above one another, the needle beside them.
    private func small(_ stations: [Library.Item], _ tuned: Int?) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(stations.prefix(4).enumerated()), id: \.element.id) { index, station in
                AlbumButton(album: station) {
                    HStack(spacing: 6) {
                        Rectangle().fill(index == tuned ? Color(red: 0.85, green: 0.12, blue: 0.1) : ink.opacity(0.6)).frame(
                            width: index == tuned ? 18 : 10, height: index == tuned ? 3 : 1
                        )
                        .frame(width: 18, alignment: .leading)
                        Text(station.title).font(.system(size: 12, weight: index == tuned ? .heavy : .semibold)).foregroundStyle(
                            ink
                        ).lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .frame(maxHeight: .infinity).contentShape(Rectangle())
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(lit)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .padding(11)
    }
}
