import Foundation

/// Конфигурация игры - все числовые параметры для балансировки
/// Редактируй значения здесь для дебага и балансировки
enum GameConfig {

    // MARK: - Монеты

    /// Максимум монет
    static let maxCoins = 20

    /// Стартовые монеты
    static let startingCoins = 10

    /// Интервал начисления монет (в минутах)
    static let coinEarnIntervalMinutes = 30

    // MARK: - Стоимость действий (монеты)

    static let coinCostFood = 2
    static let coinCostHygiene = 1
    static let coinCostMood = 3
    static let coinCostHealth = 5

    // MARK: - Стоимость действий (энергия)

    static let energyCostFood = 3
    static let energyCostHygiene = 2
    static let energyCostMood = 8
    static let energyCostHealth = 5

    // MARK: - Деградация статов (секунды до падения на 1 единицу)

    static let degradeIntervalFood = 480       // 8 минут
    static let degradeIntervalHygiene = 1800   // 30 минут
    static let degradeIntervalEnergy = 900     // 15 минут
    static let degradeIntervalMood = 1200      // 20 минут

    // MARK: - Прирост статов при действии

    static let statBoostFood = 15
    static let statBoostHygiene = 20
    static let statBoostMood = 20
    static let statBoostHealth = 25

    // MARK: - Эволюция (минуты до следующей стадии)

    static let evolutionEggMinutes = 5
    static let evolutionBabyMinutes = 1440     // 24 часа (1 день)
    static let evolutionChildMinutes = 4320    // 72 часа (3 дня)
    static let evolutionTeenMinutes = 10080    // 168 часов (7 дней)

    // MARK: - Здоровье

    /// Порог критического здоровья (мигание)
    static let healthCriticalThreshold = 20

    /// Порог критического стата для отображения иконки
    static let statCriticalThreshold = 30

    /// Порог хорошего ухода для регенерации здоровья
    static let statHealthyThreshold = 70

    // MARK: - Сон

    /// Максимальная длительность сна (минуты)
    static let maxSleepMinutes = 480  // 8 часов

    /// Защита от автосна после ручного пробуждения (секунды)
    static let wakeUpProtectionSeconds = 300  // 5 минут

    // MARK: - Смерть

    /// Время на 0 HP до смерти (часы)
    static let deathThresholdHours = 6

    // MARK: - Грязь (mess/poop)

    /// Интервал появления грязи (секунды)
    static let messIntervalSeconds = 10800  // 3 часа

    /// Максимум кучек
    static let messMaxCount = 5

    /// Штраф к гигиене за каждую кучку
    static let messHygienePenalty = 15

    // MARK: - Мини-игра

    /// Количество раундов
    static let miniGameRounds = 10

    /// Базовая награда mood за вход в игру
    static let miniGameBaseMood = 30

    /// Множители mood за очко в мини-играх (+ базовая награда)
    static let catchMoodMultiplier = 2      // 30 base + 10 × 2 = 50 max
    static let pongMoodMultiplier = 4       // 30 base + 5 × 4 = 50 max
    static let breakoutMoodMultiplier = 1   // 30 base + 18 × 1 = 48 max
}
