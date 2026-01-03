import SwiftUI

struct CatchGameView: View {
    var pet: Pet
    var onGameComplete: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    @State private var playerPosition: Int = 1  // 0=left, 1=center, 2=right
    @State private var foodPosition: Int = 1
    @State private var foodY: CGFloat = -40
    @State private var score: Int = 0
    @State private var round: Int = 0
    @State private var isPlaying: Bool = false
    @State private var gameOver: Bool = false
    @State private var crownValue: Double = 1
    @State private var closeButtonPressed = false

    private let totalRounds = GameConfig.miniGameRounds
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
        .toolbar(.hidden)
        .onAppear { startGame() }
    }

    private var gamePlayView: some View {
        ZStack {
            // Round indicator (dots at top)
            HStack(spacing: 3) {
                ForEach(0..<totalRounds, id: \.self) { i in
                    Rectangle()
                        .fill(i < round ? Color.white : Color.white.opacity(0.2))
                        .frame(width: 4, height: 4)
                }
            }
            .offset(y: -55)

            // Falling food
            if isPlaying {
                PixelView(pixels: PixelIcons.food, pixelSize: 3)
                    .offset(x: positions[foodPosition], y: foodY)
            }

            // Player
            PixelView(pixels: playerSprite, pixelSize: 4)
                .offset(x: positions[playerPosition], y: 30)

            // Close button
            VStack {
                HStack {
                    Button(action: {
                        HapticManager.shared.play(.selection)
                        dismiss()
                    }) {
                        PixelView(pixels: UIIcons.closeX, pixelSize: 3)
                            .opacity(closeButtonPressed ? 0.8 : 0.3)
                            .scaleEffect(closeButtonPressed ? 1.2 : 1.0)
                            .animation(.easeOut(duration: 0.1), value: closeButtonPressed)
                    }
                    .buttonStyle(.plain)
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { _ in closeButtonPressed = true }
                            .onEnded { _ in closeButtonPressed = false }
                    )
                    Spacer()
                }
                Spacer()
            }
        }
        .focusable(true)
        .digitalCrownRotation(
            $crownValue,
            from: 0,
            through: 2,
            by: 1,
            sensitivity: .low,
            isContinuous: false,
            isHapticFeedbackEnabled: false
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
        Color.clear
            .onAppear {
                let moodGain = GameConfig.miniGameBaseMood + score * GameConfig.catchMoodMultiplier
                pet.updateProperty(for: .mood, by: moodGain)
                HapticManager.shared.play(score >= totalRounds / 2 ? .success : .notification)
                onGameComplete?()
                dismiss()
            }
    }

    private var playerSprite: [[Int]] {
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

        withAnimation(.linear(duration: dropDuration)) {
            foodY = 30
        }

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

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            nextRound()
        }
    }

    private func endGame() {
        gameOver = true
    }
}
