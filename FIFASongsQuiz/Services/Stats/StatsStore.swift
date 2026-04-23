import Foundation

struct DailyResult: Codable, Equatable {
    let date: String
    let score: Int
    let correctCount: Int
    let streakPeak: Int
}

@Observable final class StatsStore: StatsStoreProtocol {

    private(set) var roundsPlayedToday: Int
    private(set) var lastPlayDate: String
    private(set) var lastDailyResult: DailyResult?
    private(set) var totalScore: Int
    private(set) var totalRoundsEver: Int
    private(set) var currentDayStreak: Int

    var hasPlayedTodaysChallenge: Bool {
        lastDailyResult?.date == DateUtils.todayISO()
    }

    private let defaults: UserDefaults

    private enum Keys {
        static let roundsPlayedToday = "statsRoundsPlayedToday"
        static let lastPlayDate = "statsLastPlayDate"
        static let lastDailyResult = "statsLastDailyResult"
        static let totalScore = "statsTotalScore"
        static let totalRoundsEver = "statsTotalRoundsEver"
        static let currentDayStreak = "statsCurrentDayStreak"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        roundsPlayedToday = defaults.integer(forKey: Keys.roundsPlayedToday)
        lastPlayDate = defaults.string(forKey: Keys.lastPlayDate) ?? ""
        totalScore = defaults.integer(forKey: Keys.totalScore)
        totalRoundsEver = defaults.integer(forKey: Keys.totalRoundsEver)
        currentDayStreak = defaults.integer(forKey: Keys.currentDayStreak)
        if let data = defaults.data(forKey: Keys.lastDailyResult) {
            lastDailyResult = try? JSONDecoder().decode(DailyResult.self, from: data)
        }
    }

    func recordRound(score: Int, correctCount: Int, streakPeak: Int, isDaily: Bool) {
        let today = DateUtils.todayISO()

        if lastPlayDate != today {
            let newStreak = isConsecutiveDay(from: lastPlayDate, to: today)
                ? currentDayStreak + 1
                : 1
            currentDayStreak = newStreak
            defaults.set(currentDayStreak, forKey: Keys.currentDayStreak)
        }

        lastPlayDate = today
        defaults.set(today, forKey: Keys.lastPlayDate)

        totalScore += score
        totalRoundsEver += 1
        defaults.set(totalScore, forKey: Keys.totalScore)
        defaults.set(totalRoundsEver, forKey: Keys.totalRoundsEver)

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
        let today = DateUtils.todayISO()
        guard lastPlayDate != today else { return }
        roundsPlayedToday = 0
        defaults.set(0, forKey: Keys.roundsPlayedToday)
    }

    private func isConsecutiveDay(from previousISO: String, to currentISO: String) -> Bool {
        guard !previousISO.isEmpty else { return false }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        guard let prev = formatter.date(from: previousISO),
              let curr = formatter.date(from: currentISO) else { return false }
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day], from: prev, to: curr)
        return components.day == 1
    }
}
