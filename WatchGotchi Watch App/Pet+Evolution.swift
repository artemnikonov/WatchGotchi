import Foundation

// MARK: - Evolution System
extension Pet {

    /// Текущая стадия эволюции
    var currentStage: EvolutionStage {
        EvolutionStage(rawValue: petState.evolutionStage) ?? .egg
    }

    /// Вылупление из яйца
    func hatchEgg() {
        guard petState.evolutionStage == 0 else { return }
        petState.evolutionStage = 1  // Baby
        petState.hatchTime = Date()
    }

    /// Проверка и выполнение эволюции
    @discardableResult
    func checkEvolution() -> Bool {
        var evolved = false

        guard let hatchTime = petState.hatchTime else {
            // Если питомец ещё яйцо, пытаемся вылупить
            if petState.evolutionStage == 0 {
                let eggAge = Date().timeIntervalSince(petState.birthDate)
                let eggSeconds = GameConfig.evolutionEggMinutes * 60
                if eggAge > Double(eggSeconds) {
                    hatchEgg()
                    evolved = true
                }
            }
            return evolved
        }

        let minutesAlive = Int(Date().timeIntervalSince(hatchTime) / 60)

        // Проверяем, нужно ли эволюционировать
        if petState.evolutionStage == 1 && minutesAlive >= GameConfig.evolutionBabyMinutes {
            petState.evolutionStage = 2
            evolved = true
        } else if petState.evolutionStage == 2 && minutesAlive >= GameConfig.evolutionChildMinutes {
            petState.evolutionStage = 3
            evolved = true
        } else if petState.evolutionStage == 3 && minutesAlive >= GameConfig.evolutionTeenMinutes {
            petState.evolutionStage = 4
            evolved = true
        }

        return evolved
    }
}
