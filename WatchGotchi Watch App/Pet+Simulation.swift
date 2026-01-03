import Foundation

// MARK: - Simulation System
extension Pet {

    /// Точная пошаговая симуляция всех статов (для долгого отсутствия)
    func simulateAllStatsExact(testNow: Date? = nil) {
        guard currentStage != .egg else { return }

        let now = testNow ?? Date()
        let lastCheck = petState.lastHealthCheck ?? petState.birthDate
        let secondsPassed = now.timeIntervalSince(lastCheck)
        guard secondsPassed > 0 else { return }

        // Сохраняем исходные статы (текущие значения — это то, что было при последнем сохранении)
        var simFood = petState.food
        var simHygiene = petState.hygiene
        var simEnergy = petState.energy
        var simMood = petState.mood
        var simHealth = petState.health
        var simMess = petState.messCount

        // Состояние сна в симуляции
        var simSleeping = petState.isSleeping
        var simSleepMinutes = 0  // Сколько минут уже спит в симуляции

        // Порог автосна
        let autoSleepThreshold = 30

        // Защита от автосна после ручного пробуждения
        var wakeUpProtectionMinutes = 0
        if let wakeUp = petState.manualWakeUpTime {
            let elapsedSinceWakeUp = Int(lastCheck.timeIntervalSince(wakeUp) / 60)
            let protectionMinutes = GameConfig.wakeUpProtectionSeconds / 60
            wakeUpProtectionMinutes = max(0, protectionMinutes - elapsedSinceWakeUp)
        }

        // Если питомец уже спал до симуляции, учитываем это время
        if simSleeping, let sleepStart = petState.sleepStartTime {
            let alreadySleptMinutes = Int(lastCheck.timeIntervalSince(sleepStart) / 60)
            simSleepMinutes = alreadySleptMinutes
        }

        // Отслеживание смерти во время симуляции
        var zeroHealthMinutes = 0
        // Если питомец уже был на 0 HP до симуляции, учитываем это время
        if simHealth == 0, let since = petState.zeroHealthSince {
            zeroHealthMinutes = Int(lastCheck.timeIntervalSince(since) / 60)
        }
        let deathThresholdMinutes = GameConfig.deathThresholdHours * 60
        var simDead = false

        // Скорость деградации (единиц в минуту)
        let foodPerMin = 1.0 / (Double(GameConfig.degradeIntervalFood) / 60.0)
        let hygienePerMin = 1.0 / (Double(GameConfig.degradeIntervalHygiene) / 60.0)
        let energyPerMin = 1.0 / (Double(GameConfig.degradeIntervalEnergy) / 60.0)
        let moodPerMin = 1.0 / (Double(GameConfig.degradeIntervalMood) / 60.0)
        let messPerMin = 1.0 / (Double(GameConfig.messIntervalSeconds) / 60.0)

        // Скорость восстановления энергии во сне (1 единица в минуту)
        let energyRecoveryPerMin = 1.0

        // Аккумуляторы для дробных значений
        var foodAcc = 0.0
        var hygieneAcc = 0.0
        var energyAcc = 0.0
        var moodAcc = 0.0
        var messAcc = 0.0
        var healthAcc = 0.0
        var energyRecoveryAcc = 0.0

        let minutesToSimulate = Int(secondsPassed / 60)

        // Симулируем поминутно
        for minute in 0..<minutesToSimulate {
            // Уменьшаем защиту от автосна
            let isProtected = minute < wakeUpProtectionMinutes
            // Статы деградируют всегда (и во сне тоже)
            foodAcc += foodPerMin
            if foodAcc >= 1 { simFood = max(0, simFood - 1); foodAcc -= 1 }

            hygieneAcc += hygienePerMin
            if hygieneAcc >= 1 { simHygiene = max(0, simHygiene - 1); hygieneAcc -= 1 }

            moodAcc += moodPerMin
            if moodAcc >= 1 { simMood = max(0, simMood - 1); moodAcc -= 1 }

            // Грязь появляется всегда
            messAcc += messPerMin
            if messAcc >= 1 && simMess < GameConfig.messMaxCount {
                simMess += 1
                simHygiene = max(0, simHygiene - GameConfig.messHygienePenalty)
                messAcc -= 1
            }

            // Энергия: во сне восстанавливается, иначе падает
            if simSleeping {
                energyRecoveryAcc += energyRecoveryPerMin
                if energyRecoveryAcc >= 1 {
                    simEnergy = min(100, simEnergy + 1)
                    energyRecoveryAcc -= 1
                }

                simSleepMinutes += 1

                // Просыпаемся при 100% энергии
                if simEnergy >= 100 {
                    simSleeping = false
                    simEnergy = 100
                }
            } else {
                // Бодрствование: энергия падает
                energyAcc += energyPerMin
                if energyAcc >= 1 { simEnergy = max(0, simEnergy - 1); energyAcc -= 1 }

                // Автосон при энергии < 30% (если нет защиты после ручного пробуждения)
                if simEnergy < autoSleepThreshold && !isProtected {
                    simSleeping = true
                    simSleepMinutes = 0
                }
            }

            // Урон здоровью (раз в 60 минут = 1 час)
            healthAcc += 1.0 / 60.0
            if healthAcc >= 1 {
                let healthChange = healthChangeForStats(
                    food: simFood,
                    hygiene: simHygiene,
                    energy: simEnergy,
                    mood: simMood,
                    mess: simMess
                )
                simHealth = max(0, min(100, simHealth + healthChange))
                healthAcc -= 1
            }

            // Отслеживание времени на 0 HP
            if simHealth == 0 {
                zeroHealthMinutes += 1
                if zeroHealthMinutes >= deathThresholdMinutes {
                    simDead = true
                    break  // Прекращаем симуляцию — питомец умер
                }
            } else {
                zeroHealthMinutes = 0  // Сбрасываем счётчик если здоровье восстановилось
            }
        }

        // Применяем результаты симуляции
        petState.food = simFood
        petState.hygiene = simHygiene
        petState.energy = simEnergy
        petState.mood = simMood
        petState.health = simHealth

        // Смерть во время симуляции
        if simDead {
            petState.isDead = true
            petState.isSleeping = false
            petState.sleepStartTime = nil
            petState.lastHealthCheck = now
            save()
            return  // Прекращаем — питомец умер
        }

        // Обновляем состояние сна
        petState.isSleeping = simSleeping
        if !simSleeping {
            petState.sleepStartTime = nil
        }

        // Добавляем позиции для новых кучек
        while petState.messPositions.count < simMess {
            let x = Double.random(in: -50...50)
            let y = Double.random(in: -4...4)
            petState.messPositions.append([x, y])
        }
        petState.messCount = simMess

        // Обновляем время последней проверки
        petState.lastHealthCheck = now
        for attr in [PetAttribute.food, .hygiene, .energy, .mood] {
            petTimes[attr] = now
        }

        // Отслеживание нулевого здоровья
        if simHealth == 0 {
            if petState.zeroHealthSince == nil { petState.zeroHealthSince = now }
        } else {
            petState.zeroHealthSince = nil
        }

        save()
    }
}
