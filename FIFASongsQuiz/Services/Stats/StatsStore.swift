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
    private(set) var longestStreak: Int
    private(set) var totalSongsHeard: Int
    private(set) var eraCorrect: [String: Int]
    private(set) var eraTotal: [String: Int]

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
        static let longestStreak = "statsLongestStreak"
        static let totalSongsHeard = "statsTotalSongsHeard"
        static let eraCorrect = "statsEraCorrect"
        static let eraTotal = "statsEraTotal"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        roundsPlayedToday = defaults.integer(forKey: Keys.roundsPlayedToday)
        lastPlayDate = defaults.string(forKey: Keys.lastPlayDate) ?? ""
        totalScore = defaults.integer(forKey: Keys.totalScore)
        totalRoundsEver = defaults.integer(forKey: Keys.totalRoundsEver)
        currentDayStreak = defaults.integer(forKey: Keys.currentDayStreak)
        longestStreak = defaults.integer(forKey: Keys.longestStreak)
        totalSongsHeard = defaults.integer(forKey: Keys.totalSongsHeard)
        if let data = defaults.data(forKey: Keys.lastDailyResult) {
            lastDailyResult = try? JSONDecoder().decode(DailyResult.self, from: data)
        }
        eraCorrect = (defaults.data(forKey: Keys.eraCorrect)
            .flatMap { try? JSONDecoder().decode([String: Int].self, from: $0) }) ?? [:]
        eraTotal = (defaults.data(forKey: Keys.eraTotal)
            .flatMap { try? JSONDecoder().decode([String: Int].self, from: $0) }) ?? [:]
    }

    func accuracy(for era: Song.Era) -> Double? {
        let total = eraTotal[era.rawValue, default: 0]
        guard total > 0 else { return nil }
        return Double(eraCorrect[era.rawValue, default: 0]) / Double(total)
    }

    func recordRound(score: Int, correctCount: Int, streakPeak: Int, isDaily: Bool,
                     eraAnswers: [(era: Song.Era, isCorrect: Bool)]) {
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

        if streakPeak > longestStreak {
            longestStreak = streakPeak
            defaults.set(longestStreak, forKey: Keys.longestStreak)
        }

        totalSongsHeard += eraAnswers.count
        defaults.set(totalSongsHeard, forKey: Keys.totalSongsHeard)

        for answer in eraAnswers {
            let key = answer.era.rawValue
            eraCorrect[key, default: 0] += answer.isCorrect ? 1 : 0
            eraTotal[key, default: 0] += 1
        }
        saveEraAccuracy()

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
        // #region agent log
        let wasReset = lastPlayDate != today
        let logPayload_RD = "{\"sessionId\":\"037b96\",\"hypothesisId\":\"H_E\",\"location\":\"StatsStore.swift:resetDailyCountIfNeeded\",\"message\":\"resetDailyCountIfNeeded called\",\"data\":{\"today\":\"\(today)\",\"lastPlayDate\":\"\(lastPlayDate)\",\"roundsPlayedToday\":\(roundsPlayedToday),\"willReset\":\(wasReset)},\"timestamp\":\(Int(Date().timeIntervalSince1970 * 1000))}\n"
        if let d = logPayload_RD.data(using: .utf8) {
            let u = URL(fileURLWithPath: "/Users/yoavsborovsky/Documents/GitHub/fifa-songs-app/.cursor/debug-037b96.log")
            if FileManager.default.fileExists(atPath: u.path) { if let fh = try? FileHandle(forWritingTo: u) { fh.seekToEndOfFile(); fh.write(d); try? fh.close() } } else { try? d.write(to: u) }
        }
        // #endregion
        guard lastPlayDate != today else { return }
        roundsPlayedToday = 0
        defaults.set(0, forKey: Keys.roundsPlayedToday)
    }

    private func saveEraAccuracy() {
        if let data = try? JSONEncoder().encode(eraCorrect) {
            defaults.set(data, forKey: Keys.eraCorrect)
        }
        if let data = try? JSONEncoder().encode(eraTotal) {
            defaults.set(data, forKey: Keys.eraTotal)
        }
    }

    private static let isoDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter
    }()

    private func isConsecutiveDay(from previousISO: String, to currentISO: String) -> Bool {
        guard !previousISO.isEmpty else { return false }
        guard let prev = Self.isoDateFormatter.date(from: previousISO),
              let curr = Self.isoDateFormatter.date(from: currentISO) else { return false }
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day], from: prev, to: curr)
        return components.day == 1
    }
}
