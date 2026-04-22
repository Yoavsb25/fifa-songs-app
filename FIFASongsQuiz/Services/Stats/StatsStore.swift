import Foundation

struct DailyResult: Codable, Equatable {
    let date: String
    let score: Int
    let correctCount: Int
    let streakPeak: Int
}

@Observable final class StatsStore {

    private(set) var roundsPlayedToday: Int
    private(set) var lastPlayDate: String
    private(set) var lastDailyResult: DailyResult?

    var hasPlayedTodaysChallenge: Bool {
        lastDailyResult?.date == Self.todayISO()
    }

    private let defaults: UserDefaults

    private enum Keys {
        static let roundsPlayedToday = "statsRoundsPlayedToday"
        static let lastPlayDate = "statsLastPlayDate"
        static let lastDailyResult = "statsLastDailyResult"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        roundsPlayedToday = defaults.integer(forKey: Keys.roundsPlayedToday)
        lastPlayDate = defaults.string(forKey: Keys.lastPlayDate) ?? ""
        if let data = defaults.data(forKey: Keys.lastDailyResult) {
            lastDailyResult = try? JSONDecoder().decode(DailyResult.self, from: data)
        }
    }

    func recordRound(score: Int, correctCount: Int, streakPeak: Int, isDaily: Bool) {
        let today = Self.todayISO()
        lastPlayDate = today
        defaults.set(today, forKey: Keys.lastPlayDate)

        if isDaily {
            let result = DailyResult(date: today, score: score, correctCount: correctCount, streakPeak: streakPeak)
            lastDailyResult = result
            if let data = try? JSONEncoder().encode(result) {
                defaults.set(data, forKey: Keys.lastDailyResult)
            }
        } else {
            roundsPlayedToday += 1
            defaults.set(roundsPlayedToday, forKey: Keys.roundsPlayedToday)
        }
    }

    func resetDailyCountIfNeeded() {
        let today = Self.todayISO()
        guard lastPlayDate != today else { return }
        roundsPlayedToday = 0
        defaults.set(0, forKey: Keys.roundsPlayedToday)
    }

    static func todayISO() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter.string(from: Date())
    }
}
