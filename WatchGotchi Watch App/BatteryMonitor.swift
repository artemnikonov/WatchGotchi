import Foundation
import WatchKit
import Combine

class BatteryMonitor: ObservableObject {
    @Published var isLowPowerMode: Bool = false
    @Published var batteryLevel: Float = 1.0
    
    private var device: WKInterfaceDevice
    private var timer: Timer?
    
    init() {
        device = WKInterfaceDevice.current()
        device.isBatteryMonitoringEnabled = true
        updateBatteryState()
        
        // watchOS не имеет нотификаций для батареи, используем polling
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.updateBatteryState()
        }
    }
    
    private func updateBatteryState() {
        batteryLevel = device.batteryLevel
        // Считаем Low Power Mode если заряд < 20%
        isLowPowerMode = batteryLevel < 0.2 && batteryLevel > 0
    }
    
    deinit {
        timer?.invalidate()
    }
}
