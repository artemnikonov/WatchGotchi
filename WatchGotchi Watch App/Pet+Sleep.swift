import Foundation

// MARK: - Sleep Management
extension Pet {

    /// Порог энергии для автоматического сна
    private var autoSleepThreshold: Int { 30 }

    /// Должен ли питомец автоматически заснуть (энергия < 30%)
    var shouldAutoSleep: Bool {
        // Яйцо не спит
        guard currentStage != .egg else { return false }
        // Уже спит
        guard !petState.isSleeping else { return false }
        // Мёртв
        guard !petState.isDead else { return false }
        // Защита после ручного пробуждения (5 минут)
        if let wakeUp = petState.manualWakeUpTime {
            let elapsed = Date().timeIntervalSince(wakeUp)
            if elapsed < Double(GameConfig.wakeUpProtectionSeconds) {
                return false
            }
        }

        return petState.energy < autoSleepThreshold
    }

    /// Проверить и применить автосон
    func checkAutoSleep() {
        if shouldAutoSleep {
            putToSleep()
        }
    }

    /// Уложить питомца спать
    func putToSleep() {
        guard !petState.isSleeping else { return }
        petState.isSleeping = true
        petState.sleepStartTime = .now
        petState.manualWakeUpTime = nil  // Сброс защиты
    }

    /// Разбудить питомца вручную (с учётом набранной энергии)
    func wakeUp(at date: Date = Date()) {
        guard petState.isSleeping, let sleepStart = petState.sleepStartTime else { return }

        let energyGained = calculateSleepEnergy(from: sleepStart, to: date)
        applySleepWakeUp(energyGained: energyGained)

        // Защита от немедленного автосна
        petState.manualWakeUpTime = Date()
    }

    /// Рассчитать энергию за период сна
    func calculateSleepEnergy(from start: Date, to end: Date) -> Int {
        let sleepDuration = end.timeIntervalSince(start)
        let sleepMinutes = Int(sleepDuration / 60)
        // +1 энергия за минуту сна
        return min(sleepMinutes, GameConfig.maxSleepMinutes)
    }

    /// Применить пробуждение (общая логика)
    func applySleepWakeUp(energyGained: Int) {
        updateProperty(for: .energy, by: energyGained)
        petState.isSleeping = false
        petState.sleepStartTime = nil
        startTimer(for: .energy)
    }

    /// Принудительное пробуждение (автопробуждение при 100% или симуляция)
    func forceWakeUp(withEnergy energy: Int) {
        petState.energy = min(energy, 100)
        petState.isSleeping = false
        petState.sleepStartTime = nil
    }

    /// Проверка — проснуться при 100% энергии
    func checkSleepComplete() {
        guard petState.isSleeping, let sleepStart = petState.sleepStartTime else { return }

        let energyGained = calculateSleepEnergy(from: sleepStart, to: Date())
        let projectedEnergy = petState.energy + energyGained

        if projectedEnergy >= 100 {
            // Автоматически просыпаемся с полной энергией
            forceWakeUp(withEnergy: 100)
            save()
        }
    }

}
