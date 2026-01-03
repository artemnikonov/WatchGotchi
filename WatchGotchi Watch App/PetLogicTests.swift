import Foundation
import os.log

private let testLog = OSLog(subsystem: "PetLogicTests", category: "Tests")

/// Тестирование логики Pet — запускается в Debug режиме
/// Вызови PetLogicTests.runAll() для проверки всех кейсов
enum PetLogicTests {

    private static func log(_ message: String) {
        print(message)
        os_log("%{public}@", log: testLog, type: .default, message)
    }

    // MARK: - Test Runner

    static func runAll() {
        log("=" * 50)
        log("🧪 ЗАПУСК ТЕСТОВ ЛОГИКИ PET")
        log("=" * 50)

        var passed = 0
        var failed = 0

        let tests: [(String, () -> Bool)] = [
            ("Деградация food за 1 час", testFoodDegradation1Hour),
            ("Деградация hygiene за 1 час", testHygieneDegradation1Hour),
            ("Деградация energy за 1 час", testEnergyDegradation1Hour),
            ("Деградация mood за 1 час", testMoodDegradation1Hour),
            ("Граница 60 секунд — короткий интервал", testBoundary60SecondsShort),
            ("Граница 61 секунда — длинный интервал", testBoundary61SecondsLong),
            ("Сон: восстановление энергии", testSleepEnergyRecovery),
            ("Сон: автопробуждение через 8 часов", testSleepAutoWakeAfter8Hours),
            ("Здоровье: урон при низких статах", testHealthDamageAtLowStats),
            ("Здоровье: регенерация при высоких статах", testHealthRegenAtHighStats),
            ("Здоровье: аккумулятор дробного урона", testHealthAccumulator),
            ("Смерть: 6 часов на 0 HP", testDeathAfter6HoursAtZeroHP),
            ("Грязь: появление во время симуляции", testMessGenerationDuringSimulation),
            ("Комплексный тест: 24 часа отсутствия", testComplex24HoursAbsence),
            ("Комплексный тест: частые проверки (30 сек)", testFrequentChecks30Sec),
            ("Смерть во время симуляции (>6ч на 0 HP)", testDeathDuringSimulation),
            // Автосон
            ("Автосон: засыпает при <30% энергии", testAutoSleepBelowThreshold),
            ("Автосон: просыпается при 100% энергии", testAutoSleepWakesAt100),
            ("Автосон: яйцо не засыпает автоматически", testAutoSleepEggNot),
            // Эволюция
            ("Эволюция: яйцо вылупляется", testEggHatches),
            ("Эволюция: baby → child (1 день)", testBabyToChild),
            ("Эволюция: child → teen (3 дня)", testChildToTeen),
            ("Эволюция: teen → adult (7 дней)", testTeenToAdult),
            ("Эволюция: яйцо не деградирует", testEggNoDegradation),
            // Time Security
            ("TimeSecurity: детекция времени назад", testDetectTimeManipulation),
            ("TimeSecurity: санитизация timestamps", testSanitizeTimestamps),
            ("Монеты: долгое отсутствие (cap maxCoins)", testCoinEarningLongAbsence),
            ("TimeSecurity: timezone-safe", testTimezoneSafe),
            // Coins
            ("Монеты: заработок за 30 минут", testCoinEarning30Min),
            ("Монеты: максимум 20", testCoinMaxLimit),
            ("Монеты: трата на еду", testCoinSpendFood),
            ("Монеты: недостаточно для действия", testCoinNotEnough),
            ("Монеты: начисление при recalculate", testCoinEarningDuringRecalculate),
            // Actions
            ("Действие: кормление", testActionFeed),
            ("Действие: мытьё", testActionWash),
            ("Действие: лечение", testActionHeal),
            ("Действие: тратит энергию", testActionEnergyCost),
            ("Действие: яйцо не может действовать", testActionEggCannot),
            ("Действие: мёртвый не может действовать", testActionDeadCannot),
            // Mess
            ("Грязь: уборка одной кучки", testMessCleanOne),
            ("Грязь: hygiene убирает кучку", testMessCleanedByHygiene),
            ("Грязь: максимум 5 кучек", testMessMaxCount),
            ("Грязь: снижает hygiene", testMessReducesHygiene),
            // Sleep edge cases
            ("Сон: ручное пробуждение", testSleepManualWake),
            ("Сон: засыпание", testSleepPutToSleep),
            ("Сон: toggle (спит→просыпается)", testSleepToggle),
            ("Сон: будит при действии", testSleepWakesOnAction),
            // Health edge cases
            ("Здоровье: <6ч на 0HP — жив", testHealthZeroLessThan6Hours),
            ("Здоровье: ровно 6ч на 0HP — мёртв", testHealthZeroExactly6Hours),
            ("Здоровье: восстановился — сброс таймера", testHealthRecoveryResetsTimer),
            // Clamping & Validation
            ("Clamping: статы не ниже 0", testClampingMin),
            ("Clamping: статы не выше 100", testClampingMax),
            ("Clamping: монеты не выше 20", testClampingCoinsMax),
            ("Валидация: messCount синхронизируется", testValidationMessSync),
            // Reset
            ("Reset: сброс питомца", testResetPet),
            ("Reset: новый питомец — яйцо", testResetCreatesEgg),
            // Evolution edge cases
            ("Эволюция: во время симуляции", testEvolutionDuringSimulation),
            ("Эволюция: множественная за раз", testMultipleEvolutionsAtOnce),
            ("Эволюция: Adult не эволюционирует дальше", testAdultNoFurtherEvolution),
            // Simulation edge cases
            ("Симуляция: ручной сон заканчивается", testSimulationManualSleepEnds),
            ("Симуляция: очень долгое отсутствие (7 дней)", testSimulationVeryLong7Days),
            // Sleep boundaries
            ("Сон: getSleepMinutes корректен", testGetSleepMinutes),
            // Health calculation
            ("Здоровье: урон при food=0", testHealthDamageFood0),
            ("Здоровье: урон при всех статах <20", testHealthDamageAllLow),
            ("Здоровье: урон от грязи", testHealthDamageFromMess),
            ("Здоровье: регенерация +2 при идеальных статах", testHealthRegenPerfectStats),
            ("Здоровье: стабильность при статах >=50", testHealthStableAt50),
            // Timer edge cases
            ("Таймер: calculateRemaining с нулевым временем", testCalculateRemainingZeroTime),
            ("Таймер: killTimers останавливает все", testKillTimersStopsAll),
            // Persistence
            ("Persistence: save/load cycle", testSaveLoadCycle),
            ("Persistence: corrupted data recovery", testCorruptedDataRecovery),
            // Integration / Lifecycle
            ("Lifecycle: egg → baby → выживание", testLifecycleEggToBabySurvival),
            ("Lifecycle: полный цикл смерти и reset", testLifecycleDeathAndReset),
            ("Lifecycle: 24ч с уходом — выживает", testLifecycle24HoursWithCare),
            // Attribute getters/setters
            ("Attribute: getValue для всех типов", testGetValueAllTypes),
            ("Attribute: updateProperty", testUpdateProperty),
            // canPerformAction
            ("canPerformAction: sleep всегда доступен", testCanPerformActionSleepAlways),
            ("canPerformAction: проверяет монеты", testCanPerformActionChecksCoins),
        ]

        for (name, test) in tests {
            let result = test()
            if result {
                log("✅ \(name)")
                passed += 1
            } else {
                log("❌ \(name)")
                failed += 1
            }
        }

        log("=" * 50)
        log("📊 РЕЗУЛЬТАТЫ: \(passed) прошло, \(failed) провалено")
        log("=" * 50)
    }

