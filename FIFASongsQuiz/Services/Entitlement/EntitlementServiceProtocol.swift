import Foundation
import StoreKit

enum EntitlementState: Equatable {
    case free, premium
}

protocol EntitlementServiceProtocol: AnyObject {
    var state: EntitlementState { get }
    func canStartRound(roundsPlayedToday: Int) -> Bool
    func loadProducts() async throws -> [Product]
    func purchase(_ product: Product) async throws -> Bool
    func restorePurchases() async
    /// Reconciles StoreKit with locally stored daily-challenge promotional premium. Call on launch and when returning to foreground.
    func refreshEntitlement() async
    /// Awards 24h promotional premium for a perfect daily score. Client-trust only. Returns `true` if time was added (skipped for active subscribers).
    func grantDailyChallengePerfectReward() async -> Bool
}
