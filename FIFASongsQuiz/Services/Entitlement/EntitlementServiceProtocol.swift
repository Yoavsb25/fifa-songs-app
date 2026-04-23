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
}
