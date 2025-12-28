import SwiftUI

struct CatchGameView: View {
    @ObservedObject var pet: Pet
    @Environment(\.dismiss) private var dismiss

    @State private var playerPosition: Int = 1  // 0=left, 1=center, 2=right
    @State private var foodPosition: Int = 1
    @State private var foodY: CGFloat = -40
    @State private var score: Int = 0
    @State private var round: Int = 0
    @State private var isPlaying: Bool = false
    @State private var gameOver: Bool = false
    @State private var crownValue: Double = 1

    private let totalRounds = 10
    private let dropDuration: Double = 0.8

    private let positions: [CGFloat] = [-35, 0, 35]

    var body: some View {
        ZStack {
            if gameOver {
                gameOverView
            } else {
                gamePlayView
            }
        }
        .onAppear { startGame() }
    }

    private var gamePlayView: some View {
        ZStack {
            // Falling food
            if isPlaying {
                PixelView(pixels: PixelIcons.food, pixelSize: 3)
                    .offset(x: positions[foodPosition], y: foodY)
            }

            // Player (simplified cat)
            PixelView(pixels: playerSprite, pixelSize: 4)
                .offset(x: positions[playerPosition], y: 30)
        }
        .focusable(true)
        .digitalCrownRotation(
            $crownValue,
            from: 0,
            through: 2,
            by: 1,
            sensitivity: .low,
            isContinuous: false,
            isHapticFeedbackEnabled: true
        )
        .scrollIndicators(.hidden)
        .onChange(of: crownValue) { _, newValue in
            let newPos = Int(newValue.rounded())
            if newPos != playerPosition {
                HapticManager.shared.play(.selection)
                playerPosition = max(0, min(2, newPos))
            }
        }
    }

    private var gameOverView: some View {
        // Пустой экран — автоматически закрываем
        Color.clear
            .onAppear {
                pet.updateProperty(for: .mood, by: score * 5)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    dismiss()
                }
            }
    }

    private var playerSprite: [[Int]] {
        // Simple cat face for game
        [
            [1,1,0,0,0,1,1],
            [1,1,1,1,1,1,1],
            [1,0,1,1,1,0,1],
            [1,1,1,0,1,1,1],
            [0,1,1,1,1,1,0],
        ]
    }

    private func startGame() {
        score = 0
        round = 0
        gameOver = false
        nextRound()
    }

    private func nextRound() {
        guard round < totalRounds else {
            endGame()
            return
        }

        round += 1
        foodPosition = Int.random(in: 0...2)
        foodY = -40
        isPlaying = true

        // Animate food falling
        withAnimation(.linear(duration: dropDuration)) {
            foodY = 30
        }

        // Check result after drop
        DispatchQueue.main.asyncAfter(deadline: .now() + dropDuration) {
            checkCatch()
        }
    }

    private func checkCatch() {
        isPlaying = false

        if playerPosition == foodPosition {
            score += 1
            HapticManager.shared.play(.success)
        } else {
            HapticManager.shared.play(.impact)
        }

        // Next round after short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            nextRound()
        }
    }

    private func endGame() {
        gameOver = true
        HapticManager.shared.play(.notification)
    }
}
