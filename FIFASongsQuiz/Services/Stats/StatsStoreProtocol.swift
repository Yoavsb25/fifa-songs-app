import Foundation

protocol StatsStoreProtocol: AnyObject {
    var roundsPlayedToday: Int { get }
    var lastPlayDate: String { get }
    var lastDailyResult: DailyResult? { get }
    var hasPlayedTodaysChallenge: Bool { get }
    var totalScore: Int { get }
    var totalRoundsEver: Int { get }
    var currentDayStreak: Int { get }
    var longestStreak: Int { get }
    var totalSongsHeard: Int { get }
    var eraCorrect: [String: Int] { get }
    var eraTotal: [String: Int] { get }
    var roundHistory: [RoundSummary] { get }
    func accuracy(for era: Song.Era) -> Double?
    func recordRound(score: Int, correctCount: Int, streakPeak: Int, isDaily: Bool,
                     eraAnswers: [(era: Song.Era, isCorrect: Bool)])
    func resetDailyCountIfNeeded()
}
