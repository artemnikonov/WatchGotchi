import Foundation

// MARK: - Coin System
extension Pet {

    /// Накопление монет за время
    /// - Parameter playHaptic: воспроизводить ли haptic при получении монеты
    func calculateCoins(playHaptic: Bool = false) {
        let now = Date()

        // Защита: если lastCoinTime в будущем — сбрасываем
        if petState.lastCoinTime > now {
            petState.lastCoinTime = now
            return
        }

        let minutesPassed = Int(now.timeIntervalSince(petState.lastCoinTime) / 60)
        let coinsEarned = minutesPassed / GameConfig.coinEarnIntervalMinutes

        if coinsEarned > 0 {
            let previousCoins = petState.coins
            petState.coins = min(petState.coins + coinsEarned, GameConfig.maxCoins)

            // Сохраняем остаток времени (не теряем минуты после деления)
            petState.lastCoinTime = petState.lastCoinTime.addingTimeInterval(Double(coinsEarned * GameConfig.coinEarnIntervalMinutes * 60))

            // Триггер и haptic только если реально добавились монеты
            if petState.coins > previousCoins {
                coinEarnedTrigger += 1
                if playHaptic {
                    HapticManager.shared.play(.success)
                }
            }
        }
    }

    /// Проверка: можно ли выполнить действие?
    func canPerformAction(for attribute: PetAttribute) -> Bool {
        // Сон всегда доступен
        if attribute == .energy { return true }
        return petState.coins >= attribute.coinCost
    }

    /// Попытка списать монеты за действие
    func spendCoins(for attribute: PetAttribute) -> Bool {
        let cost = attribute.coinCost
        guard petState.coins >= cost else { return false }
        petState.coins -= cost
        return true
    }
}
