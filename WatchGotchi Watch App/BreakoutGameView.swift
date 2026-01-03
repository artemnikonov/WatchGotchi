import SwiftUI

struct BreakoutGameView: View {
    var pet: Pet
    var onGameComplete: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    // Game state
    @State private var paddleX: CGFloat = 0
    @State private var ballX: CGFloat = 0
    @State private var ballY: CGFloat = 30
    @State private var ballVelocityX: CGFloat = 1.0
    @State private var ballVelocityY: CGFloat = -1.2
    @State private var blocks: [Block] = []
    @State private var score: Int = 0
    @State private var lives: Int = 3
    @State private var gameOver: Bool = false
    @State private var gameWon: Bool = false
    @State private var crownValue: Double = 0

    // Game constants
    private let fieldWidth: CGFloat = 150
    private let fieldHeight: CGFloat = 120
    private let paddleWidth: CGFloat = 24
    private let paddleHeight: CGFloat = 6
    private let ballSize: CGFloat = 6
    private let blockWidth: CGFloat = 20
    private let blockHeight: CGFloat = 8
    private let blockRows = 3
    private let blockCols = 6
    private let totalBlocks = 18

    @State private var gameTimer: Timer?
    @State private var closeButtonPressed = false
    @State private var ballPaused = true  // Пауза перед стартом мяча

    struct Block: Identifiable {
        let id = UUID()
        var x: CGFloat
        var y: CGFloat
        var alive: Bool = true
    }

    var body: some View {
        ZStack {
            if gameOver || gameWon {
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
            // Lives (top right) - small dots
            HStack(spacing: 4) {
                Spacer()
                ForEach(0..<3, id: \.self) { i in
                    PixelView(pixels: PixelIcons.ball, pixelSize: 2)
                        .opacity(i < lives ? 1.0 : 0.2)
                }
            }
            .offset(x: -8, y: -fieldHeight / 2 - 6)

            // Blocks
            ForEach(blocks.filter { $0.alive }) { block in
                PixelView(pixels: PixelIcons.block, pixelSize: 3)
                    .opacity(opacityForBlock(at: block.y))
                    .offset(x: block.x, y: block.y)
            }

            // Paddle
            PixelView(pixels: PixelIcons.paddleH, pixelSize: 3)
                .offset(x: paddleX, y: fieldHeight / 2 - paddleHeight - 8)

            // Ball
            PixelView(pixels: PixelIcons.ball, pixelSize: 3)
                .offset(x: ballX, y: ballY)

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
            from: -Double(fieldWidth / 2 - paddleWidth / 2),
            through: Double(fieldWidth / 2 - paddleWidth / 2),
            by: 6,
            sensitivity: .high,
            isContinuous: false,
            isHapticFeedbackEnabled: false
        )
        .onChange(of: crownValue) { oldValue, newValue in
            paddleX = CGFloat(newValue)
            // Лёгкий хаптик при движении
            if abs(newValue - oldValue) > 4 {
                HapticManager.shared.play(.selection)
            }
        }
        .scrollIndicators(.hidden)
    }

    private func opacityForBlock(at y: CGFloat) -> Double {
        // Blocks higher up are slightly dimmer
        let normalizedY = (y + fieldHeight / 2) / fieldHeight
        return 0.5 + normalizedY * 0.5
    }

    private var gameOverView: some View {
        Color.clear
            .onAppear {
                let moodGain = GameConfig.miniGameBaseMood + score * GameConfig.breakoutMoodMultiplier
                pet.updateProperty(for: .mood, by: moodGain)
                HapticManager.shared.play(gameWon ? .success : .notification)
                onGameComplete?()
                dismiss()
            }
    }

    private func startGame() {
        score = 0
        lives = 3
        gameOver = false
        gameWon = false
        setupBlocks()
        resetBall()

        gameTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { _ in
            updateGame()
        }
    }

    private func setupBlocks() {
        blocks = []
        let startX = -fieldWidth / 2 + blockWidth / 2 + 12
        let startY = -fieldHeight / 2 + blockHeight / 2 + 24

        for row in 0..<blockRows {
            for col in 0..<blockCols {
                let x = startX + CGFloat(col) * (blockWidth + 2)
                let y = startY + CGFloat(row) * (blockHeight + 2)
                blocks.append(Block(x: x, y: y))
            }
        }
    }

    private func resetBall() {
        ballX = 0
        ballY = 30
        ballVelocityX = Bool.random() ? 1.0 : -1.0
        ballVelocityY = -1.2
        ballPaused = true

        // Пауза 1 секунда перед стартом
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            ballPaused = false
        }
    }

    private func updateGame() {
        guard !gameOver && !gameWon else { return }
        guard !ballPaused else { return }  // Ждём пока пауза не закончится

        ballX += ballVelocityX
        ballY += ballVelocityY

        // Bounce off walls
        let maxX = fieldWidth / 2 - ballSize / 2
        if ballX > maxX || ballX < -maxX {
            ballVelocityX = -ballVelocityX
            ballX = ballX > 0 ? maxX : -maxX
            HapticManager.shared.play(.selection)
        }

        // Bounce off top
        let minY = -fieldHeight / 2 + ballSize / 2
        if ballY < minY {
            ballVelocityY = -ballVelocityY
            ballY = minY
            HapticManager.shared.play(.selection)
        }

        // Ball fell
        let maxY = fieldHeight / 2
        if ballY > maxY {
            lives -= 1
            HapticManager.shared.play(.error)
            if lives <= 0 {
                gameOver = true
                gameTimer?.invalidate()
            } else {
                resetBall()
            }
            return
        }

        // Paddle collision
        let paddleTop = fieldHeight / 2 - paddleHeight - 8 - paddleHeight / 2
        let paddleBottom = fieldHeight / 2 - 8
        if ballY + ballSize / 2 > paddleTop && ballY < paddleBottom {
            if abs(ballX - paddleX) < paddleWidth / 2 + ballSize / 2 {
                ballVelocityY = -abs(ballVelocityY)
                ballY = paddleTop - ballSize / 2
                HapticManager.shared.play(.impact)
            }
        }

        // Block collisions
        for i in blocks.indices {
            guard blocks[i].alive else { continue }
            let block = blocks[i]

            if abs(ballX - block.x) < blockWidth / 2 + ballSize / 2 &&
               abs(ballY - block.y) < blockHeight / 2 + ballSize / 2 {
                blocks[i].alive = false
                score += 1
                HapticManager.shared.play(.success)

                let overlapX = blockWidth / 2 + ballSize / 2 - abs(ballX - block.x)
                let overlapY = blockHeight / 2 + ballSize / 2 - abs(ballY - block.y)

                if overlapX < overlapY {
                    ballVelocityX = -ballVelocityX
                } else {
                    ballVelocityY = -ballVelocityY
                }
                break
            }
        }

        // Check win
        if blocks.filter({ $0.alive }).isEmpty {
            gameWon = true
            gameTimer?.invalidate()
        }

        ballVelocityX = max(-3, min(3, ballVelocityX))
        ballVelocityY = max(-3, min(3, ballVelocityY))
    }
}
