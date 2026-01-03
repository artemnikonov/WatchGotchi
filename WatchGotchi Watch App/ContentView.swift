//
//  ContentView.swift
//  WatchGotchi Watch App
//
//  Created by a.nikonov on 23/07/2023.
//

import SwiftUI
import WatchKit

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @State var pet = Pet()
    @State var actionEffectModel = ActionEffectModel()
    @State private var selectedActionIndex: Int = 0
    @State private var crownValue: Double = 0
    @State private var currentAction: Pet.PetAttribute? = nil

    // Для отслеживания эволюции
    @State private var showEvolutionEffect: Bool = false
    @State private var blinkSick: Bool = false
    @State private var blinkSickTimer: Timer?
    @State private var miniGameCompleted: Bool = false

    // Единый fullScreenCover
    @State private var activeFullScreen: FullScreenType? = nil

    enum FullScreenType: Identifiable, Equatable {
        case game(MiniGameType)
        case skinSelection

        var id: String {
            switch self {
            case .game(let type):
                switch type {
                case .catch: return "game_catch"
                case .pong: return "game_pong"
                case .breakout: return "game_breakout"
                }
            case .skinSelection:
                return "skinSelection"
            }
        }
    }

    @State private var evolutionTimer: Timer?
    @State private var showingCoinEffect: Bool = false
    @State private var infoButtonPressed: Bool = false

    // Оптимизация: пропускаем сложные анимации в Always-On Display
    private var shouldReduceMotion: Bool {
        isLuminanceReduced
    }

    // Радиус звёзд эволюции зависит от размера питомца
    private var evolutionStarRadius: Double {
        switch pet.currentStage {
        case .egg: return 35
        case .baby: return 35
        case .child: return 40
        case .teen: return 45
        case .adult: return 50
        }
    }

    private var petAccessibilityLabel: String {
        let stage = pet.currentStage.name
        if pet.petState.isDead {
            return "Pet is dead"
        }
        if pet.petState.isSleeping {
            return "\(stage), sleeping"
        }
        return stage
    }

    private var petAccessibilityValue: String {
        var status: [String] = []
        if pet.petState.food < 50 { status.append("hungry") }
        if pet.petState.hygiene < 50 { status.append("dirty") }
        if pet.petState.energy < 50 { status.append("tired") }
        if pet.petState.mood < 50 { status.append("sad") }
        if pet.petState.health < 50 { status.append("sick") }

        if status.isEmpty {
            return "All good"
        }
        return status.joined(separator: ", ")
    }

    var body: some View {
        NavigationStack {
            Group {
                if pet.petState.isDead {
                    DeathView(pet: pet, onNewGame: {
                        activeFullScreen = .skinSelection
                    })
                } else {
                    gameView
                }
            }
        }
        // Единый fullScreenCover для всего приложения
        .fullScreenCover(item: $activeFullScreen, onDismiss: handleFullScreenDismiss) { fullScreenType in
            fullScreenContent(for: fullScreenType)
        }
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .active:
                pet.recalculateAllStats()
                checkForEvolution()
                startEvolutionTimer()
                updateBlinkTimer()
            case .inactive, .background:
                pet.killTimers()
                stopEvolutionTimer()
                stopBlinkSickTimer()
            @unknown default:
                break
            }
        }
        .onChange(of: pet.currentStage) { oldStage, newStage in
            if newStage != oldStage {
                triggerEvolutionEffect()
            }
        }
        .onChange(of: pet.resetTrigger) { _, _ in
            triggerEvolutionEffect()
        }
        .onChange(of: pet.evolutionTrigger) { _, _ in
            triggerEvolutionEffect()
        }
        .onChange(of: pet.petState.health) { _, _ in
            updateBlinkTimer()
        }
        .onChange(of: pet.coinEarnedTrigger) { _, _ in
            showingCoinEffect = true
            actionEffectModel.showCoinEffect()
            HapticManager.shared.play(.success)

            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                showingCoinEffect = false
            }
        }
        .onAppear {
            pet.recalculateAllStats()
            checkForEvolution()
            startEvolutionTimer()
            updateBlinkTimer()
        }
        .onDisappear {
            pet.killTimers()
            stopEvolutionTimer()
            stopBlinkSickTimer()
        }
    }

    @ViewBuilder
    private func gameView(for type: MiniGameType) -> some View {
        switch type {
        case .catch:
            CatchGameView(pet: pet, onGameComplete: { miniGameCompleted = true })
        case .pong:
            PongGameView(pet: pet, onGameComplete: { miniGameCompleted = true })
        case .breakout:
            BreakoutGameView(pet: pet, onGameComplete: { miniGameCompleted = true })
        }
    }

    private func handleFullScreenDismiss() {
        if miniGameCompleted {
            currentAction = .mood
            HapticManager.shared.play(.success)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                currentAction = nil
            }
            miniGameCompleted = false
        }
    }

    @ViewBuilder
    private func fullScreenContent(for type: FullScreenType) -> some View {
        switch type {
        case .game(let gameType):
            gameView(for: gameType)
        case .skinSelection:
            SkinSelectionView(onSelect: handleSkinSelected)
        }
    }

    private func handleSkinSelected(_ skin: SkinType) {
        _ = SkinManager.shared.selectSkin(skin)
        pet.resetPet()
        activeFullScreen = nil
    }

    private func checkForEvolution() {
        if pet.checkEvolution() {
            triggerEvolutionEffect()
        }
    }

    private func triggerEvolutionEffect() {
        HapticManager.shared.play(.notification)

        showEvolutionEffect = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            showEvolutionEffect = false
        }
    }

    private func startEvolutionTimer() {
        stopEvolutionTimer()
        evolutionTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            pet.recalculateAllStats()
            updateBlinkTimer()
        }
    }

    private func stopEvolutionTimer() {
        evolutionTimer?.invalidate()
        evolutionTimer = nil
    }

    private func updateBlinkTimer() {
        if pet.petState.health < 20 && !pet.petState.isDead {
            startBlinkSickTimer()
        } else {
            stopBlinkSickTimer()
            blinkSick = false
        }
    }

    private func startBlinkSickTimer() {
        guard blinkSickTimer == nil else { return }
        blinkSickTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { _ in
            blinkSick.toggle()
        }
    }

    private func stopBlinkSickTimer() {
        blinkSickTimer?.invalidate()
        blinkSickTimer = nil
    }

    private var gameView: some View {
        VStack(spacing: 0) {
            // Шапка
            ZStack {
                HStack {
                    HStack(spacing: 2) {
                        PixelView(pixels: PixelIcons.coin, pixelSize: 2)
                        PixelNumberView(number: pet.petState.coins, pixelSize: 2)
                    }
                    .opacity(0.8)
                    .accessibilityLabel("\(pet.petState.coins) coins")

                    Spacer()

                    NavigationLink(destination: StatsView(pet: pet, onResetConfirmed: {
                        activeFullScreen = .skinSelection
                    })) {
                        PixelView(pixels: UIIcons.infoSimple, pixelSize: 3)
                            .opacity(infoButtonPressed ? 1.0 : 0.5)
                            .scaleEffect(infoButtonPressed ? 1.2 : 1.0)
                            .animation(.easeOut(duration: 0.1), value: infoButtonPressed)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Statistics")
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { _ in
                                if !infoButtonPressed {
                                    infoButtonPressed = true
                                    HapticManager.shared.play(.selection)
                                }
                            }
                            .onEnded { _ in
                                infoButtonPressed = false
                            }
                    )
                }

                VStack {
                    AlertsView(pet: pet, pixelSize: 1.5)
                        .frame(height: 12)
                    Spacer()
                }
            }
            .frame(height: 32)
            .padding(.horizontal, 4)

            // Питомец
            VStack(spacing: 0) {
                Spacer()

                ZStack {
                    PetView(pet: pet, currentAction: currentAction, showingCoinEffect: showingCoinEffect, isEvolving: showEvolutionEffect, isAOD: shouldReduceMotion)
                        .opacity(pet.petState.health < 20 && blinkSick ? 0.3 : 1.0)
                        .accessibilityLabel(petAccessibilityLabel)
                        .accessibilityValue(petAccessibilityValue)

                    if !shouldReduceMotion {
                        ActionEffectView(action: currentAction, effectModel: actionEffectModel)
                    }

                    if showEvolutionEffect {
                        ForEach(0..<8, id: \.self) { index in
                            PixelView(pixels: PixelIcons.star, pixelSize: 1.5)
                                .offset(
                                    x: cos(Double(index) * .pi / 4) * evolutionStarRadius,
                                    y: sin(Double(index) * .pi / 4) * evolutionStarRadius
                                )
                                .opacity(showEvolutionEffect ? 1.0 : 0.0)
                                .scaleEffect(showEvolutionEffect ? 1.0 : 0.3)
                        }
                    }
                }
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: showEvolutionEffect)

                MessView(positions: pet.petState.messPositions)
                    .frame(height: 16)
                    .padding(.top, 8)
                    .padding(.bottom, 4)
                    .accessibilityLabel("Mess: \(pet.petState.messCount) piles")
            }

            // Действия
            ActionPicker(pet: pet, selectedIndex: $selectedActionIndex) { action in
                HapticManager.shared.play(.impact)

                if action.attribute == .mood {
                    pet.petState.coins -= action.attribute.coinCost
                    let gameType = MiniGameType.allCases.randomElement() ?? .catch
                    activeFullScreen = .game(gameType)
                    return
                }

                pet.performAction(for: action.attribute)
                currentAction = action.attribute

                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    HapticManager.shared.play(.success)
                }

                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    currentAction = nil
                }
            }
            .opacity(pet.currentStage == .egg ? 0.3 : 1.0)
            .disabled(pet.currentStage == .egg)
        }
        .padding(.horizontal, 8)
        .padding(.bottom, 4)
        .focusable(true)
        .digitalCrownRotation(
            $crownValue,
            from: 0,
            through: 4,
            by: 1,
            sensitivity: .low,
            isContinuous: false,
            isHapticFeedbackEnabled: true
        )
        .scrollIndicators(.hidden)
        .onChange(of: crownValue) { _, newValue in
            let newIndex = Int(newValue.rounded())
            if newIndex != selectedActionIndex {
                HapticManager.shared.play(.selection)
                selectedActionIndex = newIndex
            }
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
