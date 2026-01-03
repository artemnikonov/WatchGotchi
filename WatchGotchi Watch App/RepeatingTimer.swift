import SwiftUI

/// View modifier для повторяющегося таймера с автоматическим управлением lifecycle
struct RepeatingTimerModifier: ViewModifier {
    let interval: TimeInterval
    let action: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @State private var timer: Timer?

    func body(content: Content) -> some View {
        content
            .onAppear { startTimer() }
            .onDisappear { stopTimer() }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    startTimer()
                } else {
                    stopTimer()
                }
            }
    }

    private func startTimer() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in
            action()
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}

extension View {
    /// Добавляет повторяющийся таймер с автоматическим управлением lifecycle
    /// - Parameters:
    ///   - interval: Интервал срабатывания в секундах
    ///   - action: Действие при каждом срабатывании
    func repeatingTimer(interval: TimeInterval, action: @escaping () -> Void) -> some View {
        modifier(RepeatingTimerModifier(interval: interval, action: action))
    }
}
