import SwiftUI

// Отображение грязи (poop) как в классическом Tamagotchi
struct MessView: View {
    let positions: [[Double]]  // [[x, y], ...]

    private let poopIcon: [[Int]] = [
        [0,1,1,0],
        [1,1,1,1],
        [1,1,1,1],
        [0,1,1,0],
    ]

    var body: some View {
        ZStack {
            // Пустой контейнер для сохранения размера
            Color.clear

            ForEach(0..<positions.count, id: \.self) { index in
                PixelView(pixels: poopIcon, pixelSize: 2)
                    .offset(
                        x: CGFloat(positions[index][0]),
                        y: CGFloat(positions[index][1])
                    )
                    .transition(.scale.combined(with: .opacity))
                    .id("poop_\(index)")
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.6), value: positions.count)
    }
}

