import SwiftUI

struct TrackText: View {
    let entry: Entry
    var titleSize: CGFloat = 16
    var titleLines = 2

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(entry.isStopped ? "Nothing playing" : entry.state.title.withoutCredits)
                .font(.system(size: titleSize, weight: .bold)).lineLimit(titleLines)
            Text(entry.isStopped ? "Press play" : entry.state.artist)
                .font(.system(size: 12, weight: .medium)).opacity(0.85).lineLimit(1)
        }
    }
}

extension String {
    /// Removes credits that only repeat what the widget already shows, such as
    /// "(from …)", "(feat. …)" and "- 2011 Remaster". Remixes keep their name.
    var withoutCredits: String {
        let short = replacingOccurrences(
            of:
                #"\s*[\(\[](from|feat\.?|ft\.?|with)\s[^\)\]]*[\)\]]|\s*[\(\[][^\)\]]*remaster[^\)\]]*[\)\]]|\s+-\s+[^-]*remaster.*$"#,
            with: "", options: [.regularExpression, .caseInsensitive])
        return short.isEmpty ? self : short
    }

    /// Lines to allow in a small widget. A word too long for the width would
    /// be broken in two, so such titles stay on one line and end in "…".
    var linesInSmallWidget: Int { split(separator: " ").contains { $0.count > 11 } ? 1 : 2 }
}
