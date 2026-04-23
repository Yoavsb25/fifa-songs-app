import Foundation
import StoreKit

@Observable @MainActor final class EntitlementService: EntitlementServiceProtocol {
    private(set) var state: EntitlementState = .free

    private let productIDs = Set(["com.pitchtunes.premium.monthly", "com.pitchtunes.premium.yearly"])
    nonisolated(unsafe) private var transactionListenerTask: Task<Void, Never>?

    init() {
        transactionListenerTask = Task { await self.listenForTransactions() }
        Task { await self.refreshEntitlement() }
    }

    init(initialState: EntitlementState) {
        state = initialState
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
        let result = try await product.purchase()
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
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               productIDs.contains(transaction.productID),
               transaction.revocationDate == nil {
                state = .premium
                return
            }
        }
        state = .free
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
