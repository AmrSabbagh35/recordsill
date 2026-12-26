// Draws the pictures in docs/images. Run scripts/preview.sh.
import AppKit
import SwiftUI
import WidgetKit

@MainActor
struct Sample {
    static let names = [
        ("Slow Tide", "Harbour Lights"), ("Two Halves", "Mirror Club"), ("Undertow", "The Quiet Coast"),
        ("Rink Nights", "Neon Orchard"),
        ("Greenhouse", "Fern & Co"), ("Loose Bricks", "Static Parade"), ("Dust Road", "Marlow Dunes"),
        ("Late Windows", "Night Porter"),
        ("Three Moons", "Ada Vale"), ("Paper Boats", "Little Atlas"), ("Bright Side", "Sun Committee"), ("Steps", "Fern & Co"),
    ]
    static let songs = [
        ("First Light", 214.0), ("Slow Tide", 187), ("Salt on the Window", 241), ("Harbour Song", 203), ("Low Water", 168),
        ("Lanterns", 226), ("Drift", 312), ("Home by Seven", 195),
    ]

    let covers: [String: NSImage]
    let palettes: [Palette]
    let date = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 10, minute: 9))!

    init() {
        var covers: [String: NSImage] = [:]
        var palettes: [Palette] = []
        for index in Self.names.indices {
            let image = ImageRenderer(content: SampleCover(index: index)).cgImage!
            covers["\(index)"] = NSImage(cgImage: image, size: CGSize(width: 300, height: 300))
            palettes.append(Palette(image: image) ?? .neutral)
        }
        (self.covers, self.palettes) = (covers, palettes)
    }

    func item(_ index: Int, title: String? = nil) -> Library.Item {
        let i = index % Self.names.count
        return .init(
            uri: "album:\(index)", title: title ?? Self.names[i].0, artist: Self.names[i].1, artworkFile: "\(i)",
            palette: palettes[i])
    }

    func album(_ index: Int) -> Album {
        Album(
            uri: "album:\(index)", title: Self.names[index].0, artist: Self.names[index].1,
            tracks: Self.songs.enumerated().map { .init(uri: "song:\($0)", title: $1.0, duration: $1.1) })
    }

    func state(_ index: Int) -> NowPlaying {
        let song = (index * 3 + 1) % Self.songs.count
        return NowPlaying(
            status: .playing, trackID: "song:\(song)", title: Self.songs[song].0, artist: Self.names[index].1,
            album: Self.names[index].0,
            palette: palettes[index], position: Self.songs[song].1 * 0.42, duration: Self.songs[song].1, asOf: date,
            isShuffling: false, isRepeating: false, volume: 70)
    }

    func entry(_ design: Design, cover index: Int, colour: ColourMode = .match) -> Entry {
        let albums = Self.names.indices.map { item($0) }
        var diary = Diary()
        for day in 0..<40 where day % 6 != 4 {
            let album = item((day * 5 + 3) % 12)
            diary.days[Diary.key(for: Calendar.current.date(byAdding: .day, value: -day, to: date)!)] =
                [
                    .init(
                        uri: album.uri, title: album.title, artist: album.artist, artworkFile: album.artworkFile,
                        palette: album.palette, plays: 3 + day % 9)
                ]
        }
        let playlists = ["Morning Coffee", "Deep Work", "Sunday Drive", "Rain", "Kitchen", "Old Friends", "Run", "Late"]
            .enumerated().map { item($0 + 1, title: $1) }
        let liked = Self.songs.enumerated().map { item($0 + 2, title: $1.0) }
        let artists = [
            "Harbour Lights", "Neon Orchard", "Ada Vale", "Static Parade", "Night Porter", "Little Atlas", "Mirror Club",
            "Marlow Dunes",
        ]
        .enumerated().map {
            Library.Item(
                uri: "artist:\($0)", title: $1, artist: "", artworkFile: "\(($0 * 3) % 12)", palette: palettes[($0 * 3) % 12])
        }
        let state = state(index)
        return Entry(
            date: date, state: state, artwork: covers["\(index)"],
            library: Library(albums: Array(albums[2..<6]), tracks: Array(liked.prefix(3))), covers: covers,
            album: album(index),
            collections: Collections(playlists: playlists, recent: Array(albums[3..<11]), topArtists: artists, topTracks: liked),
            details: SongDetails(
                trackID: state.trackID, isLiked: true, isAdded: false, contextURI: playlists[2].uri, queue: Array(liked[3...])),
            catalog: Catalog(albums: albums, playlists: playlists, tracks: liked + liked), diary: diary, design: design,
            colour: colour)
    }

    func widget(_ design: Design, _ family: WidgetFamily = .systemMedium, cover: Int, colour: ColourMode = .match) -> some View {
        let size =
            switch family {
            case .systemSmall: CGSize(width: 164, height: 164)
            case .systemLarge: CGSize(width: 344, height: 344)
            case .systemExtraLarge: CGSize(width: 704, height: 344)
            default: CGSize(width: 344, height: 164)
            }
        let entry = entry(design, cover: cover, colour: colour)
        return DesignView(design: design, family: family, entry: entry)
            .frame(width: size.width, height: size.height)
            .background(design.background(entry.palette))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .compositingGroup()  // Or the text inside would cast shadows too.
            .shadow(color: .black.opacity(0.28), radius: 9, y: 5)
            .environment(\.progressDrawing, .fixed)
    }
}

