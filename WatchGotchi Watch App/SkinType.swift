import Foundation

enum SkinType: String, CaseIterable, Codable {
    case classic    // Бесплатный базовый
    case cat        // Кошка
    case dog        // Собака
    case hamster    // Хомяк
    case bird       // Птичка

    var displayName: String {
        switch self {
        case .classic: return "Classic"
        case .cat: return "Cat"
        case .dog: return "Dog"
        case .hamster: return "Hamster"
        case .bird: return "Bird"
        }
    }

    var isFree: Bool {
        self == .classic
    }

    /// Все платные скины (для Supporter Pack)
    static var paidSkins: [SkinType] {
        allCases.filter { !$0.isFree }
    }
}
