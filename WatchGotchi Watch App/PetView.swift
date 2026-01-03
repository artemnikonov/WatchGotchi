import SwiftUI

struct PetView: View {
    var pet: Pet
    var currentAction: Pet.PetAttribute?
    var showingCoinEffect: Bool = false
    var isEvolving: Bool = false
    var isAOD: Bool = false
    @Environment(\.scenePhase) private var scenePhase

    @State private var animationFrame = 0
    @State private var positionX: CGFloat = 0
    @State private var direction: Int = 1
    @State private var idleTimer: Timer?
    @State private var savedPositionX: CGFloat = 0

    private let walkRange: CGFloat = 30
    private let pixelSize: CGFloat = 6

    private var currentSprite: [[Int]] {
        // Мёртв — sick спрайт
        if pet.petState.isDead {
            return getSickSprite()
        }

        // Спит — не показываем (будка вместо)
        if pet.petState.isSleeping && currentAction == nil {
            return []
        }

        // Критическое здоровье — sick спрайт
        if pet.petState.health < GameConfig.healthCriticalThreshold {
            return getSickSprite()
        }

        // Всё остальное — idle
        return getIdleSprite()
    }

    private func getIdleSprite() -> [[Int]] {
        let sprites = SkinSprites.sprites(for: SkinManager.shared.currentSkin)
        switch pet.currentStage {
        case .egg:
            return animationFrame == 0 ? sprites.egg1 : sprites.egg2
        case .baby:
            return animationFrame == 0 ? sprites.baby.idle1 : sprites.baby.idle2
        case .child:
            return animationFrame == 0 ? sprites.child.idle1 : sprites.child.idle2
        case .teen:
            return animationFrame == 0 ? sprites.teen.idle1 : sprites.teen.idle2
        case .adult:
            return animationFrame == 0 ? sprites.adult.idle1 : sprites.adult.idle2
        }
    }

    private func getSickSprite() -> [[Int]] {
        let sprites = SkinSprites.sprites(for: SkinManager.shared.currentSkin)
        switch pet.currentStage {
        case .egg:
            return getIdleSprite()
        case .baby:
            return sprites.baby.sick
        case .child:
            return sprites.child.sick
        case .teen:
            return sprites.teen.sick
        case .adult:
            return sprites.adult.sick
        }
    }

    var body: some View {
        Group {
            // Показываем будку если персонаж спит
            if pet.petState.isSleeping || currentAction == .energy {
                SleepView()
            } else {
                PixelView(pixels: currentSprite, pixelSize: pixelSize)
                    .offset(x: (currentAction != nil || showingCoinEffect || isEvolving) ? 0 : positionX)
            }
        }
        .onAppear { startAnimation() }
        .onDisappear { stopAnimation() }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                startAnimation()
            } else {
                stopAnimation()
            }
        }
        .onChange(of: currentAction) { _, newAction in
            if newAction != nil {
                savedPositionX = positionX
                positionX = 0
            } else if !showingCoinEffect && !isEvolving {
                positionX = savedPositionX
            }
        }
        .onChange(of: showingCoinEffect) { _, showing in
            if showing {
                savedPositionX = positionX
                positionX = 0
            } else if currentAction == nil && !isEvolving {
                positionX = savedPositionX
            }
        }
        .onChange(of: isEvolving) { _, evolving in
            if evolving {
                savedPositionX = positionX
                positionX = 0
            } else if currentAction == nil && !showingCoinEffect {
                positionX = savedPositionX
            }
        }
        .onChange(of: pet.currentStage) { _, newStage in
            if newStage == .egg {
                positionX = 0
                savedPositionX = 0
            }
        }
    }

    private func startAnimation() {
        guard !isAOD else { return }
        guard idleTimer == nil else { return }

        idleTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            self.animationFrame = self.animationFrame == 0 ? 1 : 0

            // Ходьба (только если нет действия, не яйцо и не эволюция)
            if self.currentAction == nil && !self.isEvolving && self.pet.currentStage != .egg {
                self.positionX += CGFloat(self.direction) * 6

                if self.positionX >= self.walkRange {
                    self.direction = -1
                } else if self.positionX <= -self.walkRange {
                    self.direction = 1
                }
            }
        }
    }

    private func stopAnimation() {
        idleTimer?.invalidate()
        idleTimer = nil
    }
}
