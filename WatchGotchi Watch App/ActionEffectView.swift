import SwiftUI

struct ActionEffectView: View {
    let action: Pet.PetAttribute?
    @ObservedObject var effectModel: ActionEffectModel

    var body: some View {
        ZStack {
            // Не показываем частицы для действия сна
            if action != .energy {
                ForEach(effectModel.particles) { particle in
                    ParticleView(particle: particle)
                }
            }
        }
        .allowsHitTesting(false)
        .onChange(of: action) { _, newAction in
            if let newAction = newAction {
                if newAction != .energy {
                    startEffect(newAction)
                }
            } else {
                effectModel.particles = []
            }
        }
    }

    private func pixelsForAction(_ action: Pet.PetAttribute) -> [[Int]] {
        switch action {
        case .food: return PixelIcons.food
        case .hygiene: return PixelIcons.water
        case .energy: return PixelIcons.sleep
        case .mood: return PixelIcons.happy
        case .health: return PixelIcons.health
        }
    }

    private func startEffect(_ action: Pet.PetAttribute) {
        let pixels = pixelsForAction(action)
        var particles: [ParticleData] = []

        for i in 0..<6 {
            let isLeft = i % 2 == 0
            let particle = ParticleData(
                x: isLeft ? CGFloat.random(in: -55 ... -35) : CGFloat.random(in: 35...55),
                pixels: pixels,
                delay: Double(i) * 0.2
            )
            particles.append(particle)
        }

        effectModel.particles = particles
    }
}

struct ParticleView: View {
    let particle: ParticleData
    @State private var offsetY: CGFloat = 25
    @State private var particleOpacity: Double = 0

    var body: some View {
        PixelView(pixels: particle.pixels, pixelSize: 2)
            .offset(x: particle.x, y: offsetY)
            .opacity(particleOpacity)
            .onAppear {
                withAnimation(.easeIn(duration: 0.1).delay(particle.delay)) {
                    particleOpacity = 1.0
                }
                withAnimation(.easeOut(duration: 1.1).delay(particle.delay)) {
                    offsetY = -45
                }
                withAnimation(.easeIn(duration: 0.5).delay(particle.delay + 0.6)) {
                    particleOpacity = 0
                }
            }
    }
}

