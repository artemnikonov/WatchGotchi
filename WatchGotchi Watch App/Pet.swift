import Foundation

class Pet: ObservableObject {
    enum PetAttribute: String, Codable, CaseIterable {
        case food
        case hygiene
        case energy
        case mood
        case health

        var decreaseInterval: Int {
            switch self {
            case .food: return 1200     // 20 минут (было 12)
            case .hygiene: return 3600  // 60 минут
            case .energy: return 1800   // 30 минут
            case .mood: return 2400     // 40 минут (было 30)
            case .health: return 0
            }
        }

        var restoreAmount: Int {
            switch self {
            case .food: return 25
            case .hygiene: return 30    // было 25
            case .energy: return 50
            case .mood: return 25       // было 10
            case .health: return 30     // было 20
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
            case .egg: return "Яйцо"
            case .baby: return "Малыш"
            case .child: return "Ребёнок"
            case .teen: return "Подросток"
            case .adult: return "Взрослый"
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
        var lowFoodSince: Date? = nil
        var lowHygieneSince: Date? = nil
        var lowEnergySince: Date? = nil
        var lowMoodSince: Date? = nil
        var zeroHealthSince: Date? = nil
        var isSleeping: Bool = false
        var sleepStartTime: Date? = nil
        var isDead: Bool = false
        var forceAwakeUntil: Date? = nil  // Принудительно разбужен до этого времени
        var lastHealthCheck: Date? = nil  // Для постепенного урона здоровью
        
        // Для эволюции (классика!)
        var evolutionStage: Int = 0  // 0=egg, 1=baby, 2=child, 3=teen, 4=adult
        var hatchTime: Date? = nil   // Когда вылупился
        
        // Для грязи (poop механика)
        var messCount: Int = 0       // 0-4 кучки
        var lastMessTime: Date = .now
    }

    @Published var petState: Statement {
        didSet {
            save()
        }
    }

    var petTimes: [PetAttribute: Date] {
        didSet {
            if let encoded = try? JSONEncoder().encode(petTimes) {
                UserDefaults.standard.set(encoded, forKey: "PetTimes")
            }
        }
    }

    private var timers: [PetAttribute: Timer] = [:]

    var isNightTime: Bool {
        let hour = Calendar.current.component(.hour, from: Date())
        return hour >= 23 || hour < 7
    }

    // Должен ли питомец спать ночью (с учётом принудительного пробуждения)
    var shouldShowNightSleep: Bool {
        guard isNightTime else { return false }

        // Если был принудительно разбужен и время ещё не вышло
        if let forceAwakeUntil = petState.forceAwakeUntil,
           Date() < forceAwakeUntil {
            return false
        }
        return true
    }

    var ageInDays: Int {
        let components = Calendar.current.dateComponents([.day], from: petState.birthDate, to: Date())
        return components.day ?? 0
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: "PetStatement"),
           let loaded = try? JSONDecoder().decode(Statement.self, from: data) {
            petState = loaded
        } else {
            petState = Statement()
        }

        if let data = UserDefaults.standard.data(forKey: "PetTimes"),
           let loaded = try? JSONDecoder().decode([PetAttribute: Date].self, from: data) {
            petTimes = loaded
        } else {
            petTimes = [.food: .now, .hygiene: .now, .energy: .now, .mood: .now]
        }
    }

    private func save() {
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
        trackLowStats()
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

        // Если питомец спит (ручной сон) и это НЕ кнопка сна — разбудить
        if petState.isSleeping && attribute != .energy {
            wakeUp()
        }

        // Если ночь и выполняем действие — принудительно бодрствовать 30 минут
        if isNightTime && attribute != .energy {
            petState.forceAwakeUntil = Date().addingTimeInterval(30 * 60)
        }

        if attribute == .energy {
            if petState.isSleeping {
                wakeUp()
            } else {
                putToSleep()
            }
        } else {
            updateProperty(for: attribute, by: attribute.restoreAmount)
            startTimer(for: attribute)
        }
    }

