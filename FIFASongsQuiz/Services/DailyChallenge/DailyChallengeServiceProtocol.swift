import Foundation

protocol DailyChallengeServiceProtocol: AnyObject {
    var state: DailyChallengeState { get }
    func fetchTodayChallenge() async
}
