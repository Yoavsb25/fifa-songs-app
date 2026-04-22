import Foundation

@Observable final class EntitlementService: EntitlementServiceProtocol {
    private(set) var state: EntitlementState = .premium

    func canStartRound() -> Bool { true }
}
