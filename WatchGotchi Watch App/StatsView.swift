import SwiftUI

struct StatsView: View {
    @ObservedObject var pet: Pet
    @Environment(\.dismiss) private var dismiss
    @State private var showResetConfirmation = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Заголовок STATS
                PixelView(pixels: UIIcons.textStats, pixelSize: 2)
                    .padding(.top, 8)

                // Возраст и стадия
                HStack(spacing: 20) {
                    // Age
                    VStack(spacing: 6) {
                        PixelView(pixels: UIIcons.hourglass, pixelSize: 2)
                        PixelNumberView(number: pet.ageInDays, pixelSize: 2)
                    }

                    // Stage
                    VStack(spacing: 6) {
                        PixelView(pixels: UIIcons.stage, pixelSize: 2)
                        stageIndicator
                    }
                }
                .padding(.vertical, 8)

                // Параметры с иконками
                VStack(spacing: 8) {
                    IconStatBar(icon: PixelIcons.food, value: pet.petState.food)
                    IconStatBar(icon: PixelIcons.water, value: pet.petState.hygiene)
                    IconStatBar(icon: PixelIcons.sleep, value: pet.petState.energy)
                    IconStatBar(icon: PixelIcons.happy, value: pet.petState.mood)
                    IconStatBar(icon: PixelIcons.health, value: pet.petState.health)
                }

                // Статусы
                HStack(spacing: 12) {
                    if pet.petState.isSleeping {
                        PixelView(pixels: PixelIcons.sleep, pixelSize: 2)
                            .opacity(0.6)
                    }
                    if pet.petState.messCount > 0 {
                        HStack(spacing: 2) {
                            ForEach(0..<pet.petState.messCount, id: \.self) { _ in
                                Circle()
                                    .fill(Color.white.opacity(0.5))
                                    .frame(width: 6, height: 6)
                            }
                        }
                    }
                }
                .frame(height: 20)

                // Кнопка сброса
                Button(action: {
                    showResetConfirmation = true
                }) {
                    PixelView(pixels: UIIcons.reset, pixelSize: 2)
                        .opacity(0.5)
                }
                .buttonStyle(.plain)
                .padding(.top, 8)
            }
            .padding()
        }
        .scrollIndicators(.hidden)
        .alert("Reset pet?", isPresented: $showResetConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                pet.resetPet()
                dismiss()
            }
        } message: {
            Text("Pet will be deleted. New game starts from egg.")
        }
    }

    // Индикатор стадии (точки)
    private var stageIndicator: some View {
        HStack(spacing: 3) {
            ForEach(0..<5, id: \.self) { index in
                Circle()
                    .fill(index <= pet.petState.evolutionStage ? Color.white : Color.white.opacity(0.2))
                    .frame(width: 5, height: 5)
            }
        }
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

    var body: some View {
        HStack(spacing: pixelSize) {
            ForEach(Array(String(number).enumerated()), id: \.offset) { _, char in
                if let digit = Int(String(char)), digit < UIIcons.digits.count {
                    PixelView(pixels: UIIcons.digits[digit], pixelSize: pixelSize)
                }
            }
        }
    }
}
