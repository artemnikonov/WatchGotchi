import SwiftUI

struct PixelView: View {
    let pixels: [[Int]]
    let pixelSize: CGFloat
    let color: Color
    let glow: Bool

    init(pixels: [[Int]], pixelSize: CGFloat = 4, color: Color = .white, glow: Bool = false) {
        self.pixels = pixels
        self.pixelSize = pixelSize
        self.color = color
        self.glow = glow
    }

    var body: some View {
        Canvas { context, size in
            for (y, row) in pixels.enumerated() {
                for (x, colorIndex) in row.enumerated() {
                    guard colorIndex > 0 else { continue }

                    let rect = CGRect(
                        x: CGFloat(x) * pixelSize,
                        y: CGFloat(y) * pixelSize,
                        width: pixelSize,
                        height: pixelSize
                    )
                    if glow {
                        let glowRect = rect.insetBy(dx: -pixelSize * 0.25, dy: -pixelSize * 0.25)
                        context.fill(Path(glowRect), with: .color(Color.white.opacity(0.45)))
                    }
                    context.fill(Path(rect), with: .color(color))
                }
            }
        }
        .frame(
            width: CGFloat(pixels.first?.count ?? 0) * pixelSize,
            height: CGFloat(pixels.count) * pixelSize
        )
    }
}
