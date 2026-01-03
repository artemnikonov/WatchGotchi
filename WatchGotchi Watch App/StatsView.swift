import SwiftUI

struct StatsView: View {
    var pet: Pet
    var onResetConfirmed: (() -> Void)? = nil  // Callback для reset
    @Environment(\.dismiss) private var dismiss
    @State private var showResetConfirmation = false
    @State private var lastCoinUpdate: Date = .distantPast
    @State private var isStoreLoading = false
    @State private var backButtonPressed = false
    @State private var resetButtonPressed = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                // Заголовок с кнопкой назад
                HStack {
                    Button(action: {
                        HapticManager.shared.play(.selection)
                        dismiss()
                    }) {
                        PixelView(pixels: UIIcons.backArrow, pixelSize: 2)
                            .opacity(backButtonPressed ? 1.0 : 0.7)
                            .scaleEffect(backButtonPressed ? 1.2 : 1.0)
                            .animation(.easeOut(duration: 0.1), value: backButtonPressed)
                    }
                    .buttonStyle(.plain)
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { _ in backButtonPressed = true }
                            .onEnded { _ in backButtonPressed = false }
                    )
                    Spacer()
                    PixelView(pixels: UIIcons.textStats, pixelSize: 2)
                    Spacer()
                    PixelView(pixels: UIIcons.backArrow, pixelSize: 2)
                        .opacity(0)
                }

                pixelDivider

                // Возраст и стадия
                HStack(spacing: 20) {
                    VStack(spacing: 6) {
                        PixelView(pixels: UIIcons.hourglass, pixelSize: 2)
                        PixelNumberView(number: pet.ageInDays, pixelSize: 2)
                    }

                    VStack(spacing: 6) {
                        PixelView(pixels: UIIcons.stage, pixelSize: 2)
                        stageIndicator
                    }
                }

                pixelDivider

                // Монеты
                TimelineView(.periodic(from: .now, by: 1.0)) { context in
                    coinSection(currentTime: context.date)
                }

                pixelDivider

                // Параметры
                VStack(spacing: 8) {
                    IconStatBar(icon: PixelIcons.food, value: pet.petState.food)
                    IconStatBar(icon: PixelIcons.water, value: pet.petState.hygiene)
                    IconStatBar(icon: PixelIcons.happy, value: pet.petState.mood)
                    IconStatBar(icon: PixelIcons.health, value: pet.petState.health)
                    IconStatBar(icon: PixelIcons.sleep, value: pet.petState.energy)
                }

                pixelDivider

                // Кнопки
                VStack(spacing: 8) {
                    HStack(spacing: 12) {
                        #if DEBUG
                        NavigationLink(destination: DebugView(pet: pet)) {
                            Text("DBG")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.blue.opacity(0.2))
                                .cornerRadius(6)
                        }
                        .buttonStyle(.plain)
                        #endif

                        Button(action: {
                            HapticManager.shared.play(.selection)
                            showResetConfirmation = true
                        }) {
                            HStack(spacing: 6) {
                                PixelView(pixels: UIIcons.reset, pixelSize: 2)
                                PixelView(pixels: UIIcons.textReset, pixelSize: 1.5)
                            }
                            .foregroundColor(.red.opacity(resetButtonPressed ? 1.0 : 0.7))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.red.opacity(resetButtonPressed ? 0.3 : 0.15))
                            .cornerRadius(6)
                            .scaleEffect(resetButtonPressed ? 1.05 : 1.0)
                            .animation(.easeOut(duration: 0.1), value: resetButtonPressed)
                        }
                        .buttonStyle(.plain)
                        .simultaneousGesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { _ in resetButtonPressed = true }
                                .onEnded { _ in resetButtonPressed = false }
                        )
                    }
                }
                .padding(.top, 4)

                // Support секция
                if !StoreManager.shared.isPurchased {
                    pixelDivider

                    VStack(spacing: 6) {
                        Button(action: {
                            isStoreLoading = true
                            Task {
                                let success = await StoreManager.shared.purchase()
                                isStoreLoading = false
                                if success {
                                    HapticManager.shared.play(.success)
                                }
                            }
                        }) {
                            HStack(spacing: 6) {
                                if isStoreLoading {
                                    ProgressView()
                                        .frame(width: 14, height: 14)
                                } else {
                                    PixelView(pixels: PixelIcons.star, pixelSize: 2)
                                }
                                if let product = StoreManager.shared.supporterPack {
                                    Text("Support \(product.displayPrice)")
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                } else {
                                    Text("Support")
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                }
                            }
                            .foregroundColor(.black)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.white)
                            .cornerRadius(6)
                        }
                        .buttonStyle(.plain)
                        .disabled(isStoreLoading || StoreManager.shared.supporterPack == nil)

                        Button(action: {
                            isStoreLoading = true
                            Task {
                                let success = await StoreManager.shared.restore()
                                isStoreLoading = false
                                HapticManager.shared.play(success ? .success : .error)
                            }
                        }) {
                            Text("Restore")
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundColor(.white.opacity(0.4))
                        }
                        .buttonStyle(.plain)
                        .disabled(isStoreLoading)
                    }
                }
            }
            .padding()
        }
        .scrollIndicators(.hidden)
        .onAppear {
            pet.calculateCoins()
        }
        .alert("Reset pet?", isPresented: $showResetConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                dismiss()
                // Задержка чтобы dismiss завершился
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    onResetConfirmed?()
                }
            }
        } message: {
            Text("Pet will be deleted. New game starts from egg.")
        }
        .containerBackground(.black, for: .navigation)
        .navigationBarBackButtonHidden(true)
        .onChange(of: pet.evolutionTrigger) { _, _ in
            dismiss()
        }
    }

    private func coinSection(currentTime: Date) -> some View {
        let seconds = secondsToNextCoin(currentTime: currentTime)
        let minutes = seconds / 60
        let secs = seconds % 60

        if seconds <= 1 && currentTime.timeIntervalSince(lastCoinUpdate) > 2 {
            DispatchQueue.main.async {
                lastCoinUpdate = Date()
                pet.calculateCoins(playHaptic: true)
            }
        }

        return VStack(spacing: 4) {
            HStack(spacing: 4) {
                PixelView(pixels: PixelIcons.coin, pixelSize: 2)
                PixelNumberView(number: pet.petState.coins, pixelSize: 2)
                Text("/")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(.primary.opacity(0.5))
                PixelNumberView(number: GameConfig.maxCoins, pixelSize: 2)
            }
            if pet.petState.coins < GameConfig.maxCoins {
                HStack(spacing: 2) {
                    Text("+")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(.primary.opacity(0.4))
                    PixelView(pixels: PixelIcons.coin, pixelSize: 1)
                        .opacity(0.5)
                    Spacer().frame(width: 4)
                    PixelNumberView(number: minutes, pixelSize: 1)
                        .opacity(0.6)
                    Text(":")
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .foregroundColor(.primary.opacity(0.4))
                    PixelNumberView(number: secs, pixelSize: 1, minDigits: 2)
                        .opacity(0.6)
                }
            } else {
                PixelView(pixels: UIIcons.textMax, pixelSize: 1.5)
                    .opacity(0.6)
            }
        }
        .padding(.vertical, 8)
    }

    private var pixelDivider: some View {
        HStack(spacing: 2) {
            ForEach(0..<20, id: \.self) { i in
                Rectangle()
                    .fill(Color.primary.opacity(i % 2 == 0 ? 0.3 : 0.1))
                    .frame(width: 4, height: 2)
            }
        }
    }

    private var stageIndicator: some View {
        HStack(spacing: 3) {
            ForEach(0..<5, id: \.self) { index in
                Rectangle()
                    .fill(index <= pet.petState.evolutionStage ? Color.white : Color.white.opacity(0.2))
                    .frame(width: 5, height: 5)
            }
        }
    }

    private func secondsToNextCoin(currentTime: Date) -> Int {
        let secondsSinceLast = Int(currentTime.timeIntervalSince(pet.petState.lastCoinTime))
        let secondsPerCoin = GameConfig.coinEarnIntervalMinutes * 60
        let remaining = secondsPerCoin - (secondsSinceLast % secondsPerCoin)
        return max(0, remaining)
    }
}