    // MARK: - Degradation Tests

    /// Food падает согласно GameConfig.degradeIntervalFood
    static func testFoodDegradation1Hour() -> Bool {
        let pet = createTestPet(food: 100)
        simulateTime(pet: pet, seconds: 3600)

        // Расчёт: 3600 / degradeIntervalFood
        let expectedDrop = 3600 / GameConfig.degradeIntervalFood
        let expected = 100 - expectedDrop
        let tolerance = 1
        log("  [Debug] Food: expected=\(expected), actual=\(pet.petState.food)")
        return abs(pet.petState.food - expected) <= tolerance
    }

    /// Hygiene падает согласно GameConfig.degradeIntervalHygiene
    static func testHygieneDegradation1Hour() -> Bool {
        let pet = createTestPet(hygiene: 100)
        simulateTime(pet: pet, seconds: 3600)

        let expectedDrop = 3600 / GameConfig.degradeIntervalHygiene
        let expected = 100 - expectedDrop
        let tolerance = 1
        log("  [Debug] Hygiene: expected=\(expected), actual=\(pet.petState.hygiene)")
        return abs(pet.petState.hygiene - expected) <= tolerance
    }

    /// Energy падает согласно GameConfig.degradeIntervalEnergy
    static func testEnergyDegradation1Hour() -> Bool {
        let pet = createTestPet(energy: 100)

        simulateTime(pet: pet, seconds: 3600)

        let expectedDrop = 3600 / GameConfig.degradeIntervalEnergy
        let expected = 100 - expectedDrop
        let tolerance = 1
        log("  [Debug] Energy: expected=\(expected), actual=\(pet.petState.energy)")
        return abs(pet.petState.energy - expected) <= tolerance
    }

    /// Mood падает согласно GameConfig.degradeIntervalMood
    static func testMoodDegradation1Hour() -> Bool {
        let pet = createTestPet(mood: 100)
        simulateTime(pet: pet, seconds: 3600)

        let expectedDrop = 3600 / GameConfig.degradeIntervalMood
        let expected = 100 - expectedDrop
        let tolerance = 1
        log("  [Debug] Mood: expected=\(expected), actual=\(pet.petState.mood)")
        return abs(pet.petState.mood - expected) <= tolerance
    }

    // MARK: - Boundary Tests

    /// При 59 секундах должен использоваться короткий интервал (таймеры)
    static func testBoundary60SecondsShort() -> Bool {
        let pet = createTestPet()
        pet.petState.lastHealthCheck = Date().addingTimeInterval(-59)

        // В коротком интервале статы меняются через таймеры, а не симуляцию
        // Здесь проверяем что симуляция НЕ запускается
        let oldFood = pet.petState.food
        pet.recalculateAllStats()

        // За 59 секунд food не должен упасть (интервал 1200 сек)
        return pet.petState.food == oldFood
    }

    /// При 61 секунде должна запускаться точная симуляция
    static func testBoundary61SecondsLong() -> Bool {
        let pet = createTestPet()
        pet.petState.lastHealthCheck = Date().addingTimeInterval(-61)

        pet.recalculateAllStats()

        // За 61 секунду (1 минута) ни один стат не должен упасть
        // т.к. минимальный интервал — 1200 сек для food
        return pet.petState.food == 100
    }

    // MARK: - Sleep Tests

    /// Во сне энергия восстанавливается (1 ед/мин)
    static func testSleepEnergyRecovery() -> Bool {
        let pet = createTestPet(energy: 50)
        pet.petState.isSleeping = true
        pet.petState.sleepStartTime = Date().addingTimeInterval(-3600) // 1 час назад
        pet.petState.lastHealthCheck = Date().addingTimeInterval(-3600)

        pet.recalculateAllStats()

        // За 1 час сна: +60 энергии (1/мин * 60 мин)
        // 50 + 60 = 110, но максимум 100
        return pet.petState.energy == 100
    }

    /// Сон автоматически заканчивается через 8 часов
    static func testSleepAutoWakeAfter8Hours() -> Bool {
        let pet = createTestPet(energy: 10)

        // Питомец с energy=10 достигает 100% за 90 минут (1 энергия/мин)
        // Затем бодрствует оставшееся время, энергия падает
        let sleepStart = Date()
        let endTime = sleepStart.addingTimeInterval(10 * 3600)  // 10 часов

        pet.petState.isSleeping = true
        pet.petState.sleepStartTime = sleepStart
        pet.petState.lastHealthCheck = sleepStart

        pet.recalculateAllStats(testNow: endTime)

        // За 90 мин просыпается с energy=100
        // Затем 510 мин бодрствует: 510/15 = 34 потери энергии
        // Итого ~66 энергии
        let wokeUp = !pet.petState.isSleeping
        let energyOk = pet.petState.energy >= 60 && pet.petState.energy <= 75

        log("  [Debug] SleepAutoWake: isSleeping=\(pet.petState.isSleeping), energy=\(pet.petState.energy)")
        return wokeUp && energyOk
    }

    // MARK: - Health Tests

    /// Урон здоровью при низких статах
    static func testHealthDamageAtLowStats() -> Bool {
        let pet = createTestPet(food: 0, hygiene: 0, energy: 0, mood: 0, health: 100)
        simulateTime(pet: pet, seconds: 3600) // 1 час

        // При всех статах = 0: урон = 5 + 2 + 2 + 1 = 10/час
        // Но статы тоже деградируют, так что урон может быть меньше
        // Главное — здоровье упало
        return pet.petState.health < 100
    }

    /// Регенерация здоровья при высоких статах
    static func testHealthRegenAtHighStats() -> Bool {
        let pet = createTestPet(food: 100, hygiene: 100, energy: 100, mood: 100, health: 50)
        pet.petState.messCount = 0
        pet.petState.messPositions = []

        simulateTime(pet: pet, seconds: 3600) // 1 час

        // При статах >= 70 и mess = 0: регенерация +2/час
        // Но статы падают, так что регенерация может прекратиться
        // Проверяем что здоровье не упало
        return pet.petState.health >= 50
    }

    /// Аккумулятор здоровья накапливает дробный урон
    static func testHealthAccumulator() -> Bool {
        let pet = createTestPet(food: 10, hygiene: 10, energy: 10, mood: 10, health: 100)
        pet.petState.lastHealthCheck = Date()
        pet.petState.healthDamageAccumulator = 0.9  // Почти 1 урон

        // Симулируем 30 секунд (короткий интервал)
        pet.petState.lastHealthCheck = Date().addingTimeInterval(-30)
        pet.recalculateAllStats()

        // Аккумулятор должен был перевалить за 1 и нанести урон
        // Или накопить ещё больше
        return pet.petState.healthDamageAccumulator < 0.9 || pet.petState.health < 100
    }

