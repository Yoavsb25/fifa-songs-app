import Foundation

enum QuizMode: Equatable, Identifiable {
    case random
    case daily(DailyChallenge)

    var id: String {
        switch self {
        case .random: return "random"
        case .daily(let c): return "daily-\(c.date)"
        }
    }
}
