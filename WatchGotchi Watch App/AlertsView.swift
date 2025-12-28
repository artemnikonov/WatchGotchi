import SwiftUI

struct AlertsView: View {
    @ObservedObject var pet: Pet

    @State private var blink = false
    @State private var lastCriticalState = false

    private var alerts: [(pixels: [[Int]], isCritical: Bool)] {
        var result: [(pixels: [[Int]], isCritical: Bool)] = []

        if pet.petState.food < 50 {
            result.append((PixelIcons.food, pet.petState.food < 20))
        }
        if pet.petState.hygiene < 50 {
            result.append((PixelIcons.water, pet.petState.hygiene < 20))
        }
        if pet.petState.energy < 50 {
            result.append((PixelIcons.sleep, pet.petState.energy < 20))
        }
        if pet.petState.mood < 50 {
            result.append((PixelIcons.happy, pet.petState.mood < 20))
        }
        if pet.petState.health < 50 {
            result.append((PixelIcons.health, pet.petState.health < 20))
        }

        return result
    }
    
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<alerts.count, id: \.self) { index in
                let alert = alerts[index]
                PixelView(pixels: alert.pixels, pixelSize: 2)
                    .opacity(alert.isCritical && blink ? 0.2 : 1.0)
                    .animation(.easeInOut(duration: 0.4), value: blink)
            }
        }
        .frame(height: alerts.isEmpty ? 0 : 16)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.4).repeatForever(autoreverses: true)) {
                blink = true
            }
            lastCriticalState = hasCriticalAlerts
        }
        .onChange(of: hasCriticalAlerts) { _, critical in
            // Haptic только при переходе в критическое состояние
            if critical && !lastCriticalState {
                HapticManager.shared.play(.warning)
            }
            lastCriticalState = critical
        }
    }

    private var hasCriticalAlerts: Bool {
        alerts.contains { $0.isCritical }
    }
}