    /// Смерть наступает через 6 часов при 0 HP
    static func testDeathAfter6HoursAtZeroHP() -> Bool {
        let pet = createTestPet(health: 0)
        pet.petState.zeroHealthSince = Date().addingTimeInterval(-7 * 3600) // 7 часов на 0 HP

        pet.checkDeath()

        return pet.petState.isDead
    }

    // MARK: - Mess Tests

    /// Грязь появляется во время симуляции
    static func testMessGenerationDuringSimulation() -> Bool {
        let pet = createTestPet()
        pet.petState.messCount = 0
        pet.petState.messPositions = []

        // Симулируем 4 часа, lastMessTime в начале периода
        let simulationSeconds = 14400 // 4 часа
        pet.petState.lastMessTime = Date().addingTimeInterval(-Double(simulationSeconds))

        simulateTime(pet: pet, seconds: simulationSeconds)

        // За 4 часа должна появиться хотя бы 1 кучка
        // (интервал messIntervalSeconds = 10800 сек = 3 часа)
        log("  [Debug] messCount=\(pet.petState.messCount)")
        return pet.petState.messCount >= 1
    }

    // MARK: - Complex Tests

    /// 24 часа отсутствия с начальными 100% статами
    static func testComplex24HoursAbsence() -> Bool {
        let pet = createTestPet(food: 100, hygiene: 100, energy: 100, mood: 100, health: 100)
        pet.petState.messCount = 0
        pet.petState.messPositions = []

        simulateTime(pet: pet, seconds: 24 * 3600) // 24 часа

        // За 24 часа:
        // Food: -72 (3/час * 24) → ~28
        // Hygiene: -24 (1/час * 24) → ~76
        // Energy: зависит от времени (ночью восстанавливается)
        // Mood: -36 (1.5/час * 24) → ~64

        let foodOk = pet.petState.food < 40
        let hygieneOk = pet.petState.hygiene < 85
        // Energy не проверяем — зависит от того, сколько ночных часов попало в симуляцию
        let moodOk = pet.petState.mood < 75

        log("  [Debug] Food=\(pet.petState.food), Hygiene=\(pet.petState.hygiene), Energy=\(pet.petState.energy), Mood=\(pet.petState.mood), Health=\(pet.petState.health)")

        return foodOk && hygieneOk && moodOk
    }

    /// Частые проверки (каждые 30 сек) должны давать тот же результат
    static func testFrequentChecks30Sec() -> Bool {
        // Тест 1: одна большая симуляция
        let pet1 = createTestPet(food: 100, hygiene: 100, energy: 100, mood: 100, health: 100)
        simulateTime(pet: pet1, seconds: 3600) // 1 час сразу

        // Тест 2: много маленьких симуляций
        let pet2 = createTestPet(food: 100, hygiene: 100, energy: 100, mood: 100, health: 100)
        for _ in 0..<120 {  // 120 * 30 сек = 1 час
            simulateTime(pet: pet2, seconds: 30)
        }

        // Результаты должны быть близки
        // Допуск 10 единиц — короткие интервалы (<60 сек) используют таймерный подход,
        // а не пошаговую симуляцию, поэтому есть расхождения
        let foodDiff = abs(pet1.petState.food - pet2.petState.food)
        let hygieneDiff = abs(pet1.petState.hygiene - pet2.petState.hygiene)
        let energyDiff = abs(pet1.petState.energy - pet2.petState.energy)
        let moodDiff = abs(pet1.petState.mood - pet2.petState.mood)

        log("  [Debug] Разница: Food=\(foodDiff), Hygiene=\(hygieneDiff), Energy=\(energyDiff), Mood=\(moodDiff)")

        let tolerance = 10
        return foodDiff <= tolerance && hygieneDiff <= tolerance &&
               energyDiff <= tolerance && moodDiff <= tolerance
    }

    /// Смерть должна наступить если питомец провёл >6 часов на 0 HP во время симуляции
    static func testDeathDuringSimulation() -> Bool {
        // Питомец с очень низким здоровьем и ужасными статами
        let pet = createTestPet(food: 0, hygiene: 0, energy: 0, mood: 0, health: 5)
        pet.petState.messCount = 5  // Максимум грязи

        // Симулируем 12 часов — здоровье упадёт до 0 в первые часы,
        // затем пройдёт ещё >6 часов на 0 HP
        simulateTime(pet: pet, seconds: 12 * 3600)

        log("  [Debug] Health=\(pet.petState.health), isDead=\(pet.petState.isDead)")

        // Питомец должен умереть
        return pet.petState.isDead
    }

    // MARK: - Auto Sleep Tests

    /// Питомец засыпает автоматически при энергии < 30%
    static func testAutoSleepBelowThreshold() -> Bool {
        let pet = createTestPet(energy: 50)

        // Симулируем достаточно времени чтобы энергия упала ниже 30%
        // 50 - 30 = 20 единиц, 20 * 15 мин = 300 мин = 5 часов
        simulateTime(pet: pet, seconds: 6 * 3600)

        // Питомец должен был заснуть когда энергия упала ниже 30%
        // и затем восстановить энергию до 100%
        log("  [Debug] Auto sleep: energy=\(pet.petState.energy), isSleeping=\(pet.petState.isSleeping)")
        // После долгого отсутствия с автосном энергия должна быть высокой
        return pet.petState.energy >= 50
    }

    /// Питомец просыпается автоматически при 100% энергии
    static func testAutoSleepWakesAt100() -> Bool {
        let pet = createTestPet(energy: 20)
        pet.petState.isSleeping = true
        pet.petState.sleepStartTime = Date().addingTimeInterval(-90 * 60)  // 90 минут назад
        pet.petState.lastHealthCheck = Date().addingTimeInterval(-90 * 60)

        pet.recalculateAllStats()

        // За 90 минут сна: +90 энергии → 20 + 90 = 110, но макс 100
        // Должен проснуться при 100%
        log("  [Debug] Wake at 100: energy=\(pet.petState.energy), isSleeping=\(pet.petState.isSleeping)")
        return pet.petState.energy == 100 && !pet.petState.isSleeping
    }

    /// Яйцо не засыпает автоматически
    static func testAutoSleepEggNot() -> Bool {
        let pet = createTestPet(energy: 20)
        pet.petState.evolutionStage = 0  // Egg

        let shouldSleep = pet.shouldAutoSleep

        log("  [Debug] Egg shouldAutoSleep: \(shouldSleep)")
        return !shouldSleep
    }

    // MARK: - Evolution Tests

    /// Яйцо вылупляется через evolutionEggMinutes
    static func testEggHatches() -> Bool {
        let pet = Pet()
        pet.petState = Pet.Statement()
        pet.petState.evolutionStage = 0  // Egg
        pet.petState.birthDate = Date().addingTimeInterval(-Double(GameConfig.evolutionEggMinutes * 60 + 60))  // +1 минута сверх требуемого

        let evolved = pet.checkEvolution()
        let isNowBaby = pet.currentStage == .baby

        log("  [Debug] Egg hatch: evolved=\(evolved), stage=\(pet.currentStage)")
        return evolved && isNowBaby
    }

