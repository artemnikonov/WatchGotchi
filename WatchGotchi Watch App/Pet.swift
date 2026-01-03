import Foundation
import Observation

@Observable
class Pet {
    enum PetAttribute: String, Codable, CaseIterable {
        case food
        case hygiene
        case energy
        case mood
        case health

        var decreaseInterval: Int {
            switch self {
            case .food: return GameConfig.degradeIntervalFood
            case .hygiene: return GameConfig.degradeIntervalHygiene
            case .energy: return GameConfig.degradeIntervalEnergy
            case .mood: return GameConfig.degradeIntervalMood
            case .health: return 0
            }
        }

        var restoreAmount: Int {
            switch self {
            case .food: return GameConfig.statBoostFood
            case .hygiene: return GameConfig.statBoostHygiene
            case .energy: return 0  // Сон обрабатывается отдельно
            case .mood: return GameConfig.statBoostMood
            case .health: return GameConfig.statBoostHealth
            }
        }

        var coinCost: Int {
            switch self {
            case .food: return GameConfig.coinCostFood
            case .hygiene: return GameConfig.coinCostHygiene
            case .energy: return 0  // Сон бесплатный
            case .mood: return GameConfig.coinCostMood
            case .health: return GameConfig.coinCostHealth
            }
        }

        var energyCost: Int {
            switch self {
            case .food: return GameConfig.energyCostFood
            case .hygiene: return GameConfig.energyCostHygiene
            case .energy: return 0  // Сон обрабатывается отдельно
            case .mood: return GameConfig.energyCostMood
            case .health: return GameConfig.energyCostHealth
            }
        }
    }

    // Стадии эволюции (как в оригинале)
    enum EvolutionStage: Int, Codable {
        case egg = 0      // 0 минут (начальное состояние)
        case baby = 1     // После вылупления, 0-1 день
        case child = 2    // 1-3 дня
        case teen = 3     // 3-7 дней
        case adult = 4    // 7+ дней

        var name: String {
            switch self {
            case .egg: return "Egg"
            case .baby: return "Baby"
            case .child: return "Child"
            case .teen: return "Teen"
            case .adult: return "Adult"
            }
        }

        var ageRequirementHours: Int {
            switch self {
            case .egg: return 0
            case .baby: return 0        // Сразу после hatch
            case .child: return 24      // 1 день
            case .teen: return 72       // 3 дня
            case .adult: return 168     // 7 дней
            }
        }
    }

    struct Statement: Codable {
        var food: Int = 100
        var hygiene: Int = 100
        var energy: Int = 100
        var mood: Int = 100
        var health: Int = 100
        var birthDate: Date = .now
        var zeroHealthSince: Date? = nil
        var isSleeping: Bool = false
        var sleepStartTime: Date? = nil
        var manualWakeUpTime: Date? = nil  // Защита от немедленного автосна после ручного пробуждения
        var isDead: Bool = false
        var lastHealthCheck: Date? = nil  // Для постепенного урона здоровья
        var healthDamageAccumulator: Double = 0  // Накопленный дробный урон здоровья

        // Для эволюции (классика!)
        var evolutionStage: Int = 0  // 0=egg, 1=baby, 2=child, 3=teen, 4=adult
        var hatchTime: Date? = nil   // Когда вылупился

        // Для грязи (poop механика)
        var messCount: Int = 0       // 0-4 кучки
        var messPositions: [[Double]] = []  // Позиции кучек [[x, y], ...]
        var lastMessTime: Date = .now

        // Система ресурсов
        var coins: Int = GameConfig.startingCoins
        var lastCoinTime: Date = .now
    }

    var petState: Statement {
        didSet {
            save()
        }
    }

    /// Триггер для эффекта монеток (увеличивается когда заработаны монеты)
    var coinEarnedTrigger: Int = 0

    /// Триггер для эффекта эволюции (для дебага)
    var evolutionTrigger: Int = 0

    /// Триггер для эффекта сброса питомца
    var resetTrigger: Int = 0

    var petTimes: [PetAttribute: Date] {
        didSet {
            if let encoded = try? JSONEncoder().encode(petTimes) {
                UserDefaults.standard.set(encoded, forKey: "PetTimes")
            }
        }
    }

    @ObservationIgnored var timers: [PetAttribute: Timer] = [:]

    var ageInDays: Int {
        let components = Calendar.current.dateComponents([.day], from: petState.birthDate, to: Date())
        return components.day ?? 0
    }

    init() {
        // Загрузка состояния питомца
        if let data = UserDefaults.standard.data(forKey: "PetStatement") {
            do {
                petState = try JSONDecoder().decode(Statement.self, from: data)
            } catch {
                #if DEBUG
                print("[Pet] Failed to decode PetStatement: \(error.localizedDescription)")
                if let jsonString = String(data: data, encoding: .utf8) {
                    print("[Pet] Corrupted data: \(jsonString.prefix(500))")
                }
                #endif
                petState = Statement()
            }
        } else {
            petState = Statement()
        }

        // Загрузка времён атрибутов
        if let data = UserDefaults.standard.data(forKey: "PetTimes") {
            do {
                petTimes = try JSONDecoder().decode([PetAttribute: Date].self, from: data)
            } catch {
                #if DEBUG
                print("[Pet] Failed to decode PetTimes: \(error.localizedDescription)")
                #endif
                petTimes = [.food: .now, .hygiene: .now, .energy: .now, .mood: .now]
            }
        } else {
            petTimes = [.food: .now, .hygiene: .now, .energy: .now, .mood: .now]
        }

        validateState()
        sanitizeTimestamps()
    }