@MainActor func draw() {
    let sample = Sample()
    let output = CommandLine.arguments[1]
    let wall = LinearGradient(
        colors: [Color(red: 0.93, green: 0.86, blue: 0.78), Color(red: 0.79, green: 0.62, blue: 0.56)], startPoint: .topLeading,
        endPoint: .bottomTrailing)

    func save(_ name: String, _ view: some View) {
        let renderer = ImageRenderer(content: view.environment(\.colorScheme, .dark))
        renderer.scale = 2
        let data = NSBitmapImageRep(cgImage: renderer.cgImage!).representation(
            using: .jpeg, properties: [.compressionFactor: 0.88])!
        try! data.write(to: URL(fileURLWithPath: "\(output)/\(name).jpg"))
    }

    func sheet(_ designs: [Design]) -> some View {
        Grid(horizontalSpacing: 26, verticalSpacing: 24) {
            ForEach(0..<(designs.count + 2) / 3, id: \.self) { row in
                GridRow {
                    ForEach(designs.indices.filter { $0 / 3 == row }, id: \.self) { index in
                        VStack(spacing: 9) {
                            sample.widget(designs[index], cover: (index * 5 + 2) % 12)
                            Text(String(localized: Design.caseDisplayRepresentations[designs[index]]!.title))
                                .font(.system(size: 14, weight: .semibold)).foregroundStyle(Color(white: 0.12))
                        }
                    }
                }
            }
        }
        .padding(34).background(wall)
    }

    save(
        "hero",
        HStack(alignment: .top, spacing: 18) {
            VStack(spacing: 18) {
                sample.widget(.turntable, .systemLarge, cover: 0)
                HStack(spacing: 16) {
                    sample.widget(.cd, .systemSmall, cover: 9)
                    sample.widget(.clickWheel, .systemSmall, cover: 6)
                }
            }
            VStack(spacing: 18) {
                sample.widget(.cassette, cover: 3)
                sample.widget(.newspaper, .systemLarge, cover: 5)
            }
            VStack(spacing: 18) {
                sample.widget(.poster, .systemLarge, cover: 10)
                sample.widget(.radio, cover: 7)
            }
        }.padding(38).background(wall))

    save(
        "now-playing",
        sheet([.cover, .turntable, .cassette, .poster, .ticket, .clickWheel, .boombox, .cd, .newspaper, .film, .minimal, .clock]))
    save("library", sheet([.tracks, .shelf, .spines, .playlists, .recent, .queue, .stats, .mosaic, .jukebox, .radio, .diary]))
    save(
        "sizes",
        HStack(alignment: .top, spacing: 18) {
            VStack(spacing: 16) {
                sample.widget(.turntable, .systemSmall, cover: 8)
                sample.widget(.cover, .systemSmall, cover: 2)
            }
            sample.widget(.boombox, .systemExtraLarge, cover: 4)
        }.padding(34).background(wall))
    save(
        "colours",
        HStack(spacing: 18) {
            ForEach([ColourMode.match, .light, .dark, .green], id: \.self) { mode in
                VStack(spacing: 9) {
                    sample.widget(.cassette, .systemSmall, cover: 6, colour: mode)
                    Text(String(localized: ColourMode.caseDisplayRepresentations[mode]!.title)).font(
                        .system(size: 14, weight: .semibold)
                    ).foregroundStyle(Color(white: 0.12))
                }
            }
        }.padding(34).background(wall))

    // The menu bar player's effects.
    let size = PlayerHero.size
    let old = sample.covers["9"]!
    let new = sample.covers["0"]!
    let accent = Color(red: sample.palettes[0].accent[0], green: sample.palettes[0].accent[1], blue: sample.palettes[0].accent[2])
    func picture(_ image: NSImage) -> some View {
        Image(nsImage: image).resizable().scaledToFill().frame(width: size.width, height: size.height).clipped()
    }
    func caption(_ text: String, _ view: some View) -> some View {
        VStack(spacing: 9) {
            view.frame(width: size.width, height: size.height).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            Text(text).font(.system(size: 14, weight: .semibold)).foregroundStyle(Color(white: 0.12))
        }
    }
    save(
        "player",
        HStack(spacing: 20) {
            caption(
                "The next cover melts in like ink",
                ZStack {
                    picture(old).modifier(InkPull(progress: 0.5, seed: 7, size: size))
                    picture(new).modifier(InkReveal(progress: 0.5, seed: 7, size: size, glow: accent))
                })
            caption(
                "Play and pause send a ripple",
                picture(sample.covers["10"]!)
                    .layerEffect(
                        ShaderLibrary.ripple(.float2(size), .float2(size.width / 2, size.height / 2), .float(0.35)),
                        maxSampleOffset: CGSize(width: 14, height: 14)))
            caption(
                "Click the cover to see the record",
                RecordView(state: sample.state(0), album: sample.album(0), cover: new, accent: accent, isVisible: false)
                    .frame(width: size.width, height: size.height)
                    .background { LivingBackground(palette: sample.palettes[0], isPlaying: false, isVisible: false) })
        }.padding(34).background(wall))
}

MainActor.assumeIsolated { draw() }