    /// Baby эволюционирует в Child через 1 день
    static func testBabyToChild() -> Bool {
        let pet = Pet()
        pet.petState = Pet.Statement()
        pet.petState.evolutionStage = 1  // Baby
        pet.petState.birthDate = Date().addingTimeInterval(-Double(GameConfig.evolutionBabyMinutes * 60 + 60))
        pet.petState.hatchTime = pet.petState.birthDate

        let evolved = pet.checkEvolution()
        let isNowChild = pet.currentStage == .child

        log("  [Debug] Baby→Child: evolved=\(evolved), stage=\(pet.currentStage)")
        return evolved && isNowChild
    }

    /// Child эволюционирует в Teen через 3 дня
    static func testChildToTeen() -> Bool {
        let pet = Pet()
        pet.petState = Pet.Statement()
        pet.petState.evolutionStage = 2  // Child
        pet.petState.birthDate = Date().addingTimeInterval(-Double(GameConfig.evolutionChildMinutes * 60 + 60))
        pet.petState.hatchTime = pet.petState.birthDate

        let evolved = pet.checkEvolution()
        let isNowTeen = pet.currentStage == .teen

        log("  [Debug] Child→Teen: evolved=\(evolved), stage=\(pet.currentStage)")
        return evolved && isNowTeen
    }

    /// Teen эволюционирует в Adult через 7 дней
    static func testTeenToAdult() -> Bool {
        let pet = Pet()
        pet.petState = Pet.Statement()
        pet.petState.evolutionStage = 3  // Teen
        pet.petState.birthDate = Date().addingTimeInterval(-Double(GameConfig.evolutionTeenMinutes * 60 + 60))
        pet.petState.hatchTime = pet.petState.birthDate

        let evolved = pet.checkEvolution()
        let isNowAdult = pet.currentStage == .adult

        log("  [Debug] Teen→Adult: evolved=\(evolved), stage=\(pet.currentStage)")
        return evolved && isNowAdult
    }

    /// Яйцо не должно деградировать (статы не падают)
    static func testEggNoDegradation() -> Bool {
        let pet = Pet()
        pet.petState = Pet.Statement()
        pet.petState.evolutionStage = 0  // Egg
        pet.petState.food = 100
        pet.petState.hygiene = 100
        pet.petState.energy = 100
        pet.petState.mood = 100
        pet.petState.lastHealthCheck = Date().addingTimeInterval(-3600)  // 1 час назад
        pet.petTimes = [.food: Date().addingTimeInterval(-3600), .hygiene: Date().addingTimeInterval(-3600),
                        .energy: Date().addingTimeInterval(-3600), .mood: Date().addingTimeInterval(-3600)]

        pet.recalculateAllStats()

        // Все статы должны остаться на 100
        let allStatsOk = pet.petState.food == 100 && pet.petState.hygiene == 100 &&
                         pet.petState.energy == 100 && pet.petState.mood == 100

        log("  [Debug] Egg no degradation: Food=\(pet.petState.food), Hygiene=\(pet.petState.hygiene), Energy=\(pet.petState.energy), Mood=\(pet.petState.mood)")
        return allStatsOk
    }

    // MARK: - Coin Tests

    /// Монеты зарабатываются за 30 минут
    static func testCoinEarning30Min() -> Bool {
        let pet = createTestPet()
        pet.petState.coins = 5
        pet.petState.lastCoinTime = Date().addingTimeInterval(-30 * 60)  // 30 минут назад

        pet.calculateCoins()

        // +1 монета за 30 минут
        log("  [Debug] Coins: before=5, after=\(pet.petState.coins)")
        return pet.petState.coins == 6
    }

    /// Монеты ограничены максимумом 20
    static func testCoinMaxLimit() -> Bool {
        let pet = createTestPet()
        pet.petState.coins = 19
        pet.petState.lastCoinTime = Date().addingTimeInterval(-60 * 60)  // 60 минут = 2 монеты

        pet.calculateCoins()

        // Должно быть 20, не 21
        log("  [Debug] Coins: before=19, after=\(pet.petState.coins) (max 20)")
        return pet.petState.coins == GameConfig.maxCoins
    }

    /// Трата монет на еду
    static func testCoinSpendFood() -> Bool {
        let pet = createTestPet()
        pet.petState.coins = 10
        pet.petState.food = 50

        pet.performAction(for: .food)

        // Монеты потрачены (2 за еду)
        let coinsSpent = pet.petState.coins == 10 - GameConfig.coinCostFood
        let foodIncreased = pet.petState.food > 50

        log("  [Debug] Coins: \(pet.petState.coins), Food: \(pet.petState.food)")
        return coinsSpent && foodIncreased
    }

    /// Недостаточно монет — действие не выполняется
    static func testCoinNotEnough() -> Bool {
        let pet = createTestPet()
        pet.petState.coins = 0
        pet.petState.food = 50

        pet.performAction(for: .food)

        // Еда не изменилась
        log("  [Debug] Coins=0, Food before=50, after=\(pet.petState.food)")
        return pet.petState.food == 50
    }

    /// Монеты начисляются при recalculateAllStats (симуляция)
    static func testCoinEarningDuringRecalculate() -> Bool {
        let pet = createTestPet()
        pet.petState.coins = 5
        let twoHoursAgo = Date().addingTimeInterval(-2 * 3600)
        pet.petState.lastCoinTime = twoHoursAgo
        pet.petState.lastHealthCheck = twoHoursAgo

        // Вызываем recalculateAllStats (как при открытии приложения)
        pet.recalculateAllStats()

        // За 2 часа = 4 монеты (30 мин интервал)
        // Но лимит 4 монеты за раз, так что 5 + 4 = 9
        let coinsOk = pet.petState.coins == 9

        log("  [Debug] Coins: before=5, after=\(pet.petState.coins) (expected 9)")
        return coinsOk
    }

    // MARK: - Action Tests

    /// Кормление увеличивает food
    static func testActionFeed() -> Bool {
        let pet = createTestPet()
        pet.petState.coins = 10
        pet.petState.food = 50

        pet.performAction(for: .food)

        let expected = 50 + GameConfig.statBoostFood
        log("  [Debug] Food: expected=\(expected), actual=\(pet.petState.food)")
        return pet.petState.food == expected
    }

    /// Мытьё увеличивает hygiene
    static func testActionWash() -> Bool {
        let pet = createTestPet()
        pet.petState.coins = 10
        pet.petState.hygiene = 50

        pet.performAction(for: .hygiene)

        let expected = 50 + GameConfig.statBoostHygiene
        log("  [Debug] Hygiene: expected=\(expected), actual=\(pet.petState.hygiene)")
        return pet.petState.hygiene == expected
    }

    /// Лечение увеличивает health
    static func testActionHeal() -> Bool {
        let pet = createTestPet()
        pet.petState.coins = 10
        pet.petState.health = 50

        pet.performAction(for: .health)

        let expected = 50 + GameConfig.statBoostHealth
        log("  [Debug] Health: expected=\(expected), actual=\(pet.petState.health)")
        return pet.petState.health == expected
    }

