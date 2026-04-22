import Foundation

enum EntitlementState {
    case free, premium
}

protocol EntitlementServiceProtocol: AnyObject {
    var state: EntitlementState { get }
    func canStartRound() -> Bool
}