    func putToSleep() {
        petState.isSleeping = true
        petState.sleepStartTime = .now
    }

    func wakeUp() {
        guard petState.isSleeping, let sleepStart = petState.sleepStartTime else { return }

        let sleepDuration = Date().timeIntervalSince(sleepStart)
        let sleepMinutes = Int(sleepDuration / 60)
        
        // Новая формула: +1 энергия за минуту сна (было +2)
        let energyGained = sleepMinutes * 1
        updateProperty(for: .energy, by: energyGained)

        petState.isSleeping = false
        petState.sleepStartTime = nil
        startTimer(for: .energy)
    }


    private func trackLowStats() {
        let now = Date()

        // Трекаем <20 (критичный порог)
        if petState.food < 20 {
            if petState.lowFoodSince == nil { petState.lowFoodSince = now }
        } else {
            petState.lowFoodSince = nil
        }

        if petState.hygiene < 20 {
            if petState.lowHygieneSince == nil { petState.lowHygieneSince = now }
        } else {
            petState.lowHygieneSince = nil
        }

        if petState.energy < 20 {
            if petState.lowEnergySince == nil { petState.lowEnergySince = now }
        } else {
            petState.lowEnergySince = nil
        }

        if petState.mood < 20 {
            if petState.lowMoodSince == nil { petState.lowMoodSince = now }
        } else {
            petState.lowMoodSince = nil
        }

        if petState.health == 0 {
            if petState.zeroHealthSince == nil { petState.zeroHealthSince = now }
        } else {
            petState.zeroHealthSince = nil
        }
    }

    func checkHealth() {
        let now = Date()

        // Постепенный урон здоровья за время простоя
        if let lastCheck = petState.lastHealthCheck {
            let minutesPassed = Int(now.timeIntervalSince(lastCheck) / 60)

            if minutesPassed > 0 {
                // Базовый урон за час при низких статах
                var damagePerHour = 0

                // +1 урон/час за стат < 50, ещё +2 за стат < 20
                for stat in [petState.food, petState.hygiene, petState.energy, petState.mood] {
                    if stat < 50 { damagePerHour += 1 }
                    if stat < 20 { damagePerHour += 2 }
                }

                // Урон = (урон/час × минуты) / 60
                let totalDamage = (damagePerHour * minutesPassed) / 60
                if totalDamage > 0 {
                    setValue(for: .health, value: petState.health - totalDamage)
                }
            }
        }

        petState.lastHealthCheck = now

        // Смерть: 6 часов на 0 HP
        let deathWindow: TimeInterval = 6 * 60 * 60
        if let since = petState.zeroHealthSince, now.timeIntervalSince(since) > deathWindow {
            petState.isDead = true
        }
    }
    
    // MARK: - Эволюция (классическая механика Tamagotchi)
    
    func hatchEgg() {
        guard petState.evolutionStage == 0 else { return }
        petState.evolutionStage = 1  // Baby
        petState.hatchTime = Date()
    }
    
    @discardableResult
    func checkEvolution() -> Bool {
        var evolved = false
        
        guard let hatchTime = petState.hatchTime else {
            // Если питомец ещё яйцо, пытаемся вылупить
            if petState.evolutionStage == 0 {
                // Яйцо вылупляется через 5 минут после создания
                let eggAge = Date().timeIntervalSince(petState.birthDate)
                if eggAge > 300 {  // 5 минут
                    hatchEgg()
                    evolved = true
                }
            }
            return evolved
        }
        
        let hoursAlive = Int(Date().timeIntervalSince(hatchTime) / 3600)
        
        // Проверяем, нужно ли эволюционировать
        if petState.evolutionStage == 1 && hoursAlive >= 24 {  // Baby → Child (1 день)
            petState.evolutionStage = 2
            evolved = true
        } else if petState.evolutionStage == 2 && hoursAlive >= 72 {  // Child → Teen (3 дня)
            petState.evolutionStage = 3
            evolved = true
        } else if petState.evolutionStage == 3 && hoursAlive >= 168 {  // Teen → Adult (7 дней)
            petState.evolutionStage = 4
            evolved = true
        }
        
        return evolved
    }
    