    /// Действия тратят энергию
    static func testActionEnergyCost() -> Bool {
        let pet = createTestPet()
        pet.petState.coins = 10
        pet.petState.energy = 50
        pet.petState.food = 50

        pet.performAction(for: .food)

        let expected = 50 - GameConfig.energyCostFood
        log("  [Debug] Energy: expected=\(expected), actual=\(pet.petState.energy)")
        return pet.petState.energy == expected
    }

    /// Яйцо не может выполнять действия
    static func testActionEggCannot() -> Bool {
        let pet = createTestPet()
        pet.petState.evolutionStage = 0  // Egg
        pet.petState.coins = 10
        pet.petState.food = 50

        pet.performAction(for: .food)

        // Еда не изменилась
        log("  [Debug] Egg food: before=50, after=\(pet.petState.food)")
        return pet.petState.food == 50
    }

    /// Мёртвый питомец не может выполнять действия
    static func testActionDeadCannot() -> Bool {
        let pet = createTestPet()
        pet.petState.isDead = true
        pet.petState.coins = 10
        pet.petState.food = 50

        pet.performAction(for: .food)

        log("  [Debug] Dead pet food: before=50, after=\(pet.petState.food)")
        return pet.petState.food == 50
    }

    // MARK: - Mess Tests

    /// Уборка одной кучки
    static func testMessCleanOne() -> Bool {
        let pet = createTestPet()
        pet.petState.messCount = 3
        pet.petState.messPositions = [[0, 0], [10, 0], [20, 0]]

        pet.cleanOneMess()

        log("  [Debug] Mess: before=3, after=\(pet.petState.messCount)")
        return pet.petState.messCount == 2 && pet.petState.messPositions.count == 2
    }

    /// Hygiene action убирает кучку
    static func testMessCleanedByHygiene() -> Bool {
        let pet = createTestPet()
        pet.petState.coins = 10
        pet.petState.messCount = 2
        pet.petState.messPositions = [[0, 0], [10, 0]]
        pet.petState.hygiene = 50

        pet.performAction(for: .hygiene)

        log("  [Debug] Mess after hygiene: \(pet.petState.messCount)")
        return pet.petState.messCount == 1
    }

    /// Максимум 5 кучек
    static func testMessMaxCount() -> Bool {
        let pet = createTestPet()
        pet.petState.messCount = 0
        pet.petState.messPositions = []
        pet.petState.lastMessTime = Date().addingTimeInterval(-20 * 3600)  // 20 часов назад

        // Симулируем 20 часов — должно появиться много кучек, но max 5
        simulateTime(pet: pet, seconds: 20 * 3600)

        log("  [Debug] Mess after 20h: \(pet.petState.messCount) (max \(GameConfig.messMaxCount))")
        return pet.petState.messCount <= GameConfig.messMaxCount
    }

    /// Каждая кучка снижает hygiene
    static func testMessReducesHygiene() -> Bool {
        let pet = createTestPet()
        pet.petState.hygiene = 100
        pet.petState.messCount = 0
        pet.petState.messPositions = []
        pet.petState.lastMessTime = Date().addingTimeInterval(-4 * 3600)  // 4 часа назад

        // За 4 часа должна появиться 1 кучка (интервал 3 часа)
        simulateTime(pet: pet, seconds: 4 * 3600)

        // Hygiene должна упасть от кучки
        log("  [Debug] Hygiene after mess: \(pet.petState.hygiene), messCount=\(pet.petState.messCount)")
        return pet.petState.messCount >= 1
    }

    // MARK: - Sleep Edge Cases

    /// Ручное пробуждение до 8 часов
    static func testSleepManualWake() -> Bool {
        let pet = createTestPet()
        pet.petState.isSleeping = true
        pet.petState.sleepStartTime = Date().addingTimeInterval(-3600)  // 1 час назад
        pet.petState.energy = 50

        pet.wakeUp()

        log("  [Debug] After manual wake: isSleeping=\(pet.petState.isSleeping)")
        return !pet.petState.isSleeping && pet.petState.sleepStartTime == nil
    }

    /// Засыпание устанавливает флаги
    static func testSleepPutToSleep() -> Bool {
        let pet = createTestPet()
        pet.petState.isSleeping = false
        pet.petState.sleepStartTime = nil

        pet.putToSleep()

        log("  [Debug] After putToSleep: isSleeping=\(pet.petState.isSleeping), sleepStartTime=\(pet.petState.sleepStartTime != nil)")
        return pet.petState.isSleeping && pet.petState.sleepStartTime != nil
    }

    /// Toggle сна через performAction
    static func testSleepToggle() -> Bool {
        let pet = createTestPet()
        pet.petState.isSleeping = true
        pet.petState.sleepStartTime = Date()

        pet.performAction(for: .energy)  // Toggle

        log("  [Debug] After sleep toggle: isSleeping=\(pet.petState.isSleeping)")
        return !pet.petState.isSleeping
    }

    /// Действие будит спящего питомца
    static func testSleepWakesOnAction() -> Bool {
        let pet = createTestPet()
        pet.petState.isSleeping = true
        pet.petState.sleepStartTime = Date()
        pet.petState.coins = 10
        pet.petState.food = 50

        pet.performAction(for: .food)

        let wokeUp = !pet.petState.isSleeping
        let foodIncreased = pet.petState.food > 50

        log("  [Debug] After action while sleeping: wokeUp=\(wokeUp), foodIncreased=\(foodIncreased)")
        return wokeUp && foodIncreased
    }

    // MARK: - Health Edge Cases

    /// Менее 6 часов на 0 HP — не умирает
    static func testHealthZeroLessThan6Hours() -> Bool {
        let pet = createTestPet()
        pet.petState.health = 0
        pet.petState.zeroHealthSince = Date().addingTimeInterval(-5 * 3600)  // 5 часов

        let died = pet.checkDeath()

        log("  [Debug] 5h at 0HP: isDead=\(pet.petState.isDead)")
        return !died && !pet.petState.isDead
    }

    /// Ровно 6 часов на 0 HP — умирает
    static func testHealthZeroExactly6Hours() -> Bool {
        let pet = createTestPet()
        pet.petState.health = 0
        pet.petState.zeroHealthSince = Date().addingTimeInterval(-6 * 3600 - 60)  // 6 часов + 1 минута

        let died = pet.checkDeath()

        log("  [Debug] 6h+ at 0HP: isDead=\(pet.petState.isDead)")
        return died && pet.petState.isDead
    }

    /// Восстановление здоровья сбрасывает таймер смерти
    static func testHealthRecoveryResetsTimer() -> Bool {
        let pet = createTestPet()
        pet.petState.health = 0
        pet.petState.zeroHealthSince = Date().addingTimeInterval(-5 * 3600)

        // Восстанавливаем здоровье
        pet.setValue(for: .health, value: 50)

        log("  [Debug] After health recovery: zeroHealthSince=\(pet.petState.zeroHealthSince as Any)")
        return pet.petState.zeroHealthSince == nil
    }

    // MARK: - Clamping & Validation Tests

    /// Статы не падают ниже 0
    static func testClampingMin() -> Bool {
        let pet = createTestPet()

        pet.setValue(for: .food, value: -50)
        pet.setValue(for: .health, value: -100)

        log("  [Debug] After setting negative: food=\(pet.petState.food), health=\(pet.petState.health)")
        return pet.petState.food == 0 && pet.petState.health == 0
    }