// Полоса стата с иконкой
struct IconStatBar: View {
    let icon: [[Int]]
    let value: Int

    private var barColor: Color {
        switch value {
        case 0..<20: return .red
        case 20..<50: return .yellow
        default: return .green
        }
    }

    var body: some View {
        HStack(spacing: 8) {
            PixelView(pixels: icon, pixelSize: 1.5)
                .frame(width: 16)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.white.opacity(0.2))

                    RoundedRectangle(cornerRadius: 2)
                        .fill(barColor)
                        .frame(width: geo.size.width * CGFloat(value) / 100)
                }
            }
            .frame(height: 8)

            PixelNumberView(number: value, pixelSize: 1)
                .frame(width: 20, alignment: .trailing)
        }
    }
}

// Отображение числа пиксельными цифрами
struct PixelNumberView: View {
    let number: Int
    let pixelSize: CGFloat
    var minDigits: Int = 1

    private var formattedNumber: String {
        let str = String(number)
        if str.count < minDigits {
            return String(repeating: "0", count: minDigits - str.count) + str
        }
        return str
    }

    var body: some View {
        HStack(spacing: pixelSize) {
            ForEach(Array(formattedNumber.enumerated()), id: \.offset) { _, char in
                if let digit = Int(String(char)), digit < UIIcons.digits.count {
                    PixelView(pixels: UIIcons.digits[digit], pixelSize: pixelSize)
                }
            }
        }
    }
}
