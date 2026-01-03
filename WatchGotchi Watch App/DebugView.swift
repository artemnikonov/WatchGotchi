import SwiftUI

struct DebugView: View {
    @Bindable var pet: Pet
    @Environment(\.dismiss) private var dismiss

    @State private var showCatchGame = false
    @State private var showPongGame = false
    @State private var showBreakoutGame = false
    @State private var showSkinSelection = false
    @State private var isPurchasedToggle: Bool = StoreManager.shared.isPurchased

    private let stageNames = ["Egg", "Baby", "Child", "Teen", "Adult"]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Header
                HStack {
                    Button(action: { dismiss() }) {
                        PixelView(pixels: UIIcons.backArrow, pixelSize: 2)
                            .opacity(0.7)
                    }
                    .buttonStyle(.plain)
                    Spacer()
                    Text("DEBUG")
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                    Spacer()
                    PixelView(pixels: UIIcons.backArrow, pixelSize: 2)
                        .opacity(0)
                }

                // Evolution Stage
                VStack(spacing: 4) {
                    HStack {
                        Text("Stage: \(stageNames[pet.petState.evolutionStage])")
                            .font(.system(size: 12, design: .monospaced))
                        Spacer()
                        Button("Test") {
                            pet.evolutionTrigger += 1
                        }
                        .font(.system(size: 10, weight: .bold))
                        .buttonStyle(.plain)
                        .foregroundColor(.yellow)
                    }
                    HStack(spacing: 8) {
                        ForEach(0..<5) { stage in
                            Button(action: {
                                pet.petState.evolutionStage = stage
                                if stage > 0 && pet.petState.hatchTime == nil {
                                    pet.petState.hatchTime = Date()
                                }
                            }) {
                                Text(stageNames[stage].prefix(1))
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .frame(width: 24, height: 24)
                                    .background(pet.petState.evolutionStage == stage ? Color.blue : Color.gray.opacity(0.3))
                                    .cornerRadius(4)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider()

                // Stats
                VStack(spacing: 12) {
                    DebugStatRow(label: "Food", value: $pet.petState.food)
                    DebugStatRow(label: "Hygiene", value: $pet.petState.hygiene)
                    DebugStatRow(label: "Energy", value: $pet.petState.energy)
                    DebugStatRow(label: "Mood", value: $pet.petState.mood)
                    DebugStatRow(label: "Health", value: $pet.petState.health)
                }

                Divider()

                // Coins & Mess
                VStack(spacing: 8) {
                    HStack {
                        Text("Coins")
                            .font(.system(size: 10, design: .monospaced))
                            .frame(width: 40, alignment: .leading)
                        Button("-") { pet.petState.coins = max(0, pet.petState.coins - 1) }
                            .buttonStyle(.plain)
                        Text("\(pet.petState.coins)")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .frame(width: 28)
                        Button("+") { pet.petState.coins = min(GameConfig.maxCoins, pet.petState.coins + 1) }
                            .buttonStyle(.plain)
                        Button("Max") { pet.petState.coins = GameConfig.maxCoins }
                            .font(.system(size: 8))
                            .buttonStyle(.plain)
                    }

                    HStack {
                        Text("Mess")
                            .font(.system(size: 10, design: .monospaced))
                            .frame(width: 40, alignment: .leading)
                        Button("-") {
                            if pet.petState.messCount > 0 {
                                pet.petState.messCount -= 1
                                if !pet.petState.messPositions.isEmpty {
                                    pet.petState.messPositions.removeLast()
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        Text("\(pet.petState.messCount)")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .frame(width: 28)
                        Button("+") {
                            if pet.petState.messCount < GameConfig.messMaxCount {
                                pet.petState.messCount += 1
                                let x = Double.random(in: -50...50)
                                let y = Double.random(in: -4...4)
                                pet.petState.messPositions.append([x, y])
                            }
                        }
                        .buttonStyle(.plain)
                        Button("Max") {
                            let toAdd = GameConfig.messMaxCount - pet.petState.messCount
                            for _ in 0..<toAdd {
                                let x = Double.random(in: -50...50)
                                let y = Double.random(in: -4...4)
                                pet.petState.messPositions.append([x, y])
                            }
                            pet.petState.messCount = GameConfig.messMaxCount
                        }
                        .font(.system(size: 8))
                        .buttonStyle(.plain)
                    }
                }

                Divider()

                // Toggles
                VStack(spacing: 8) {
                    Toggle("Sleeping", isOn: $pet.petState.isSleeping)
                        .font(.system(size: 12, design: .monospaced))
                    Toggle("Dead", isOn: $pet.petState.isDead)
                        .font(.system(size: 12, design: .monospaced))
                }

                Divider()

                // Quick presets
                VStack(spacing: 8) {
                    Text("Presets")
                        .font(.system(size: 10, design: .monospaced))
                        .opacity(0.6)

                    HStack(spacing: 8) {
                        PresetButton(title: "Happy") {
                            pet.petState.food = 100
                            pet.petState.hygiene = 100
                            pet.petState.energy = 100
                            pet.petState.mood = 100
                            pet.petState.health = 100
                        }
                        PresetButton(title: "Critical") {
                            pet.petState.food = 10
                            pet.petState.hygiene = 10
                            pet.petState.energy = 10
                            pet.petState.mood = 10
                            pet.petState.health = 15
                        }
                    }
                    HStack(spacing: 8) {
                        PresetButton(title: "Hungry") {
                            pet.petState.food = 5
                            pet.petState.mood = 20
                        }
                        PresetButton(title: "Dirty") {
                            pet.petState.hygiene = 5
                            pet.petState.messCount = 4
                            pet.petState.messPositions = (0..<4).map { _ in
                                [Double.random(in: -50...50), Double.random(in: -4...4)]
                            }
                        }
                    }
                }

                Divider()

                // Mini-games
                VStack(spacing: 8) {
                    Text("Mini-games")
                        .font(.system(size: 10, design: .monospaced))
                        .opacity(0.6)

                    HStack(spacing: 6) {
                        PresetButton(title: "Catch") {
                            showCatchGame = true
                        }
                        PresetButton(title: "Pong") {
                            showPongGame = true
                        }
                        PresetButton(title: "Breakout") {
                            showBreakoutGame = true
                        }
                    }
                }

                Divider()

                // Skin
                VStack(spacing: 8) {
                    HStack {
                        Text("Skin")
                            .font(.system(size: 10, design: .monospaced))
                            .opacity(0.6)
                        Spacer()
                        Text(SkinManager.shared.currentSkin.displayName)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                    }

                    Button(action: { showSkinSelection = true }) {
                        Text("Change Skin")
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.purple.opacity(0.3))
                            .cornerRadius(4)
                    }
                    .buttonStyle(.plain)
                }

                Divider()

                // Purchase status
                VStack(spacing: 8) {
                    Text("Store")
                        .font(.system(size: 10, design: .monospaced))
                        .opacity(0.6)

                    Toggle("Purchased", isOn: $isPurchasedToggle)
                    .font(.system(size: 12, design: .monospaced))
                }

                Divider()

                // Tests
                VStack(spacing: 8) {
                    Text("Tests")
                        .font(.system(size: 10, design: .monospaced))
                        .opacity(0.6)

                    Button(action: {
                        PetLogicTests.runAll()
                    }) {
                        Text("Run All Tests")
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.green.opacity(0.3))
                            .cornerRadius(4)
                    }
                    .buttonStyle(.plain)

                    Text("Output in console")
                        .font(.system(size: 8, design: .monospaced))
                        .opacity(0.4)
                }
            }
            .padding()
        }
        .scrollIndicators(.hidden)
        .containerBackground(.black, for: .navigation)
        .navigationBarBackButtonHidden(true)
        .onChange(of: pet.evolutionTrigger) { _, _ in
            dismiss()
        }
        .fullScreenCover(isPresented: $showCatchGame) {
            CatchGameView(pet: pet)
        }
        .fullScreenCover(isPresented: $showPongGame) {
            PongGameView(pet: pet)
        }
        .fullScreenCover(isPresented: $showBreakoutGame) {
            BreakoutGameView(pet: pet)
        }
        .fullScreenCover(isPresented: $showSkinSelection) {
            SkinSelectionView(onSelect: { skin in
                _ = SkinManager.shared.selectSkin(skin)
                showSkinSelection = false
            })
        }
        .onChange(of: isPurchasedToggle) { _, newValue in
            if newValue {
                SkinManager.shared.unlockAllSkins()
            } else {
                SkinManager.shared.resetPurchase()
            }
            StoreManager.shared.isPurchased = newValue
        }
    }
}

struct DebugStatRow: View {
    let label: String
    @Binding var value: Int

    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 10, design: .monospaced))
                .frame(width: 50, alignment: .leading)

            HStack(spacing: 4) {
                Button("-10") { value = max(0, value - 10) }
                    .font(.system(size: 8))
                    .buttonStyle(.plain)
                Button("-") { value = max(0, value - 1) }
                    .buttonStyle(.plain)
            }

            Text("\(value)")
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .frame(width: 28)

            HStack(spacing: 4) {
                Button("+") { value = min(100, value + 1) }
                    .buttonStyle(.plain)
                Button("+10") { value = min(100, value + 10) }
                    .font(.system(size: 8))
                    .buttonStyle(.plain)
            }
        }
    }
}

struct PresetButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.blue.opacity(0.3))
                .cornerRadius(4)
        }
        .buttonStyle(.plain)
    }
}
