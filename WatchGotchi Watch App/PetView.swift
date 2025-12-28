import SwiftUI

struct PetView: View {
    @ObservedObject var pet: Pet
    var currentAction: Pet.PetAttribute?
    var isAOD: Bool = false

    @State private var animationFrame = 0
    @State private var positionX: CGFloat = 0
    @State private var direction: Int = 1
    @State private var isWalking = false
    @State private var idleTimer: Timer?
    @State private var walkTimer: Timer?
    @State private var savedPositionX: CGFloat = 0

    private let walkRange: CGFloat = 30
    private let pixelSize: CGFloat = 6

    private var currentSprite: [[Int]] {
        if pet.petState.isDead {
            return PetSprites.sick
        }

        // Если персонаж спит, не показываем спрайт (вместо него будет будка)
        if pet.petState.isSleeping && currentAction == nil {
            return []
        }

        if let action = currentAction {
            switch action {
            case .food:
                return getEatingSprite()
            case .hygiene:
                return getWashingSprite()
            case .energy:
                return []
            case .mood:
                return getPlayingSprite()
            case .health:
                return getHealingSprite()
            }
        }

        // Стадии эволюции
        let stage = pet.currentStage
        
        if pet.petState.health < 20 {
            return pet.currentStage == .adult ? PetSprites.sick : getSadSprite()
        }
        if pet.petState.mood < 20 || pet.petState.food < 20 {
            return getSadSprite()
        }
        if pet.petState.mood > 80 && pet.petState.food > 50 {
            return getHappySprite()
        }

        if isWalking && stage == .adult {
            // Только взрослые ходят
            if direction > 0 {
                return animationFrame == 0 ? PetSprites.walkRight1 : PetSprites.walkRight2
            } else {
                return animationFrame == 0 ? PetSprites.walkLeft1 : PetSprites.walkLeft2
            }
        }

        return getBaseIdleSprite()
    }
    
    // Получить базовый idle спрайт в зависимости от стадии
    private func getBaseIdleSprite() -> [[Int]] {
        let stage = pet.currentStage
        
        switch stage {
        case .egg:
            return animationFrame == 0 ? EvolutionSprites.egg1 : EvolutionSprites.egg2
        case .baby:
            return animationFrame == 0 ? EvolutionSprites.babyIdle1 : EvolutionSprites.babyIdle2
        case .child:
            return animationFrame == 0 ? EvolutionSprites.childIdle1 : EvolutionSprites.childIdle2
        case .teen:
            return animationFrame == 0 ? EvolutionSprites.teenIdle1 : EvolutionSprites.teenIdle2
        case .adult:
            return animationFrame == 0 ? PetSprites.idle1 : PetSprites.idle2
        }
    }
    
    private func getEatingSprite() -> [[Int]] {
        let stage = pet.currentStage
        
        // Яйцо не ест
        if stage == .egg {
            return getBaseIdleSprite()
        }
        
        // Для простоты используем eating спрайты только для взрослого
        // Для малышей показываем базовый спрайт
        if stage == .adult {
            return animationFrame == 0 ? PetSprites.eating1 : PetSprites.eating2
        } else {
            return getBaseIdleSprite()
        }
    }
    
    private func getPlayingSprite() -> [[Int]] {
        let stage = pet.currentStage
        
        if stage == .egg {
            return getBaseIdleSprite()
        }
        
        if stage == .adult {
            return PetSprites.playing
        } else {
            return getBaseIdleSprite()
        }
    }
    
    private func getHappySprite() -> [[Int]] {
        switch pet.currentStage {
        case .egg: return getBaseIdleSprite()
        case .baby: return EvolutionSprites.babyHappy
        case .child: return EvolutionSprites.childHappy
        case .teen: return EvolutionSprites.teenHappy
        case .adult: return PetSprites.happy
        }
    }

    private func getSadSprite() -> [[Int]] {
        switch pet.currentStage {
        case .egg: return getBaseIdleSprite()
        case .baby: return EvolutionSprites.babySad
        case .child: return EvolutionSprites.childSad
        case .teen: return EvolutionSprites.teenSad
        case .adult: return PetSprites.sad
        }
    }

    private func getWashingSprite() -> [[Int]] {
        let stage = pet.currentStage

        if stage == .egg {
            return getBaseIdleSprite()
        }

        if stage == .adult {
            return PetSprites.washing
        } else {
            return getBaseIdleSprite()
        }
    }

    private func getHealingSprite() -> [[Int]] {
        let stage = pet.currentStage

        if stage == .egg {
            return getBaseIdleSprite()
        }

        if stage == .adult {
            return PetSprites.healing
        } else {
            return getBaseIdleSprite()
        }
    }

    var body: some View {
        Group {
            // Показываем будку если персонаж спит (ручной или ночью) ИЛИ если нажата кнопка сна
            if pet.petState.isSleeping || pet.shouldShowNightSleep || currentAction == .energy {
                SleepView()
            } else {
                // Обычный персонаж
                PixelView(pixels: currentSprite, pixelSize: pixelSize)
                    .offset(x: currentAction != nil ? 0 : positionX)
            }
        }
        .onAppear { startAnimation() }
        .onDisappear { stopAnimation() }
        .onChange(of: currentAction) { _, newAction in
            if newAction != nil {
                savedPositionX = positionX
                positionX = 0
                isWalking = false
            } else {
                positionX = savedPositionX
            }
        }
    }

    private func startAnimation() {
        // На Always-On Display не запускаем анимацию
        guard !isAOD else { return }

        // Таймер для idle анимации (моргание/дыхание)
        idleTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            self.animationFrame = self.animationFrame == 0 ? 1 : 0
        }

        // Таймер для ходьбы — 1 шаг в секунду
        walkTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            if self.currentAction != nil { return }
            if self.pet.currentStage == .egg { return }

            if self.isWalking {
                self.positionX += CGFloat(self.direction) * 6

                if self.positionX >= self.walkRange {
                    self.direction = -1
                } else if self.positionX <= -self.walkRange {
                    self.direction = 1
                }

                // Шанс остановиться
                if Int.random(in: 0..<8) == 0 {
                    self.isWalking = false
                }
            } else {
                // Шанс начать ходить
                if Int.random(in: 0..<5) == 0 {
                    self.isWalking = true
                }
            }
        }
    }

    private func stopAnimation() {
        idleTimer?.invalidate()
        idleTimer = nil
        walkTimer?.invalidate()
        walkTimer = nil
    }
}
