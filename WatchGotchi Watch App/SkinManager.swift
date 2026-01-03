import Foundation
import Observation

@Observable
class SkinManager {
    static let shared = SkinManager()

    private let currentSkinKey = "currentSkin"
    private let skinsUnlockedKey = "skinsUnlocked"

    var currentSkin: SkinType {
        didSet {
            UserDefaults.standard.set(currentSkin.rawValue, forKey: currentSkinKey)
        }
    }

    var skinsUnlocked: Bool {
        didSet {
            UserDefaults.standard.set(skinsUnlocked, forKey: skinsUnlockedKey)
        }
    }

    private init() {
        // Загружаем текущий скин
        if let savedSkin = UserDefaults.standard.string(forKey: currentSkinKey),
           let skin = SkinType(rawValue: savedSkin) {
            self.currentSkin = skin
        } else {
            self.currentSkin = .classic
        }

        // Загружаем статус покупки
        self.skinsUnlocked = UserDefaults.standard.bool(forKey: skinsUnlockedKey)
    }

    /// Проверяет доступен ли скин для использования
    func isAvailable(_ skin: SkinType) -> Bool {
        skin.isFree || skinsUnlocked
    }

    /// Выбрать скин (если доступен)
    func selectSkin(_ skin: SkinType) -> Bool {
        guard isAvailable(skin) else { return false }
        currentSkin = skin
        return true
    }

    /// Разблокировать все скины (после покупки)
    func unlockAllSkins() {
        skinsUnlocked = true
    }

    /// Для тестирования/отладки
    func resetPurchase() {
        skinsUnlocked = false
        currentSkin = .classic
    }
}
