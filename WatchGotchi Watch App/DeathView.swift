import SwiftUI

struct DeathView: View {
    @ObservedObject var pet: Pet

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

            // Надгробие
            PixelView(pixels: tombstone, pixelSize: 4)

            // Возраст: песочные часы + число
            HStack(spacing: 8) {
                PixelView(pixels: UIIcons.hourglass, pixelSize: 2)
                PixelNumberView(number: pet.ageInDays, pixelSize: 2)
            }
            .opacity(0.6)

            Spacer()

            // Кнопка: яйцо (начать заново)
            Button(action: {
                HapticManager.shared.play(.impact)
                pet.resetPet()
            }) {
                PixelView(pixels: EvolutionSprites.egg1, pixelSize: 3)
                    .opacity(0.8)
            }
            .buttonStyle(PlainButtonStyle())
            .padding(.bottom, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            HapticManager.shared.play(.error)
        }
    }
}
