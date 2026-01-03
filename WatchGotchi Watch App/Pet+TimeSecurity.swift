import Foundation

// MARK: - Time Manipulation Protection
extension Pet {

    /// Санитизация всех временных меток (защита от перевода времени назад)
    /// Вызывается при загрузке и при обнаружении аномалий
    func sanitizeTimestamps() {
        let now = Date()
        var needsSave = false

        // birthDate в будущем — сбрасываем на сейчас
        if petState.birthDate > now {
            #if DEBUG
            print("[TimeSecurity] birthDate in future, resetting")
            #endif
            petState.birthDate = now
            needsSave = true
        }

        // hatchTime в будущем
        if let hatchTime = petState.hatchTime, hatchTime > now {
            #if DEBUG
            print("[TimeSecurity] hatchTime in future, resetting")
            #endif
            petState.hatchTime = now
            needsSave = true
        }

        // lastHealthCheck в будущем
        if let lastCheck = petState.lastHealthCheck, lastCheck > now {
            #if DEBUG
            print("[TimeSecurity] lastHealthCheck in future, resetting")
            #endif
            petState.lastHealthCheck = now
            needsSave = true
        }

        // lastCoinTime в будущем
        if petState.lastCoinTime > now {
            #if DEBUG
            print("[TimeSecurity] lastCoinTime in future, resetting")
            #endif
            petState.lastCoinTime = now
            needsSave = true
        }

        // lastMessTime в будущем
        if petState.lastMessTime > now {
            #if DEBUG
            print("[TimeSecurity] lastMessTime in future, resetting")
            #endif
            petState.lastMessTime = now
            needsSave = true
        }

        // sleepStartTime в будущем
        if let sleepStart = petState.sleepStartTime, sleepStart > now {
            #if DEBUG
            print("[TimeSecurity] sleepStartTime in future, resetting")
            #endif
            petState.sleepStartTime = now
            needsSave = true
        }

        // zeroHealthSince в будущем
        if let zeroSince = petState.zeroHealthSince, zeroSince > now {
            #if DEBUG
            print("[TimeSecurity] zeroHealthSince in future, resetting")
            #endif
            petState.zeroHealthSince = now
            needsSave = true
        }

        // petTimes — времена последнего обновления атрибутов
        var timesChanged = false
        for (attr, time) in petTimes {
            if time > now {
                #if DEBUG
                print("[TimeSecurity] petTimes[\(attr)] in future, resetting")
                #endif
                petTimes[attr] = now
                timesChanged = true
            }
        }

        if needsSave {
            save()
        }

        // petTimes сохраняется через didSet автоматически при изменении
        _ = timesChanged
    }

    /// Проверка: было ли время переведено назад?
    /// Возвращает true если обнаружена аномалия
    func detectTimeManipulation() -> Bool {
        let now = Date()

        // Проверяем ключевые метки
        if let lastCheck = petState.lastHealthCheck, lastCheck > now {
            return true
        }
        if petState.lastCoinTime > now {
            return true
        }
        if petState.birthDate > now {
            return true
        }

        return false
    }
}
