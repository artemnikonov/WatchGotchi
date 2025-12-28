import SwiftUI

// Отображение грязи (poop) как в классическом Tamagotchi
struct MessView: View {
    let messCount: Int
    let onClean: () -> Void
    
    @State private var cleaningAnimation: Bool = false
    
    private let poopIcon: [[Int]] = [
        [0,1,1,0],
        [1,1,1,1],
        [1,1,1,1],
        [0,1,1,0],
    ]
    
    var body: some View {
        if messCount > 0 {
            HStack(spacing: 4) {
                ForEach(0..<messCount, id: \.self) { index in
                    PixelView(pixels: poopIcon, pixelSize: 2)
                        .scaleEffect(cleaningAnimation ? 0.1 : 1.0)
                        .opacity(cleaningAnimation ? 0.0 : 1.0)
                        .transition(.scale.combined(with: .opacity))
                        .id("poop_\(index)")
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.6), value: messCount)
            .onTapGesture {
                withAnimation(.easeIn(duration: 0.2)) {
                    cleaningAnimation = true
                }

                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    onClean()
                    cleaningAnimation = false
                }
            }
        }
    }
}

