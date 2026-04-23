import Foundation

@Observable final class EntitlementService: EntitlementServiceProtocol {
    private(set) var state: EntitlementState = .free

    func canStartRound(roundsPlayedToday: Int) -> Bool {
        switch state {
        case .premium: return true
        case .free: return roundsPlayedToday < 3
        }
    }
}
