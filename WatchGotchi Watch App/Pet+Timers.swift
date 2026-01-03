import Foundation

// MARK: - Timer Management & Recalculation
extension Pet {

    /// Запуск таймера деградации для атрибута
    func startTimer(for attribute: PetAttribute) {
        guard attribute.decreaseInterval > 0 else { return }
        timers[attribute]?.invalidate()

        timers[attribute] = Timer.scheduledTimer(withTimeInterval: TimeInterval(attribute.decreaseInterval), repeats: true) { [weak self] _ in
            self?.updateProperty(for: attribute, by: -1)
        }
    }

    /// Запуск таймера с начальной задержкой
    func startTimerWithLag(for attribute: PetAttribute, lag: Int) {
        guard attribute.decreaseInterval > 0 else { return }
        timers[attribute]?.invalidate()

        timers[attribute] = Timer.scheduledTimer(withTimeInterval: TimeInterval(lag), repeats: false) { [weak self] _ in
            self?.updateProperty(for: attribute, by: -1)
            self?.startTimer(for: attribute)
        }
    }

    /// Расчёт оставшегося времени и запуск таймеров
    func calculateRemaining(for attribute: PetAttribute) {
        guard attribute.decreaseInterval > 0 else { return }

        // Яйцо не деградирует!
        if currentStage == .egg {
            return
        }

        guard let lastUpdateTime = petTimes[attribute] else {
            startTimer(for: attribute)
            return
        }

        // Во время сна: энергия восстанавливается, остальные статы деградируют
        if petState.isSleeping && attribute == .energy {
            // Проверяем, не пора ли проснуться (энергия = 100%)
            checkSleepComplete()
            return
        }

        // Статы (food, hygiene, mood) деградируют даже во сне
        let diffInSeconds = Int(Date().timeIntervalSince(lastUpdateTime))
        let spent = diffInSeconds / attribute.decreaseInterval
        let remainder = diffInSeconds % attribute.decreaseInterval

        if spent > 0 {
            updateProperty(for: attribute, by: -spent)
        }

        // Перезапускаем таймер только если его нет или было значительное изменение
        let timerExists = timers[attribute]?.isValid == true
        if !timerExists || spent > 0 {
            if remainder == 0 {
                startTimer(for: attribute)
            } else {
                startTimerWithLag(for: attribute, lag: attribute.decreaseInterval - remainder)
            }
        }
    }

    /// Пересчёт всех статов (вызывается каждую секунду при активном приложении)
    func recalculateAllStats(testNow: Date? = nil) {
        if petState.isDead { return }

        let now = testNow ?? Date()

        // Защита от перевода времени назад
        if testNow == nil && detectTimeManipulation() {
            #if DEBUG
            print("[TimeSecurity] Time manipulation detected, sanitizing")
            #endif
            sanitizeTimestamps()
            return  // Пропускаем этот тик, следующий будет нормальным
        }

        // 0. Накопление монет за время
        calculateCoins()

        let lastCheck = petState.lastHealthCheck ?? petState.birthDate
        let secondsPassed = now.timeIntervalSince(lastCheck)

        if secondsPassed > 60 {
            // Долгое отсутствие — точная симуляция
            simulateAllStatsExact(testNow: testNow)

            // Запускаем таймеры для реал-тайм деградации
            for attribute in [PetAttribute.food, .hygiene, .energy, .mood] {
                startTimer(for: attribute)
            }
        } else {
            // Короткий интервал — обычная деградация с таймерами
            for attribute in [PetAttribute.food, .hygiene, .energy, .mood] {
                calculateRemaining(for: attribute)
            }

            // Здоровье с аккумулятором (накапливаем дробный урон)
            let healthChange = healthChangePerHour()
            if healthChange != 0 {
                let hourFraction = secondsPassed / 3600.0
                petState.healthDamageAccumulator += Double(healthChange) * hourFraction

                // Применяем накопленный урон когда >= 1
                if abs(petState.healthDamageAccumulator) >= 1.0 {
                    let change = Int(petState.healthDamageAccumulator)
                    setValue(for: .health, value: petState.health + change)
                    petState.healthDamageAccumulator -= Double(change)
                }
            }

            // Отслеживание нулевого здоровья
            trackZeroHealth()

            petState.lastHealthCheck = Date()
        }

        // 2. Грязь (может появиться новая кучка)
        checkAndCreateMess()

        // 3. Эволюция
        checkEvolution()

        // 4. Проверка смерти
        checkDeath()

        // 5. Проверка автосна (энергия < 30%)
        checkAutoSleep()
    }

    /// Остановка всех таймеров
    func killTimers() {
        timers.values.forEach { $0.invalidate() }
        timers.removeAll()
    }
}
