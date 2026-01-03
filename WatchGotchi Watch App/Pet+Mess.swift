import Foundation

// MARK: - Mess/Poop System
extension Pet {

    /// Проверка и создание грязи
    func checkAndCreateMess() {
        let now = Date()
        let timeSinceLastMess = now.timeIntervalSince(petState.lastMessTime)

        // Грязь появляется каждые messIntervalSeconds (детерминированно)
        if timeSinceLastMess > Double(GameConfig.messIntervalSeconds) && petState.messCount < GameConfig.messMaxCount {
            petState.messCount += 1
            // Сохраняем остаток времени
            petState.lastMessTime = petState.lastMessTime.addingTimeInterval(Double(GameConfig.messIntervalSeconds))

            // Генерируем случайную позицию для новой кучки
            let x = Double.random(in: -50...50)
            let y = Double.random(in: -4...4)
            petState.messPositions.append([x, y])

            // Грязь снижает hygiene
            petState.hygiene = max(0, petState.hygiene - GameConfig.messHygienePenalty)
        }
    }

    /// Очистка одной кучки грязи
    func cleanOneMess() {
        guard petState.messCount > 0 else { return }
        petState.messCount -= 1
        if !petState.messPositions.isEmpty {
            petState.messPositions.removeLast()
        }
    }

    /// Очистка всей грязи
    func cleanAllMess() {
        petState.messCount = 0
        petState.messPositions.removeAll()
    }
}
