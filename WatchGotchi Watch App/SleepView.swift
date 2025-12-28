import SwiftUI

struct SleepView: View {
    let pixelSize: CGFloat = 5

    @State private var zzFrame: Int = 0
    @State private var zzTimer: Timer?

    var body: some View {
        ZStack {
            // Будка монохромная
            PixelView(pixels: SleepSprites.doghouse, pixelSize: pixelSize)

            // Пиксельные ZZZ по диагонали
            PixelView(pixels: SleepSprites.letterZSmall, pixelSize: 2)
                .opacity(zzFrame >= 1 ? 1.0 : 0.15)
                .offset(x: 38, y: -18)

            PixelView(pixels: SleepSprites.letterZSmall, pixelSize: 2.5)
                .opacity(zzFrame >= 2 ? 1.0 : 0.15)
                .offset(x: 48, y: -28)

            PixelView(pixels: SleepSprites.letterZ, pixelSize: 2)
                .opacity(zzFrame >= 3 ? 1.0 : 0.15)
                .offset(x: 58, y: -40)
        }
        .onAppear { startZZZAnimation() }
        .onDisappear { stopZZZAnimation() }
    }

    private func startZZZAnimation() {
        zzTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            zzFrame = (zzFrame + 1) % 4
        }
    }

    private func stopZZZAnimation() {
        zzTimer?.invalidate()
        zzTimer = nil
    }
}


