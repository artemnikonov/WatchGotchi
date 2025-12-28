import SwiftUI

enum PetAction: Int, CaseIterable {
    case feed
    case wash
    case sleep
    case play
    case heal

    var pixels: [[Int]] {
        switch self {
        case .feed: return PixelIcons.food
        case .wash: return PixelIcons.water
        case .sleep: return PixelIcons.sleep
        case .play: return PixelIcons.happy
        case .heal: return PixelIcons.health
        }
    }

    var attribute: Pet.PetAttribute {
        switch self {
        case .feed: return .food
        case .wash: return .hygiene
        case .sleep: return .energy
        case .play: return .mood
        case .heal: return .health
        }
    }
}

struct ActionPicker: View {
    @ObservedObject var pet: Pet
    @Binding var selectedIndex: Int
    let onAction: (PetAction) -> Void
    
    @State private var lastActionTime: Date = .distantPast
    private let actionCooldown: TimeInterval = 1.5  // Защита от случайных нажатий

    private var selectedAction: PetAction {
        PetAction.allCases[selectedIndex]
    }

    private var statValue: Int {
        pet.getValue(for: selectedAction.attribute)
    }

    private var barColor: Color {
        switch statValue {
        case 0..<20: return .red
        case 20..<50: return .yellow
        default: return .green
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            PixelView(pixels: selectedAction.pixels, pixelSize: 2)
                .frame(width: 16, alignment: .center)
                .id(selectedIndex)
                .transition(.asymmetric(
                    insertion: .move(edge: .bottom).combined(with: .opacity),
                    removal: .move(edge: .top).combined(with: .opacity)
                ))

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.white.opacity(0.2))

                    RoundedRectangle(cornerRadius: 2)
                        .fill(barColor)
                        .frame(width: geo.size.width * CGFloat(statValue) / 100)
                        .animation(.easeInOut(duration: 0.3), value: statValue)
                }
            }
            .frame(height: 12)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.1))
        .cornerRadius(8)
        .onTapGesture {
            let now = Date()
            guard now.timeIntervalSince(lastActionTime) >= actionCooldown else { return }
            lastActionTime = now
            onAction(selectedAction)
        }
        .animation(.easeInOut(duration: 0.2), value: selectedIndex)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
        .accessibilityHint("Нажмите чтобы выполнить действие")
        .accessibilityAddTraits(.isButton)
    }
    
    private var accessibilityLabel: String {
        switch selectedAction {
        case .feed: return "Покормить"
        case .wash: return "Помыть"
        case .sleep: return pet.petState.isSleeping ? "Разбудить" : "Уложить спать"
        case .play: return "Поиграть"
        case .heal: return "Вылечить"
        }
    }
    
    private var accessibilityValue: String {
        let statName: String
        switch selectedAction.attribute {
        case .food: statName = "Еда"
        case .hygiene: statName = "Гигиена"
        case .energy: statName = "Энергия"
        case .mood: statName = "Настроение"
        case .health: statName = "Здоровье"
        }
        return "\(statName): \(statValue) процентов"
    }
}

