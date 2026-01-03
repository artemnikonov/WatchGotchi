import SwiftUI

// MARK: - Environment Keys для навигационных действий

/// Открыть выбор скина (для reset или после смерти)
struct ShowSkinSelectionAction: EnvironmentKey {
    static let defaultValue: () -> Void = {}
}

/// Открыть мини-игру
struct ShowMiniGameAction: EnvironmentKey {
    static let defaultValue: (MiniGameType) -> Void = { _ in }
}

/// Типы мини-игр
enum MiniGameType: CaseIterable, Equatable {
    case `catch`
    case pong
    case breakout
}

// MARK: - Environment Values Extension

extension EnvironmentValues {
    var showSkinSelection: () -> Void {
        get { self[ShowSkinSelectionAction.self] }
        set { self[ShowSkinSelectionAction.self] = newValue }
    }

    var showMiniGame: (MiniGameType) -> Void {
        get { self[ShowMiniGameAction.self] }
        set { self[ShowMiniGameAction.self] = newValue }
    }
}