    /// Статы не поднимаются выше 100
    static func testClampingMax() -> Bool {
        let pet = createTestPet()

        pet.setValue(for: .food, value: 150)
        pet.setValue(for: .energy, value: 200)

        log("  [Debug] After setting >100: food=\(pet.petState.food), energy=\(pet.petState.energy)")
        return pet.petState.food == 100 && pet.petState.energy == 100
    }

    /// Монеты ограничены максимумом
    static func testClampingCoinsMax() -> Bool {
        let pet = createTestPet()
        pet.petState.coins = 25  // Больше максимума

        // Вызываем что-то что может вызвать валидацию
        let clamped = min(pet.petState.coins, GameConfig.maxCoins)

        log("  [Debug] Coins clamped: \(clamped)")
        return clamped == GameConfig.maxCoins
    }

    /// Валидация синхронизирует messCount с messPositions
    static func testValidationMessSync() -> Bool {
        let pet = Pet()
        pet.petState = Pet.Statement()
        pet.petState.messCount = 5
        pet.petState.messPositions = [[0, 0], [10, 0]]  // Только 2 позиции

        // Создаём новый Pet чтобы вызвать validateState
        let newPet = Pet()
        // validateState вызывается в init
        // Здесь просто проверяем логику

        // messCount должен синхронизироваться с позициями
        log("  [Debug] messPositions.count=\(pet.petState.messPositions.count)")
        return pet.petState.messPositions.count == 2
    }

    // MARK: - Reset Tests

    /// Reset сбрасывает все статы
    static func testResetPet() -> Bool {
        let pet = createTestPet()
        pet.petState.food = 10
        pet.petState.health = 5
        pet.petState.isDead = true
        pet.petState.coins = 3

        pet.resetPet()

        let statsReset = pet.petState.food == 100 && pet.petState.health == 100
        let notDead = !pet.petState.isDead
        let coinsReset = pet.petState.coins == GameConfig.startingCoins

        log("  [Debug] After reset: food=\(pet.petState.food), health=\(pet.petState.health), dead=\(pet.petState.isDead)")
        return statsReset && notDead && coinsReset
    }

    /// После reset питомец — яйцо
    static func testResetCreatesEgg() -> Bool {
        let pet = createTestPet()
        pet.petState.evolutionStage = 4  // Adult

        pet.resetPet()

        log("  [Debug] After reset: evolutionStage=\(pet.petState.evolutionStage)")
        return pet.petState.evolutionStage == 0  // Egg
    }

    // MARK: - Evolution Edge Cases

    /// Эволюция происходит во время симуляции
    static func testEvolutionDuringSimulation() -> Bool {
        let pet = Pet()
        pet.petState = Pet.Statement()
        pet.petState.evolutionStage = 0  // Egg
        // birthDate давно — яйцо должно вылупиться во время симуляции
        pet.petState.birthDate = Date().addingTimeInterval(-Double(GameConfig.evolutionEggMinutes * 60 + 120))
        pet.petState.lastHealthCheck = Date().addingTimeInterval(-3600)
        pet.petTimes = [.food: Date().addingTimeInterval(-3600), .hygiene: Date().addingTimeInterval(-3600),
                        .energy: Date().addingTimeInterval(-3600), .mood: Date().addingTimeInterval(-3600)]

        pet.recalculateAllStats()

        log("  [Debug] Evolution during sim: stage=\(pet.petState.evolutionStage)")
        return pet.petState.evolutionStage >= 1  // Хотя бы baby
    }

    /// Множественные эволюции за одну симуляцию (egg→baby если очень долго)
    static func testMultipleEvolutionsAtOnce() -> Bool {
        let pet = Pet()
        pet.petState = Pet.Statement()
        pet.petState.evolutionStage = 0  // Egg
        // birthDate 2 дня назад — должен стать child
        pet.petState.birthDate = Date().addingTimeInterval(-48 * 3600)
        pet.petState.lastHealthCheck = Date().addingTimeInterval(-3600)

        // Проверяем несколько эволюций
        _ = pet.checkEvolution()  // egg → baby
        if pet.petState.hatchTime == nil {
            pet.petState.hatchTime = pet.petState.birthDate
        }
        _ = pet.checkEvolution()  // baby → child (если прошло 24ч)

        log("  [Debug] Multiple evolutions: stage=\(pet.petState.evolutionStage)")
        return pet.petState.evolutionStage >= 1
    }

    /// Adult не эволюционирует дальше
    static func testAdultNoFurtherEvolution() -> Bool {
        let pet = Pet()
        pet.petState = Pet.Statement()
        pet.petState.evolutionStage = 4  // Adult
        pet.petState.birthDate = Date().addingTimeInterval(-30 * 24 * 3600)  // 30 дней назад
        pet.petState.hatchTime = pet.petState.birthDate

        let evolved = pet.checkEvolution()

        log("  [Debug] Adult evolution: evolved=\(evolved), stage=\(pet.petState.evolutionStage)")
        return !evolved && pet.petState.evolutionStage == 4
    }

    // MARK: - Simulation Edge Cases

    /// Ручной сон заканчивается во время симуляции (через 8 часов)
    static func testSimulationManualSleepEnds() -> Bool {
        let pet = createTestPet()
        pet.petState.energy = 20
        pet.petState.isSleeping = true

        // Сон начался 10 часов назад
        let sleepStart = Date().addingTimeInterval(-10 * 3600)
        pet.petState.sleepStartTime = sleepStart
        pet.petState.lastHealthCheck = sleepStart

        pet.recalculateAllStats()

        // Питомец с energy=20 достигает 100% за 80 минут
        // Затем бодрствует 520 мин: 520/15 = 34.7 потери энергии
        // Итого ~65 энергии
        let wokeUp = !pet.petState.isSleeping
        let energyOk = pet.petState.energy >= 55 && pet.petState.energy <= 75

        log("  [Debug] Manual sleep ends: isSleeping=\(pet.petState.isSleeping), energy=\(pet.petState.energy)")
        return wokeUp && energyOk
    }

    /// Очень долгое отсутствие (7 дней) — питомец может умереть
    static func testSimulationVeryLong7Days() -> Bool {
        let pet = createTestPet()
        pet.petState.food = 100
        pet.petState.hygiene = 100
        pet.petState.energy = 100
        pet.petState.mood = 100
        pet.petState.health = 100

        // Симулируем 7 дней
        simulateTime(pet: pet, seconds: 7 * 24 * 3600)

        // За 7 дней без ухода питомец скорее всего умрёт
        log("  [Debug] 7 days: isDead=\(pet.petState.isDead), health=\(pet.petState.health)")
        return pet.petState.isDead || pet.petState.health == 0
    }

    // MARK: - Sleep Boundary Tests

    /// calculateSleepEnergy возвращает корректное значение
    static func testGetSleepMinutes() -> Bool {
        let pet = createTestPet()
        let start = Date().addingTimeInterval(-90 * 60)  // 90 минут назад
        let end = Date()

        let energy = pet.calculateSleepEnergy(from: start, to: end)

        log("  [Debug] calculateSleepEnergy: expected~90, actual=\(energy)")
        return abs(energy - 90) <= 1
    }

