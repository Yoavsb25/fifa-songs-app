import Foundation
import StoreKit
import UIKit

@Observable @MainActor final class EntitlementService: EntitlementServiceProtocol {
    private(set) var state: EntitlementState = .free

    private let productIDs = ProductIDs.all
    private let defaults: UserDefaults
    private var hasActiveStoreKitEntitlement = false
    /// `init(initialState:)` only — keeps that state; `refreshEntitlement()` and scene-activation in the app will not clear it. Use the default init for real StoreKit.
    private var pinsStateForLocalTesting: Bool = false

    nonisolated(unsafe) private var transactionListenerTask: Task<Void, Never>?

    private enum Keys {
        static let promotionalPremiumExpires = "entitlementPromotionalPremiumExpires"
    }

    /// Promotional “premium for a day” is stored locally; not enforced server-side.
    init(userDefaults: UserDefaults = .standard) {
        self.defaults = userDefaults
        applyLocalPromoStateOnColdStart()
        transactionListenerTask = Task { await self.listenForTransactions() }
        Task { await self.refreshEntitlement() }
    }

    /// Test helper: fixed entitlement, no background refresh or local promo load. State is not overwritten by `refreshEntitlement` (e.g. when the app becomes active).
    init(initialState: EntitlementState) {
        self.defaults = .standard
        state = initialState
        pinsStateForLocalTesting = true
    }

    deinit {
        transactionListenerTask?.cancel()
    }

    func canStartRound(roundsPlayedToday: Int) -> Bool {
        switch state {
        case .premium: return true
        case .free: return roundsPlayedToday < 3
        }
    }

    func loadProducts() async throws -> [Product] {
        try await Product.products(for: productIDs)
    }

    func purchase(_ product: Product) async throws -> Bool {
        let scene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene
        let result: Product.PurchaseResult
        if let scene {
            result = try await product.purchase(confirmIn: scene)
        } else {
            result = try await product.purchase()
        }
        switch result {
        case .success(let verification):
            let transaction = try checkVerified(verification)
            await transaction.finish()
            await refreshEntitlement()
            return true
        case .userCancelled, .pending:
            return false
        @unknown default:
            return false
        }
    }

    func restorePurchases() async {
        try? await AppStore.sync()
        await refreshEntitlement()
    }

    func refreshEntitlement() async {
        if pinsStateForLocalTesting { return }
        hasActiveStoreKitEntitlement = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               productIDs.contains(transaction.productID),
               transaction.revocationDate == nil {
                hasActiveStoreKitEntitlement = true
                break
            }
        }
        if hasActiveStoreKitEntitlement {
            state = .premium
            return
        }
        if let expiry = readPromoExpiry(), expiry > Date() {
            state = .premium
            return
        }
        clearPromoExpiry()
        state = .free
    }

    func grantDailyChallengePerfectReward() async -> Bool {
        await refreshEntitlement()
        guard !hasActiveStoreKitEntitlement else { return false }
        let base = max(Date(), readPromoExpiry() ?? .distantPast)
        let newExpiry = base.addingTimeInterval(24 * 60 * 60)
        writePromoExpiry(newExpiry)
        state = .premium
        return true
    }

    private func applyLocalPromoStateOnColdStart() {
        if let expiry = readPromoExpiry() {
            if expiry > Date() {
                state = .premium
            } else {
                clearPromoExpiry()
            }
        }
    }

    private func readPromoExpiry() -> Date? {
        let t = defaults.double(forKey: Keys.promotionalPremiumExpires)
        guard t > 0 else { return nil }
        return Date(timeIntervalSinceReferenceDate: t)
    }

    private func writePromoExpiry(_ date: Date) {
        defaults.set(date.timeIntervalSinceReferenceDate, forKey: Keys.promotionalPremiumExpires)
    }

    private func clearPromoExpiry() {
        defaults.removeObject(forKey: Keys.promotionalPremiumExpires)
    }

    private func listenForTransactions() async {
        for await result in Transaction.updates {
            if case .verified(let transaction) = result {
                await transaction.finish()
                await refreshEntitlement()
            }
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        guard case .verified(let value) = result else {
            throw EntitlementError.failedVerification
        }
        return value
    }
}

enum EntitlementError: Error {
    case failedVerification
}
