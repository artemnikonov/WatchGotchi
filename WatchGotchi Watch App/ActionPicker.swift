import SwiftUI

enum PetAction: Int, CaseIterable {
    case feed
    case wash
    case play
    case heal
    case sleep  // В конце, т.к. не тратит монеты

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
    var pet: Pet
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

    private var canPerform: Bool {
        pet.canPerformAction(for: selectedAction.attribute)
    }

    private var actionCost: Int {
        selectedAction.attribute.coinCost
    }

    private var barColor: Color {
        switch statValue {
        case 0..<20: return .red
        case 20..<50: return .yellow
        default: return .green
        }
    }

    var body: some View {
        Button(action: handleTap) {
            actionContent
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(backgroundOpacity)
                .cornerRadius(8)
                .opacity(canPerform ? 1.0 : 0.5)
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.2), value: selectedIndex)
        .animation(.easeInOut(duration: 0.2), value: canPerform)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
        .accessibilityHint(canPerform ? "Tap to perform action" : "Not enough resources")
    }

    private var backgroundOpacity: Color {
        Color.white.opacity(canPerform ? 0.1 : 0.05)
    }

    private var actionContent: some View {
        HStack(spacing: 12) {
            actionIcon
            progressBar
            if actionCost > 0 {
                costIndicator
            }
        }
    }

    private var actionIcon: some View {
        PixelView(pixels: selectedAction.pixels, pixelSize: 2)
            .frame(width: 16, alignment: .center)
            .id(selectedIndex)
            .transition(.asymmetric(
                insertion: .move(edge: .bottom).combined(with: .opacity),
                removal: .move(edge: .top).combined(with: .opacity)
            ))
    }

    private var progressBar: some View {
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

    private var costIndicator: some View {
        HStack(spacing: 2) {
            PixelView(pixels: PixelIcons.coin, pixelSize: 1.5)
            PixelNumberView(number: actionCost, pixelSize: 1.5)
        }
        .opacity(canPerform ? 0.6 : 0.3)
    }

    private func handleTap() {
        let now = Date()
        guard now.timeIntervalSince(lastActionTime) >= actionCooldown else { return }
        guard canPerform else {
            HapticManager.shared.play(.error)
            return
        }
        lastActionTime = now
        onAction(selectedAction)
    }
    
    private var accessibilityLabel: String {
        switch selectedAction {
        case .feed: return "Feed"
        case .wash: return "Wash"
        case .sleep: return pet.petState.isSleeping ? "Wake up" : "Put to sleep"
        case .play: return "Play"
        case .heal: return "Heal"
        }
    }

    private var accessibilityValue: String {
        let statName: String
        switch selectedAction.attribute {
        case .food: statName = "Food"
        case .hygiene: statName = "Hygiene"
        case .energy: statName = "Energy"
        case .mood: statName = "Mood"
        case .health: statName = "Health"
        }
        return "\(statName): \(statValue) percent"
    }
}

