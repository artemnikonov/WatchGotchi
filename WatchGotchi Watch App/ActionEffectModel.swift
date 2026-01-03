import SwiftUI
import Observation

struct ParticleData: Identifiable {
    let id = UUID()
    var x: CGFloat
    var pixels: [[Int]]
    var delay: Double = 0
}

@Observable
class ActionEffectModel {
    var particles: [ParticleData] = []

    // ID текущего эффекта для отмены старых cleanup
    @ObservationIgnored private var currentEffectID: UUID?

    /// Запуск эффекта действия
    func showActionEffect(pixels: [[Int]]) {
        var newParticles: [ParticleData] = []

        for i in 0..<6 {
            let isLeft = i % 2 == 0
            let particle = ParticleData(
                x: isLeft ? CGFloat.random(in: -55 ... -35) : CGFloat.random(in: 35...55),
                pixels: pixels,
                delay: Double(i) * 0.2
            )
            newParticles.append(particle)
        }

        particles = newParticles
        scheduleCleanup()
    }

    /// Запуск эффекта монеток
    func showCoinEffect() {
        var coinParticles: [ParticleData] = []

        for i in 0..<4 {
            let isLeft = i % 2 == 0
            let particle = ParticleData(
                x: isLeft ? CGFloat.random(in: -45 ... -25) : CGFloat.random(in: 25...45),
                pixels: PixelIcons.coin,
                delay: Double(i) * 0.15
            )
            coinParticles.append(particle)
        }

        particles = coinParticles
        scheduleCleanup()
    }

    /// Очистка частиц после завершения анимации
    private func scheduleCleanup() {
        let effectID = UUID()
        currentEffectID = effectID

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            // Очищаем только если это тот же эффект (не было нового)
            if self?.currentEffectID == effectID {
                self?.particles = []
            }
        }
    }
}
