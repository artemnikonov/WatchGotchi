import Foundation
import WatchKit

enum HapticType {
    case success      // Действие выполнено успешно
    case warning      // Критический стат
    case error        // Смерть, ошибка
    case selection    // Смена действия через Crown
    case impact       // Тап по кнопке
    case notification // Эволюция, важное событие
}

class HapticManager {
    static let shared = HapticManager()
    
    private let device = WKInterfaceDevice.current()
    
    private init() {}
    
    func play(_ type: HapticType) {
        switch type {
        case .success:
            device.play(.success)
            
        case .warning:
            // Двойная вибрация для предупреждения
            device.play(.retry)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                self.device.play(.retry)
            }
            
        case .error:
            device.play(.failure)
            
        case .selection:
            device.play(.click)
            
        case .impact:
            device.play(.click)
            
        case .notification:
            device.play(.notification)
        }
    }
    
    // Паттерн для критического состояния (пульсация)
    func playPulse(count: Int = 3) {
        for i in 0..<count {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.3) {
                self.device.play(.directionDown)
            }
        }
    }
}