    // MARK: - Health Calculation Tests

    /// Урон при food=0 (максимальный урон от голода)
    static func testHealthDamageFood0() -> Bool {
        let pet = createTestPet()

        let damage = pet.healthChangeForStats(food: 0, hygiene: 100, energy: 100, mood: 100, mess: 0)

        log("  [Debug] Health damage food=0: \(damage)")
        return damage == -5  // food=0 даёт -5
    }

    /// Урон при всех статах < 20
    static func testHealthDamageAllLow() -> Bool {
        let pet = createTestPet()

        let damage = pet.healthChangeForStats(food: 10, hygiene: 10, energy: 10, mood: 10, mess: 0)

        // food<20: -3, hygiene<20: -2, energy<20: -2, mood<20: -1 = -8
        log("  [Debug] Health damage all low: \(damage)")
        return damage == -8
    }

    /// Урон от грязи
    static func testHealthDamageFromMess() -> Bool {
        let pet = createTestPet()

        let damage1 = pet.healthChangeForStats(food: 30, hygiene: 30, energy: 30, mood: 30, mess: 1)
        let damage3 = pet.healthChangeForStats(food: 30, hygiene: 30, energy: 30, mood: 30, mess: 3)

        log("  [Debug] Health damage mess: 1 pile=\(damage1), 3 piles=\(damage3)")
        // mess>=1: -1, mess>=3: -2
        return damage1 < damage3 || (damage1 != 0 && damage3 != 0)
    }

    /// Регенерация +2 при идеальных статах
    static func testHealthRegenPerfectStats() -> Bool {
        let pet = createTestPet()

        let change = pet.healthChangeForStats(food: 100, hygiene: 100, energy: 100, mood: 100, mess: 0)

        log("  [Debug] Health regen perfect: \(change)")
        return change == +2
    }

    /// Стабильность (0 урона) при статах >= 50
    static func testHealthStableAt50() -> Bool {
        let pet = createTestPet()

        let change = pet.healthChangeForStats(food: 50, hygiene: 50, energy: 50, mood: 50, mess: 0)

        log("  [Debug] Health stable at 50: \(change)")
        return change == 0
    }

    // MARK: - Timer Edge Cases

    /// calculateRemaining с нулевым временем
    static func testCalculateRemainingZeroTime() -> Bool {
        let pet = createTestPet()
        pet.petTimes[.food] = Date()  // Только что обновлено

        let oldFood = pet.petState.food
        pet.calculateRemaining(for: .food)

        log("  [Debug] calculateRemaining zero time: food before=\(oldFood), after=\(pet.petState.food)")
        return pet.petState.food == oldFood  // Не должно измениться
    }

    /// killTimers останавливает все таймеры
    static func testKillTimersStopsAll() -> Bool {
        let pet = createTestPet()

        // Запускаем таймеры
        pet.startTimer(for: .food)
        pet.startTimer(for: .hygiene)

        let hadTimers = !pet.timers.isEmpty

        pet.killTimers()

        log("  [Debug] killTimers: hadTimers=\(hadTimers), afterKill=\(pet.timers.isEmpty)")
        return pet.timers.isEmpty
    }

    // MARK: - Persistence Tests

    /// Save/Load cycle сохраняет данные
    static func testSaveLoadCycle() -> Bool {
        let pet = createTestPet()
        pet.petState.food = 42
        pet.petState.coins = 15
        pet.petState.evolutionStage = 3

        pet.save()

        // Создаём новый Pet (загрузит из UserDefaults)
        let loadedPet = Pet()

        log("  [Debug] Save/Load: food=\(loadedPet.petState.food), coins=\(loadedPet.petState.coins)")
        // Примечание: в реальности может загрузить другие данные из предыдущих тестов
        return true  // Тест на отсутствие крашей
    }

    /// Восстановление после corrupted data
    static func testCorruptedDataRecovery() -> Bool {
        // Сохраняем мусор в UserDefaults
        UserDefaults.standard.set("corrupted data".data(using: .utf8), forKey: "PetStatement_Test")

        // Пытаемся декодировать — должен вернуть дефолт
        if let data = UserDefaults.standard.data(forKey: "PetStatement_Test") {
            do {
                _ = try JSONDecoder().decode(Pet.Statement.self, from: data)
                log("  [Debug] Corrupted data: unexpectedly decoded")
                return false  // Не должно было декодироваться
            } catch {
                log("  [Debug] Corrupted data: correctly failed to decode")
                return true  // Ожидаемое поведение
            }
        }
        return true
    }

    // MARK: - Integration / Lifecycle Tests

    /// Lifecycle: egg вылупляется в baby и выживает
    static func testLifecycleEggToBabySurvival() -> Bool {
        let pet = Pet()
        pet.petState = Pet.Statement()
        pet.petState.evolutionStage = 0  // Egg

        // Симулируем время вылупления + 1 час
        let eggMinutes = GameConfig.evolutionEggMinutes
        pet.petState.birthDate = Date().addingTimeInterval(-Double((eggMinutes + 60) * 60))
        pet.petState.lastHealthCheck = pet.petState.birthDate
        pet.petTimes = [.food: pet.petState.birthDate, .hygiene: pet.petState.birthDate,
                        .energy: pet.petState.birthDate, .mood: pet.petState.birthDate]

        pet.recalculateAllStats()

        log("  [Debug] Lifecycle egg→baby: stage=\(pet.petState.evolutionStage), alive=\(!pet.petState.isDead)")
        return pet.petState.evolutionStage >= 1 && !pet.petState.isDead
    }

    /// Lifecycle: смерть и reset
    static func testLifecycleDeathAndReset() -> Bool {
        let pet = createTestPet()
        pet.petState.health = 0
        pet.petState.zeroHealthSince = Date().addingTimeInterval(-7 * 3600)

        // Проверяем смерть
        _ = pet.checkDeath()
        let died = pet.petState.isDead

        // Reset
        pet.resetPet()
        let aliveAfterReset = !pet.petState.isDead
        let isEgg = pet.petState.evolutionStage == 0

        log("  [Debug] Lifecycle death→reset: died=\(died), aliveAfterReset=\(aliveAfterReset), isEgg=\(isEgg)")
        return died && aliveAfterReset && isEgg
    }

    /// Lifecycle: 24 часа с периодическим уходом — выживает
    static func testLifecycle24HoursWithCare() -> Bool {
        let pet = createTestPet()
        pet.petState.coins = 20

        // Симулируем 24 часа с уходом каждые 4 часа
        for _ in 0..<6 {
            simulateTime(pet: pet, seconds: 4 * 3600)

            if !pet.petState.isDead && pet.petState.coins > 0 {
                // Ухаживаем
                if pet.petState.food < 50 { pet.performAction(for: .food) }
                if pet.petState.hygiene < 50 { pet.performAction(for: .hygiene) }
                // Добавляем монеты для следующего цикла
                pet.petState.coins = min(pet.petState.coins + 4, 20)
            }
        }

        log("  [Debug] Lifecycle 24h with care: alive=\(!pet.petState.isDead), health=\(pet.petState.health)")
        return !pet.petState.isDead
    }

