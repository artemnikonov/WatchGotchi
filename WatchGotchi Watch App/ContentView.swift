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
    @StateObject var pet = Pet()
    @StateObject var actionEffectModel = ActionEffectModel()
    @StateObject var batteryMonitor = BatteryMonitor()
    @State private var selectedActionIndex: Int = 0
    @State private var crownValue: Double = 0
    @State private var currentAction: Pet.PetAttribute? = nil
    
    // Для отслеживания эволюции
    @State private var lastStage: Pet.EvolutionStage = .egg
    @State private var showEvolutionEffect: Bool = false
    @State private var blinkSick: Bool = false
    @State private var showMiniGame: Bool = false
    @State private var evolutionTimer: Timer?
    
    // Оптимизация: пропускаем сложные анимации в low power
    private var shouldReduceMotion: Bool {
        isLuminanceReduced || batteryMonitor.isLowPowerMode
    }
    
    private var petAccessibilityLabel: String {
        let stage = pet.currentStage.name
        if pet.petState.isDead {
            return "Питомец умер"
        }
        if pet.petState.isSleeping {
            return "\(stage), спит"
        }
        return stage
    }
    
    private var petAccessibilityValue: String {
        var status: [String] = []
        if pet.petState.food < 50 { status.append("голодный") }
        if pet.petState.hygiene < 50 { status.append("грязный") }
        if pet.petState.energy < 50 { status.append("уставший") }
        if pet.petState.mood < 50 { status.append("грустный") }
        if pet.petState.health < 50 { status.append("больной") }
        
        if status.isEmpty {
            return "Всё в порядке"
        }
        return status.joined(separator: ", ")
    }

    var body: some View {
        NavigationStack {
            Group {
                if pet.petState.isDead {
                    DeathView(pet: pet)
                } else {
                    gameView
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                switch newPhase {
                case .active:
                    pet.recalculateAllStats()
                    checkForEvolution()
                    startEvolutionTimer()
                case .inactive, .background:
                    pet.killTimers()
                    stopEvolutionTimer()
                @unknown default:
                    break
                }
            }
            .onChange(of: pet.currentStage) { oldStage, newStage in
                if newStage != oldStage && oldStage != .egg {
                    triggerEvolutionEffect()
                }
                lastStage = newStage
            }
            .onAppear {
                lastStage = pet.currentStage
                pet.recalculateAllStats()
                checkForEvolution()
                startEvolutionTimer()
                withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true)) {
                    blinkSick = true
                }
            }
            .onDisappear {
                stopEvolutionTimer()
            }
        }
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
        // Проверяем эволюцию каждые 30 секунд
        evolutionTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { _ in
            checkForEvolution()
        }
    }

    private func stopEvolutionTimer() {
        evolutionTimer?.invalidate()
        evolutionTimer = nil
    }

    private var gameView: some View {
        VStack(spacing: 0) {
            // Верх: алерты + кнопка статистики
            HStack {
                AlertsView(pet: pet)
                Spacer()
                // Кнопка статистики (пиксельная иконка)
                NavigationLink(destination: StatsView(pet: pet)) {
                    PixelView(pixels: UIIcons.infoSimple, pixelSize: 3)
                        .opacity(0.7)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Статистика питомца")
                .accessibilityHint("Открыть экран статистики")
            }
            .padding(.horizontal, 4)

            Spacer()

            // Центр: питомец
            ZStack {
                PetView(pet: pet, currentAction: currentAction, isAOD: shouldReduceMotion)
                    .opacity(pet.petState.health < 20 && blinkSick ? 0.3 : 1.0)
                    .accessibilityLabel(petAccessibilityLabel)
                    .accessibilityValue(petAccessibilityValue)
                
                // Эффекты не показываем на Always-On Display или low power
                if !shouldReduceMotion {
                    ActionEffectView(action: currentAction, effectModel: actionEffectModel)
                }
                
                // Индикаторы потребностей (по центру над питомцем)
                HStack(spacing: 6) {
                    if pet.petState.food < 30 && !pet.petState.isDead {
                        PixelView(pixels: PixelIcons.food, pixelSize: 1.5)
                            .transition(.scale.combined(with: .opacity))
                    }
                    if pet.petState.hygiene < 30 && !pet.petState.isDead {
                        PixelView(pixels: PixelIcons.water, pixelSize: 1.5)
                            .transition(.scale.combined(with: .opacity))
                    }
                    if pet.petState.mood < 30 && !pet.petState.isDead {
                        PixelView(pixels: PixelIcons.happy, pixelSize: 1.5)
                            .transition(.scale.combined(with: .opacity))
                    }
                    if pet.petState.energy < 30 && !pet.petState.isDead {
                        PixelView(pixels: PixelIcons.sleep, pixelSize: 1.5)
                            .transition(.scale.combined(with: .opacity))
                    }
                    if pet.petState.health < 20 && !pet.petState.isDead {
                        PixelView(pixels: PixelIcons.health, pixelSize: 1.5)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .animation(.spring(), value: pet.petState.food)
                .animation(.spring(), value: pet.petState.hygiene)
                .animation(.spring(), value: pet.petState.mood)
                .animation(.spring(), value: pet.petState.energy)
                .animation(.spring(), value: pet.petState.health)
                .offset(y: -70)
                
                // Эффект эволюции — только вспышка
                if showEvolutionEffect {
                    ForEach(0..<8, id: \.self) { index in
                        PixelView(pixels: PixelIcons.star, pixelSize: 1.5)
                            .offset(
                                x: cos(Double(index) * .pi / 4) * 40,
                                y: sin(Double(index) * .pi / 4) * 40
                            )
                            .opacity(showEvolutionEffect ? 1.0 : 0.0)
                            .scaleEffect(showEvolutionEffect ? 1.0 : 0.3)
                    }
                }
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: showEvolutionEffect)

            Spacer()
            
            // Грязь отдельно (не перекрывает питомца)
            MessView(messCount: pet.petState.messCount) {
                HapticManager.shared.play(.success)
                pet.cleanMess()
            }
            .frame(height: 16)
            .padding(.bottom, 4)
            .accessibilityLabel("Грязь")
            .accessibilityValue("\(pet.petState.messCount) кучек")
            .accessibilityHint("Нажмите чтобы убрать")
            
            // Стадия эволюции (убираем с основного экрана)
            // Теперь видна только по спрайту
            
            // Низ: действия
            ActionPicker(pet: pet, selectedIndex: $selectedActionIndex) { action in
                HapticManager.shared.play(.impact)

                // Мини-игра вместо простого повышения mood
                if action.attribute == .mood {
                    showMiniGame = true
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
            .fullScreenCover(isPresented: $showMiniGame, onDismiss: {
                // Показываем эффект mood после игры
                currentAction = .mood
                HapticManager.shared.play(.success)
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    currentAction = nil
                }
            }) {
                CatchGameView(pet: pet)
            }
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
