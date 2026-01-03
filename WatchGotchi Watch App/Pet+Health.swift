import Foundation

// MARK: - Health System
extension Pet {

    /// Расчёт урона/регенерации здоровья для заданных статов
    func healthChangeForStats(food: Int, hygiene: Int, energy: Int, mood: Int, mess: Int) -> Int {
        // Бонус за отличный уход — регенерация
        let threshold = GameConfig.statHealthyThreshold
        if food >= threshold && hygiene >= threshold && energy >= threshold && mood >= threshold && mess == 0 {
            return +2
        }

        // Средний уровень — стабильность
        if food >= 50 && hygiene >= 50 && energy >= 50 && mood >= 50 {
            return 0
        }

        // Подсчёт урона
        var damage = 0

        // Голод — самый критичный
        if food == 0 { damage += 5 }
        else if food < 20 { damage += 3 }
        else if food < 40 { damage += 1 }

        // Гигиена — инфекции
        if hygiene < 20 { damage += 2 }
        else if hygiene < 40 { damage += 1 }

        // Истощение
        if energy < 20 { damage += 2 }
        else if energy < 40 { damage += 1 }

        // Стресс
        if mood < 20 { damage += 1 }

        // Антисанитария от кучек
        if mess >= 3 { damage += 2 }
        else if mess >= 1 { damage += 1 }

        return -damage
    }

    /// Текущий урон здоровья в час (использует текущие статы)
    func healthChangePerHour() -> Int {
        return healthChangeForStats(
            food: petState.food,
            hygiene: petState.hygiene,
            energy: petState.energy,
            mood: petState.mood,
            mess: petState.messCount
        )
    }

    /// Отслеживание времени на нулевом здоровье
    func trackZeroHealth() {
        if petState.health == 0 {
            if petState.zeroHealthSince == nil { petState.zeroHealthSince = Date() }
        } else {
            petState.zeroHealthSince = nil
        }
    }

    /// Проверка смерти
    func checkDeath() -> Bool {
        guard petState.health == 0,
              let zeroSince = petState.zeroHealthSince else { return false }

        let hoursAtZero = Date().timeIntervalSince(zeroSince) / 3600
        if hoursAtZero >= Double(GameConfig.deathThresholdHours) {
            petState.isDead = true
            return true
        }
        return false
    }
}
