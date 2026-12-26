import SwiftUI

/// A black record. Scales to its frame.
struct VinylView: View {
    let label: NSImage?
    let labelColor: Color

    var body: some View {
        GeometryReader { area in
            let size = min(area.size.width, area.size.height)
            ZStack {
                Circle().fill(Color(white: 0.06))
                ForEach(0..<9, id: \.self) { ring in
                    Circle().strokeBorder(.white.opacity(ring % 3 == 0 ? 0.13 : 0.06), lineWidth: 0.5)
                        .padding(size * (0.025 + 0.028 * CGFloat(ring)))
                }
                // Light catching the grooves on two opposite sides.
                Circle().fill(
                    AngularGradient(
                        stops: [
                            .init(color: .clear, location: 0.05), .init(color: .white.opacity(0.22), location: 0.12),
                            .init(color: .clear, location: 0.2), .init(color: .clear, location: 0.55),
                            .init(color: .white.opacity(0.22), location: 0.62), .init(color: .clear, location: 0.7),
                        ], center: .center))
                Group {
                    if let label { CoverImage(image: label) } else { Rectangle().fill(labelColor) }
                }
                .frame(width: size * 0.46, height: size * 0.46)
                .clipShape(Circle())
                Circle().fill(Color(white: 0.06)).frame(width: size * 0.045, height: size * 0.045)
            }
            .frame(width: size, height: size)
        }
    }
}
