import Foundation

extension Int {
    /// Formats a FIFA game year as its short display label, e.g. 2007 → "07", 1998 → "98".
    var fifaYearLabel: String { String(format: "%02d", self % 100) }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        guard index >= 0, index < count else { return nil }
        return self[index]
    }
}

enum QuizTiming {
    static let answerRevealDelay: Duration = .milliseconds(400)
    static let resultShowDelay: Duration = .milliseconds(300)
    static let autoAdvanceDelay: Duration = .seconds(4)
}

enum ProductIDs {
    static let monthly = "com.pitchtunes.premium.monthly"
    static let yearly  = "com.pitchtunes.premium.yearly"
    static let all: Set<String> = [monthly, yearly]
}