    var currentStage: EvolutionStage {
        EvolutionStage(rawValue: petState.evolutionStage) ?? .egg
    }
    
    // MARK: - Система грязи (Poop механика)
    
    func checkAndCreateMess() {
        let now = Date()
        let timeSinceLastMess = now.timeIntervalSince(petState.lastMessTime)
        
        // Создавать грязь каждые 2-4 часа случайно
        if timeSinceLastMess > 7200 && petState.messCount < 4 {  // Минимум 2 часа
            let random = Int.random(in: 0..<100)
            // Шанс зависит от hygiene
            let chanceThreshold = petState.hygiene < 50 ? 30 : 15
            
            if random < chanceThreshold {
                petState.messCount += 1
                petState.lastMessTime = now
                
                // Грязь снижает hygiene
                if petState.hygiene > 0 {
                    petState.hygiene -= 5
                }
            }
        }
    }
    
    func cleanMess() {
        if petState.messCount > 0 {
            petState.messCount -= 1
            petState.lastMessTime = Date()
            updateProperty(for: .hygiene, by: 30)
        }
    }

    func startTimer(for attribute: PetAttribute) {
        guard attribute.decreaseInterval > 0 else { return }
        timers[attribute]?.invalidate()

        timers[attribute] = Timer.scheduledTimer(withTimeInterval: TimeInterval(attribute.decreaseInterval), repeats: true) { [weak self] _ in
            self?.updateProperty(for: attribute, by: -1)
        }
    }

    func startTimerWithLag(for attribute: PetAttribute, lag: Int) {
        guard attribute.decreaseInterval > 0 else { return }
        timers[attribute]?.invalidate()

        timers[attribute] = Timer.scheduledTimer(withTimeInterval: TimeInterval(lag), repeats: false) { [weak self] _ in
            self?.updateProperty(for: attribute, by: -1)
            self?.startTimer(for: attribute)
        }
    }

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

        if petState.isSleeping && attribute == .energy {
            return
        }

        // Ночной сон восстанавливает энергию (только если питомец действительно спит ночью)
        if shouldShowNightSleep && attribute == .energy {
            let nightStart = Calendar.current.date(bySettingHour: 23, minute: 0, second: 0, of: Date()) ?? Date()
            let sleepDuration = Date().timeIntervalSince(max(lastUpdateTime, nightStart))

            let energyGained = Int(sleepDuration / 1800) * 2
            if energyGained > 0 {
                updateProperty(for: .energy, by: energyGained)
            }
            return
        }

        let diffInSeconds = Int(Date().timeIntervalSince(lastUpdateTime))
        let spent = diffInSeconds / attribute.decreaseInterval
        let remainder = diffInSeconds % attribute.decreaseInterval

        if spent > 0 {
            updateProperty(for: attribute, by: -spent)
        }

        if remainder == 0 {
            startTimer(for: attribute)
        } else {
            startTimerWithLag(for: attribute, lag: attribute.decreaseInterval - remainder)
        }
    }

    func recalculateAllStats() {
        if petState.isDead { return }

        for attribute in PetAttribute.allCases {
            calculateRemaining(for: attribute)
        }
        checkHealth()
        checkEvolution()
        checkAndCreateMess()
    }

    func killTimers() {
        timers.values.forEach { $0.invalidate() }
        timers.removeAll()
    }

    func resetPet() {
        petState = Statement()
        petTimes = [.food: .now, .hygiene: .now, .energy: .now, .mood: .now]
        save()
    }

    deinit {
        killTimers()
    }
}