    /// Валидация и исправление некорректного состояния после загрузки
    private func validateState() {
        var needsSave = false

        // #3: Синхронизация messCount и messPositions
        if petState.messCount != petState.messPositions.count {
            // Доверяем messPositions как источнику правды
            petState.messCount = min(petState.messPositions.count, GameConfig.messMaxCount)
            // Обрезаем лишние позиции если их больше максимума
            if petState.messPositions.count > GameConfig.messMaxCount {
                petState.messPositions = Array(petState.messPositions.prefix(GameConfig.messMaxCount))
            }
            needsSave = true
        }

        // #6: Валидация evolutionStage (0-4)
        if petState.evolutionStage < 0 || petState.evolutionStage > 4 {
            petState.evolutionStage = max(0, min(petState.evolutionStage, 4))
            needsSave = true
        }

        // #6: Очистка sleepStartTime если не спит
        if !petState.isSleeping && petState.sleepStartTime != nil {
            petState.sleepStartTime = nil
            needsSave = true
        }

        // #6: Clamp всех статов в диапазон 0-100
        let stats = [
            (\Statement.food, petState.food),
            (\Statement.hygiene, petState.hygiene),
            (\Statement.energy, petState.energy),
            (\Statement.mood, petState.mood),
            (\Statement.health, petState.health)
        ]

        for (keyPath, value) in stats {
            if value < 0 || value > 100 {
                let clamped = max(0, min(value, 100))
                switch keyPath {
                case \Statement.food: petState.food = clamped
                case \Statement.hygiene: petState.hygiene = clamped
                case \Statement.energy: petState.energy = clamped
                case \Statement.mood: petState.mood = clamped
                case \Statement.health: petState.health = clamped
                default: break
                }
                needsSave = true
            }
        }

        // #6: Валидация coins
        if petState.coins < 0 || petState.coins > GameConfig.maxCoins {
            petState.coins = max(0, min(petState.coins, GameConfig.maxCoins))
            needsSave = true
        }

        // Сохраняем только если были изменения (без триггера didSet)
        if needsSave {
            if let encoded = try? JSONEncoder().encode(petState) {
                UserDefaults.standard.set(encoded, forKey: "PetStatement")
            }
        }
    }

    func save() {
        if let encoded = try? JSONEncoder().encode(petState) {
            UserDefaults.standard.set(encoded, forKey: "PetStatement")
        }
    }

    func getValue(for attribute: PetAttribute) -> Int {
        switch attribute {
        case .food: return petState.food
        case .hygiene: return petState.hygiene
        case .energy: return petState.energy
        case .mood: return petState.mood
        case .health: return petState.health
        }
    }

    func setValue(for attribute: PetAttribute, value: Int) {
        let clamped = max(0, min(value, 100))
        switch attribute {
        case .food: petState.food = clamped
        case .hygiene: petState.hygiene = clamped
        case .energy: petState.energy = clamped
        case .mood: petState.mood = clamped
        case .health: petState.health = clamped
        }
        trackZeroHealth()
    }

    func updateProperty(for attribute: PetAttribute, by value: Int) {
        let current = getValue(for: attribute)
        setValue(for: attribute, value: current + value)
        petTimes[attribute] = .now
    }

    func performAction(for attribute: PetAttribute) {
        if petState.isDead { return }

        // Яйцо не может выполнять действия!
        if currentStage == .egg {
            return
        }

        // Если питомец спит (ручной сон) и это НЕ кнопка сна — сначала разбудить
        if petState.isSleeping && attribute != .energy {
            wakeUp()
        }

        // Проверка ресурсов (кроме сна) — после пробуждения
        if attribute != .energy && !canPerformAction(for: attribute) {
            return
        }

        if attribute == .energy {
            if petState.isSleeping {
                wakeUp()
            } else {
                putToSleep()
            }
        } else {
            // Тратим ресурсы
            petState.coins -= attribute.coinCost
            petState.energy = max(0, petState.energy - attribute.energyCost)

            updateProperty(for: attribute, by: attribute.restoreAmount)
            startTimer(for: attribute)

            // Hygiene также убирает одну кучку
            if attribute == .hygiene && petState.messCount > 0 {
                cleanOneMess()
                petState.lastMessTime = Date()
            }
        }
    }

    func resetPet() {
        petState = Statement()
        petTimes = [.food: .now, .hygiene: .now, .energy: .now, .mood: .now]
        save()
        resetTrigger += 1
    }

    deinit {
        killTimers()
    }
}
