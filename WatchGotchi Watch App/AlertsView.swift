import SwiftUI

struct AlertsView: View {
    var pet: Pet
    var pixelSize: CGFloat = 2

    @State private var blink = false
    @State private var lastCriticalState = false

    private var alerts: [[[Int]]] {
        var result: [[[Int]]] = []

        if pet.petState.food < GameConfig.statCriticalThreshold {
            result.append(PixelIcons.food)
        }
        if pet.petState.hygiene < GameConfig.statCriticalThreshold {
            result.append(PixelIcons.water)
        }
        if pet.petState.energy < GameConfig.statCriticalThreshold {
            result.append(PixelIcons.sleep)
        }
        if pet.petState.mood < GameConfig.statCriticalThreshold {
            result.append(PixelIcons.happy)
        }
        if pet.petState.health < GameConfig.healthCriticalThreshold {
            result.append(PixelIcons.health)
        }

        return result
    }

    var body: some View {
        ZStack {
            // Резервируем место даже без алертов
            Color.clear

            HStack(spacing: 2) {
                ForEach(0..<alerts.count, id: \.self) { index in
                    PixelView(pixels: alerts[index], pixelSize: adaptivePixelSize)
                        .opacity(blink ? 0.2 : 1.0)
                }
            }
        }
        .onAppear {
            lastCriticalState = hasCriticalAlerts
        }
        .onChange(of: hasCriticalAlerts) { _, critical in
            // Haptic только при переходе в критическое состояние
            if critical && !lastCriticalState {
                HapticManager.shared.play(.warning)
            }
            lastCriticalState = critical
        }
        .repeatingTimer(interval: 0.8) {
            blink.toggle()
        }
    }

    private var hasCriticalAlerts: Bool {
        !alerts.isEmpty
    }

    // Уменьшаем размер если много алертов (только целые числа для чёткости)
    private var adaptivePixelSize: CGFloat {
        alerts.count > 3 ? 1 : pixelSize
    }
}
