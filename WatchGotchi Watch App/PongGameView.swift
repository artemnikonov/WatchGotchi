import SwiftUI

struct PongGameView: View {
    var pet: Pet
    var onGameComplete: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    // Game state
    @State private var playerY: CGFloat = 0
    @State private var aiY: CGFloat = 0
    @State private var ballX: CGFloat = 0
    @State private var ballY: CGFloat = 0
    @State private var ballVelocityX: CGFloat = 1.8
    @State private var ballVelocityY: CGFloat = 1.2
    @State private var playerScore: Int = 0
    @State private var aiScore: Int = 0
    @State private var gameOver: Bool = false
    @State private var crownValue: Double = 0

    // Game constants
    private let fieldWidth: CGFloat = 140
    private let fieldHeight: CGFloat = 100
    private let paddleHeight: CGFloat = 18
    private let paddleWidth: CGFloat = 6
    private let ballSize: CGFloat = 6
    private let winScore = 5
    private let aiSpeed: CGFloat = 1.2
    private let aiReactionThreshold: CGFloat = 15  // AI реагирует только когда мяч близко

    @State private var gameTimer: Timer?
    @State private var closeButtonPressed = false
    @State private var ballPaused = true  // Пауза перед стартом мяча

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
        .onDisappear { gameTimer?.invalidate() }
    }

    private var gamePlayView: some View {
        ZStack {
            // Center line (dashed)
            VStack(spacing: 6) {
                ForEach(0..<8, id: \.self) { _ in
                    Rectangle()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: 2, height: 8)
                }
            }

            // Player paddle (left)
            PixelView(pixels: PixelIcons.paddleV, pixelSize: 3)
                .offset(x: -fieldWidth / 2 + 10, y: playerY)

            // AI paddle (right)
            PixelView(pixels: PixelIcons.paddleV, pixelSize: 3)
                .opacity(0.6)
                .offset(x: fieldWidth / 2 - 10, y: aiY)

            // Ball
            PixelView(pixels: PixelIcons.ball, pixelSize: 3)
                .offset(x: ballX, y: ballY)

            // Score dots (top)
            HStack(spacing: 20) {
                // Player score
                HStack(spacing: 3) {
                    ForEach(0..<winScore, id: \.self) { i in
                        Rectangle()
                            .fill(i < playerScore ? Color.white : Color.white.opacity(0.2))
                            .frame(width: 6, height: 6)
                    }
                }

                // AI score
                HStack(spacing: 3) {
                    ForEach(0..<winScore, id: \.self) { i in
                        Rectangle()
                            .fill(i < aiScore ? Color.white.opacity(0.6) : Color.white.opacity(0.2))
                            .frame(width: 6, height: 6)
                    }
                }
            }
            .offset(y: -fieldHeight / 2 - 8)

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
            from: -Double(fieldHeight / 2 - paddleHeight / 2),
            through: Double(fieldHeight / 2 - paddleHeight / 2),
            by: 5,
            sensitivity: .high,
            isContinuous: false,
            isHapticFeedbackEnabled: false
        )
        .onChange(of: crownValue) { oldValue, newValue in
            playerY = CGFloat(-newValue)  // Инвертировано: крутишь "от себя" → ракетка вверх
            // Лёгкий хаптик при движении
            if abs(newValue - oldValue) > 3 {
                HapticManager.shared.play(.selection)
            }
        }
        .scrollIndicators(.hidden)
    }

    private var gameOverView: some View {
        Color.clear
            .onAppear {
                let moodGain = GameConfig.miniGameBaseMood + playerScore * GameConfig.pongMoodMultiplier
                pet.updateProperty(for: .mood, by: moodGain)
                HapticManager.shared.play(playerScore >= winScore ? .success : .notification)
                onGameComplete?()
                dismiss()
            }
    }

    private func startGame() {
        playerScore = 0
        aiScore = 0
        gameOver = false
        resetBall()

        gameTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { _ in
            updateGame()
        }
    }

    private func resetBall() {
        ballX = 0
        ballY = 0
        ballVelocityX = 1.8  // Всегда к AI первым
        ballVelocityY = CGFloat.random(in: -1...1)
        ballPaused = true

        // Пауза 1 секунда перед стартом
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            ballPaused = false
        }
    }

    private func updateGame() {
        guard !gameOver else { return }
        guard !ballPaused else { return }  // Ждём пока пауза не закончится

        ballX += ballVelocityX
        ballY += ballVelocityY

        // Bounce off top/bottom
        let maxY = fieldHeight / 2 - ballSize / 2
        if ballY > maxY || ballY < -maxY {
            ballVelocityY = -ballVelocityY
            ballY = ballY > 0 ? maxY : -maxY
            HapticManager.shared.play(.selection)
        }

        // AI movement - реагирует только когда мяч летит к нему и достаточно близко
        let paddleMaxY = fieldHeight / 2 - paddleHeight / 2
        if ballVelocityX > 0 && ballX > aiReactionThreshold {
            // AI видит мяч и пытается его поймать, но с погрешностью
            let aiError = CGFloat.random(in: -8...8)
            let aiTargetY = ballY + aiError
            let aiDiff = aiTargetY - aiY
            if abs(aiDiff) > 3 {
                aiY += aiDiff > 0 ? aiSpeed : -aiSpeed
            }
        }
        aiY = max(-paddleMaxY, min(paddleMaxY, aiY))

        // Paddle collisions - только если мяч ещё в пределах поля
        let leftPaddleX = -fieldWidth / 2 + paddleWidth * 2 + 6
        let rightPaddleX = fieldWidth / 2 - paddleWidth * 2 - 6
        let leftGoalLine = -fieldWidth / 2
        let rightGoalLine = fieldWidth / 2

        if ballX < leftPaddleX && ballX > leftGoalLine && ballVelocityX < 0 {
            if abs(ballY - playerY) < paddleHeight / 2 + ballSize / 2 {
                ballVelocityX = -ballVelocityX
                ballX = leftPaddleX
                HapticManager.shared.play(.impact)
            }
        }

        if ballX > rightPaddleX && ballX < rightGoalLine && ballVelocityX > 0 {
            if abs(ballY - aiY) < paddleHeight / 2 + ballSize / 2 {
                ballVelocityX = -ballVelocityX
                ballX = rightPaddleX
                HapticManager.shared.play(.selection)
            }
        }

        ballVelocityX = max(-5, min(5, ballVelocityX))
        ballVelocityY = max(-4, min(4, ballVelocityY))

        // Scoring
        if ballX < -fieldWidth / 2 - ballSize {
            aiScore += 1
            HapticManager.shared.play(.error)
            checkGameEnd()
            if !gameOver { resetBall() }
        } else if ballX > fieldWidth / 2 + ballSize {
            playerScore += 1
            HapticManager.shared.play(.success)
            checkGameEnd()
            if !gameOver { resetBall() }
        }
    }

    private func checkGameEnd() {
        if playerScore >= winScore || aiScore >= winScore {
            gameOver = true
            gameTimer?.invalidate()
        }
    }
}
