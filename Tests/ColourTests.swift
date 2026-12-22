import CoreGraphics
import Foundation
import Testing

@Suite struct ColourTests {
    private func cover(_ colour: CGColor) -> CGImage {
        let context = CGContext(data: nil, width: 64, height: 64, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.setFillColor(colour)
        context.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
        return context.makeImage()!
    }

    /// Titles are white, so every cover has to give a dark enough background.
    @Test(arguments: [[1, 1, 1], [0, 0, 0], [1, 0.9, 0.1], [0.1, 0.9, 0.9], [0.9, 0.1, 0.2], [0.5, 0.5, 0.5]] as [[CGFloat]])
    func whiteTextIsReadableOnEveryCover(_ rgb: [CGFloat]) throws {
        let palette = try #require(Palette(image: cover(CGColor(srgbRed: rgb[0], green: rgb[1], blue: rgb[2], alpha: 1))))
        #expect(Palette.contrast([1, 1, 1], palette.base) >= 4.5)
        #expect(Palette.contrast(palette.accent, palette.base) >= 3)
    }

    @Test func lightColoursKeepTheAccentReadable() {
        let light = Palette(base: [0.1, 0.1, 0.1], accent: [1, 0.9, 0.3]).adjusted(to: .light)
        #expect(Palette.contrast(light.accent, light.base) >= 4.5)
    }

    @Test func dayAndNightSwitchAtSevenAndSeven() throws {
        let midnight = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 1_800_000_000))
        func at(_ hour: Int, _ minute: Int = 0) -> Date { Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: midnight)! }
        #expect(ColourMode.dayNight.resolved(at: at(6, 59)) == .dark)
        #expect(ColourMode.dayNight.resolved(at: at(7)) == .light)
        #expect(ColourMode.dayNight.resolved(at: at(18, 59)) == .light)
        #expect(ColourMode.dayNight.resolved(at: at(19)) == .dark)
        #expect(ColourMode.dayNight.nextChange(after: at(12)) == at(19))
        #expect(ColourMode.dark.nextChange(after: at(12)) == nil)
    }
}

@Suite struct LoginTests {
    /// The example from RFC 7636, appendix B.
    @Test func loginSendsTheRightChallengeAndNoSecret() throws {
        let url = SpotifyAPI.authorizeURL(clientID: "id", verifier: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk", state: "state")
        let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        let query = Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value) })
        #expect(query["code_challenge"] == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
        #expect(query["code_challenge_method"] == "S256")
        #expect(query["redirect_uri"] == "spotifywidget://callback")
        #expect(query["client_secret"] == nil)
        #expect(!url.absoluteString.contains("dBjftJeZ4CVP"))
    }
}
