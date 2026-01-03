import Foundation
import StoreKit
import Observation

@Observable
@MainActor
class StoreManager {
    static let shared = StoreManager()

    var supporterPack: Product?
    var isPurchased: Bool = false
    var isLoading: Bool = false

    private let productID = "supporter_pack"

    private init() {
        // Загружаем статус покупки из SkinManager (синхронно, быстро)
        isPurchased = SkinManager.shared.skinsUnlocked

        // Загружаем продукты в фоне - НЕ блокирует UI
        Task.detached(priority: .background) {
            await Self.loadProductsBackground()
        }
    }

    // MARK: - Background Product Loading (nonisolated)

    private static func loadProductsBackground() async {
        do {
            let products = try await Product.products(for: ["supporter_pack"])
            if let product = products.first {
                await MainActor.run {
                    shared.supporterPack = product
                }
            }
        } catch {
            print("Failed to load products: \(error)")
        }
    }

    // MARK: - Purchase

    func purchase() async -> Bool {
        guard let product = supporterPack else { return false }

        isLoading = true

        // Выполняем покупку в detached task чтобы не блокировать MainActor
        let success = await Task.detached {
            await Self.performPurchase(product: product)
        }.value

        if success {
            isPurchased = true
            SkinManager.shared.unlockAllSkins()
        }

        isLoading = false
        return success
    }

    private static func performPurchase(product: Product) async -> Bool {
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    return true
                }
                return false
            case .userCancelled, .pending:
                return false
            @unknown default:
                return false
            }
        } catch {
            print("Purchase failed: \(error)")
            return false
        }
    }

    // MARK: - Restore

    func restore() async -> Bool {
        print("🔵 restore() START")
        isLoading = true

        // Выполняем restore в detached task с таймаутом
        print("🔵 restore() launching detached task")
        let success = await Task.detached {
            await Self.performRestore(productID: "supporter_pack", timeout: 5.0)
        }.value
        print("🔵 restore() detached task returned: \(success)")

        if success {
            isPurchased = true
            SkinManager.shared.unlockAllSkins()
        }

        isLoading = false
        print("🔵 restore() END, isLoading=false")
        return success
    }

    private static func performRestore(productID: String, timeout: TimeInterval) async -> Bool {
        // Таймаут - если оффлайн или зависло, просто возвращаем false
        let result = await withTaskGroup(of: Bool.self) { group in
            group.addTask {
                do {
                    try await AppStore.sync()
                    // Проверяем entitlements
                    for await entitlement in Transaction.currentEntitlements {
                        if case .verified(let transaction) = entitlement,
                           transaction.productID == productID {
                            return true
                        }
                    }
                    return false
                } catch {
                    print("Restore failed: \(error)")
                    return false
                }
            }

            group.addTask {
                try? await Task.sleep(for: .seconds(timeout))
                return false
            }

            let res = await group.next() ?? false
            group.cancelAll()
            return res
        }

        return result
    }
}
