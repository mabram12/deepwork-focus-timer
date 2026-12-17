import Foundation
import StoreKit

/// One-time "Premium" unlock via StoreKit 2.
///
/// Sideloaded builds cannot reach the App Store, so a hidden developer unlock
/// (tap the version number in Settings 7 times) lets you test premium features.
/// Remove `devUnlock` before shipping to the App Store.
final class PremiumStore: ObservableObject {
    static let productID = "com.mabram12.deepwork.premium"

    @Published private(set) var product: Product?
    @Published private(set) var purchased = false
    @Published private(set) var isBusy = false
    @Published var message: String?
    @Published var devUnlock: Bool {
        didSet { UserDefaults.standard.set(devUnlock, forKey: "devUnlock") }
    }

    var isPremium: Bool { purchased || devUnlock }
    var priceText: String { product?.displayPrice ?? "$4.99" }

    private var updatesTask: Task<Void, Never>?

    init() {
        devUnlock = UserDefaults.standard.bool(forKey: "devUnlock")
        updatesTask = Task { @MainActor [weak self] in
            for await result in Transaction.updates {
                await self?.handle(result)
            }
        }
        Task { @MainActor [weak self] in
            await self?.loadProduct()
            await self?.refreshEntitlements()
        }
    }

    deinit { updatesTask?.cancel() }

    @MainActor
    func loadProduct() async {
        do {
            product = try await Product.products(for: [Self.productID]).first
        } catch {
            product = nil
        }
    }

    @MainActor
    func refreshEntitlements() async {
        var owned = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, t.productID == Self.productID, t.revocationDate == nil {
                owned = true
            }
        }
        purchased = owned
    }

    @MainActor
    func purchase() async {
        guard let product else {
            message = "The App Store isn't reachable from this install. Sideloaded builds can't make purchases; use the developer unlock in Settings to try Premium."
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                await handle(verification)
            case .pending:
                message = "Your purchase is pending approval."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            message = error.localizedDescription
        }
    }

    @MainActor
    func restore() async {
        isBusy = true
        defer { isBusy = false }
        do {
            try await AppStore.sync()
        } catch {
            message = "Restore failed: \(error.localizedDescription)"
        }
        await refreshEntitlements()
        if !purchased { message = message ?? "No previous purchase found." }
    }

    @MainActor
    private func handle(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = result else { return }
        await transaction.finish()
        await refreshEntitlements()
    }
}
