import Foundation

protocol StatsStoreProtocol: AnyObject {
    var roundsPlayedToday: Int { get }
    var lastPlayDate: String { get }
    var lastDailyResult: DailyResult? { get }
    var hasPlayedTodaysChallenge: Bool { get }
    var totalScore: Int { get }
    var totalRoundsEver: Int { get }
    var currentDayStreak: Int { get }
    func recordRound(score: Int, correctCount: Int, streakPeak: Int, isDaily: Bool)
    func resetDailyCountIfNeeded()
}
