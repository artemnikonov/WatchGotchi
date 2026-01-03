import SwiftUI

struct DeathView: View {
    var pet: Pet
    var onNewGame: () -> Void

    @State private var eggButtonPressed = false
    @State private var eggBlink = false
    @State private var blinkTimer: Timer?

    // Надгробие с крестом
    private let tombstone: [[Int]] = [
        [0,0,0,1,1,1,1,1,0,0,0],
        [0,0,1,1,1,1,1,1,1,0,0],
        [0,1,1,1,1,1,1,1,1,1,0],
        [0,1,1,0,0,1,0,0,1,1,0],
        [0,1,1,0,1,1,1,0,1,1,0],
        [0,1,1,0,0,1,0,0,1,1,0],
        [0,1,1,0,0,1,0,0,1,1,0],
        [0,1,1,0,0,1,0,0,1,1,0],
        [0,1,1,0,0,0,0,0,1,1,0],
        [0,1,1,1,1,1,1,1,1,1,0],
        [0,1,1,1,1,1,1,1,1,1,0],
        [1,1,1,1,1,1,1,1,1,1,1],
    ]

    var body: some View {
        VStack(spacing: 16) {
            Spacer()

            PixelView(pixels: tombstone, pixelSize: 4)

            HStack(spacing: 8) {
                PixelView(pixels: UIIcons.hourglass, pixelSize: 2)
                PixelNumberView(number: pet.ageInDays, pixelSize: 2)
            }
            .opacity(0.6)

            Spacer()

            Button(action: {
                HapticManager.shared.play(.impact)
                onNewGame()
            }) {
                PixelView(pixels: EvolutionSprites.egg1, pixelSize: 5)
                    .opacity(eggBlink ? 1.0 : 0.6)
                    .scaleEffect(eggButtonPressed ? 1.1 : 1.0)
                    .animation(.easeOut(duration: 0.1), value: eggButtonPressed)
            }
            .buttonStyle(PlainButtonStyle())
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !eggButtonPressed {
                            eggButtonPressed = true
                            HapticManager.shared.play(.selection)
                        }
                    }
                    .onEnded { _ in eggButtonPressed = false }
            )
            .padding(.bottom, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            HapticManager.shared.play(.error)
            blinkTimer = Timer.scheduledTimer(withTimeInterval: 0.8, repeats: true) { _ in
                eggBlink.toggle()
            }
        }
        .onDisappear {
            blinkTimer?.invalidate()
            blinkTimer = nil
        }
    }
}
