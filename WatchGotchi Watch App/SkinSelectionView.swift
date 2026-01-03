import SwiftUI

struct SkinSelectionView: View {
    @Environment(\.dismiss) private var dismiss

    var onSelect: ((SkinType) -> Void)? = nil

    @State private var currentIndex: Int = 0
    @State private var crownValue: Double = 0

    private let allSkins = SkinType.allCases

    private var currentSkin: SkinType {
        allSkins[currentIndex]
    }

    private var isLocked: Bool {
        !SkinManager.shared.isAvailable(currentSkin)
    }

    private var canGoLeft: Bool {
        currentIndex > 0
    }

    private var canGoRight: Bool {
        currentIndex < allSkins.count - 1
    }

    var body: some View {
        VStack(spacing: 12) {
            Spacer()

            // Карусель: стрелка < | спрайт | стрелка >
            HStack(spacing: 16) {
                // Стрелка влево
                Button(action: goLeft) {
                    PixelView(pixels: UIIcons.arrowLeft, pixelSize: 3)
                        .opacity(canGoLeft ? 0.8 : 0.2)
                }
                .buttonStyle(.plain)
                .disabled(!canGoLeft)

                // Спрайт персонажа
                ZStack {
                    let sprites = SkinSprites.sprites(for: currentSkin)
                    PixelView(pixels: sprites.baby.idle1, pixelSize: 5)
                        .opacity(isLocked ? 0.3 : 1.0)

                    if isLocked {
                        PixelView(pixels: PixelIcons.lock, pixelSize: 3)
                    }
                }
                .frame(width: 60, height: 60)

                // Стрелка вправо
                Button(action: goRight) {
                    PixelView(pixels: UIIcons.arrowRight, pixelSize: 3)
                        .opacity(canGoRight ? 0.8 : 0.2)
                }
                .buttonStyle(.plain)
                .disabled(!canGoRight)
            }

            // Индикатор точек
            HStack(spacing: 4) {
                ForEach(0..<allSkins.count, id: \.self) { index in
                    Rectangle()
                        .fill(index == currentIndex ? Color.white : Color.white.opacity(0.3))
                        .frame(width: 6, height: 6)
                }
            }

            Spacer()

            // Кнопка подтверждения
            Button(action: selectSkin) {
                PixelView(pixels: PixelIcons.check, pixelSize: 3)
                    .opacity(isLocked ? 0.3 : 0.8)
            }
            .buttonStyle(.plain)
            .padding(.bottom, 8)
        }
        .focusable(true)
        .digitalCrownRotation(
            $crownValue,
            from: 0,
            through: Double(allSkins.count - 1),
            by: 0.5,
            sensitivity: .low,
            isContinuous: false,
            isHapticFeedbackEnabled: true
        )
        .onChange(of: crownValue) { _, newValue in
            let newIndex = Int(newValue.rounded())
            if newIndex != currentIndex && newIndex >= 0 && newIndex < allSkins.count {
                currentIndex = newIndex
                HapticManager.shared.play(.selection)
            }
        }
        .scrollIndicators(.hidden)
        .toolbar(.hidden)
    }

    private func goLeft() {
        guard canGoLeft else { return }
        currentIndex -= 1
        crownValue = Double(currentIndex)
        HapticManager.shared.play(.selection)
    }

    private func goRight() {
        guard canGoRight else { return }
        currentIndex += 1
        crownValue = Double(currentIndex)
        HapticManager.shared.play(.selection)
    }

    private func selectSkin() {
        guard !isLocked else {
            HapticManager.shared.play(.error)
            return
        }
        HapticManager.shared.play(.success)
        if let onSelect = onSelect {
            onSelect(currentSkin)
        } else {
            _ = SkinManager.shared.selectSkin(currentSkin)
            dismiss()
        }
    }
}