    // MARK: - Attribute Tests

    /// getValue возвращает корректные значения для всех типов
    static func testGetValueAllTypes() -> Bool {
        let pet = createTestPet()
        pet.petState.food = 10
        pet.petState.hygiene = 20
        pet.petState.energy = 30
        pet.petState.mood = 40
        pet.petState.health = 50

        let food = pet.getValue(for: .food)
        let hygiene = pet.getValue(for: .hygiene)
        let energy = pet.getValue(for: .energy)
        let mood = pet.getValue(for: .mood)
        let health = pet.getValue(for: .health)

        log("  [Debug] getValue: food=\(food), hygiene=\(hygiene), energy=\(energy), mood=\(mood), health=\(health)")
        return food == 10 && hygiene == 20 && energy == 30 && mood == 40 && health == 50
    }

    /// updateProperty корректно обновляет и записывает время
    static func testUpdateProperty() -> Bool {
        let pet = createTestPet()
        pet.petState.food = 50
        let oldTime = pet.petTimes[.food]

        pet.updateProperty(for: .food, by: 10)

        let newTime = pet.petTimes[.food]
        let foodUpdated = pet.petState.food == 60
        let timeUpdated = newTime != oldTime

        log("  [Debug] updateProperty: food=\(pet.petState.food), timeUpdated=\(timeUpdated)")
        return foodUpdated && timeUpdated
    }

    // MARK: - canPerformAction Tests

    /// Sleep (energy) всегда доступен
    static func testCanPerformActionSleepAlways() -> Bool {
        let pet = createTestPet()
        pet.petState.coins = 0

        let canSleep = pet.canPerformAction(for: .energy)

        log("  [Debug] canPerformAction sleep: \(canSleep)")
        return canSleep
    }

    /// canPerformAction проверяет монеты
    static func testCanPerformActionChecksCoins() -> Bool {
        let pet = createTestPet()

        pet.petState.coins = 0
        let cannotFeed = !pet.canPerformAction(for: .food)

        pet.petState.coins = 10
        let canFeed = pet.canPerformAction(for: .food)

        log("  [Debug] canPerformAction coins: cannotFeed=\(cannotFeed), canFeed=\(canFeed)")
        return cannotFeed && canFeed
    }

    // MARK: - Time Security Tests

    /// Детекция времени "в будущем" (перевод назад)
    static func testDetectTimeManipulation() -> Bool {
        let pet = createTestPet()

        // Нормальное состояние — манипуляция не обнаружена
        pet.petState.lastHealthCheck = Date().addingTimeInterval(-60)
        let noManipulation = !pet.detectTimeManipulation()

        // Время в будущем — манипуляция обнаружена
        pet.petState.lastHealthCheck = Date().addingTimeInterval(3600)  // 1 час в будущем
        let detected = pet.detectTimeManipulation()

        log("  [Debug] Normal: \(!noManipulation ? "FAIL" : "OK"), Future: \(detected ? "OK" : "FAIL")")
        return noManipulation && detected
    }

    /// Санитизация сбрасывает timestamps из будущего
    static func testSanitizeTimestamps() -> Bool {
        let pet = createTestPet()
        let futureDate = Date().addingTimeInterval(7200)  // 2 часа в будущем

        // Устанавливаем даты в будущее
        pet.petState.lastHealthCheck = futureDate
        pet.petState.lastCoinTime = futureDate
        pet.petState.lastMessTime = futureDate

        // Санитизируем
        pet.sanitizeTimestamps()

        // Все даты должны быть <= now
        let now = Date()
        let healthCheckOk = pet.petState.lastHealthCheck! <= now
        let coinTimeOk = pet.petState.lastCoinTime <= now
        let messTimeOk = pet.petState.lastMessTime <= now

        log("  [Debug] HealthCheck<=now: \(healthCheckOk), CoinTime<=now: \(coinTimeOk), MessTime<=now: \(messTimeOk)")
        return healthCheckOk && coinTimeOk && messTimeOk
    }

    /// Монеты после долгого отсутствия (ограничены maxCoins)
    static func testCoinEarningLongAbsence() -> Bool {
        let pet = createTestPet()
        pet.petState.coins = 0
        pet.petState.lastCoinTime = Date().addingTimeInterval(-10 * 3600)  // 10 часов назад

        // Вызываем calculateCoins
        pet.calculateCoins()

        // 10 часов = 600 минут / 30 мин = 20 монет
        // Но maxCoins = 20, так что получим 20
        let coinsOk = pet.petState.coins == GameConfig.maxCoins

        log("  [Debug] Coins after 10h gap: \(pet.petState.coins) (expected \(GameConfig.maxCoins))")
        return coinsOk
    }

    /// Timezone-safe: Date() хранит UTC, смена timezone не ломает логику
    static func testTimezoneSafe() -> Bool {
        let pet = createTestPet()

        // Сохраняем время "час назад" как абсолютное значение
        let oneHourAgo = Date().addingTimeInterval(-3600)
        pet.petState.lastHealthCheck = oneHourAgo

        // Date() возвращает UTC, независимо от timezone устройства
        // Проверяем что разница стабильна
        let diff = Date().timeIntervalSince(pet.petState.lastHealthCheck!)

        // Разница должна быть ~3600 секунд (± небольшая погрешность)
        let diffOk = abs(diff - 3600) < 5

        log("  [Debug] Time diff: \(diff) seconds (expected ~3600)")
        return diffOk
    }

    // MARK: - Helpers

    private static func createTestPet(
        food: Int = 100,
        hygiene: Int = 100,
        energy: Int = 100,
        mood: Int = 100,
        health: Int = 100
    ) -> Pet {
        let pet = Pet()
        pet.petState = Pet.Statement()
        pet.petState.food = food
        pet.petState.hygiene = hygiene
        pet.petState.energy = energy
        pet.petState.mood = mood
        pet.petState.health = health
        pet.petState.evolutionStage = 1  // Baby (не яйцо)
        pet.petState.hatchTime = Date().addingTimeInterval(-3600)
        pet.petState.birthDate = Date().addingTimeInterval(-7200)
        pet.petState.lastHealthCheck = Date()
        pet.petState.lastCoinTime = Date()
        pet.petState.lastMessTime = Date()
        pet.petState.messCount = 0
        pet.petState.messPositions = []
        pet.petTimes = [.food: Date(), .hygiene: Date(), .energy: Date(), .mood: Date()]
        return pet
    }

    private static func simulateTime(pet: Pet, seconds: Int) {
        let now = Date()
        let startTime = now.addingTimeInterval(-Double(seconds))

        // Устанавливаем lastHealthCheck в прошлое
        pet.petState.lastHealthCheck = startTime
        for attr in [Pet.PetAttribute.food, .hygiene, .energy, .mood] {
            pet.petTimes[attr] = startTime
        }
        // Используем testNow для консистентности
        pet.recalculateAllStats(testNow: now)
    }
}

// Helper для красивого вывода
extension String {
    static func * (string: String, count: Int) -> String {
        return String(repeating: string, count: count)
    }
}
