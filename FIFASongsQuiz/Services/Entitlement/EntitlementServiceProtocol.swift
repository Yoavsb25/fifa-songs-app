import Foundation

enum EntitlementState: Equatable {
    case free, premium
}

protocol EntitlementServiceProtocol: AnyObject {
    var state: EntitlementState { get }
    func canStartRound(roundsPlayedToday: Int) -> Bool
}
