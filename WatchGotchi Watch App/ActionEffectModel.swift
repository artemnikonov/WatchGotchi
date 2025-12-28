import SwiftUI

struct ParticleData: Identifiable {
    let id = UUID()
    var x: CGFloat
    var pixels: [[Int]]
    var delay: Double = 0
}

class ActionEffectModel: ObservableObject {
    @Published var particles: [ParticleData] = []
}
