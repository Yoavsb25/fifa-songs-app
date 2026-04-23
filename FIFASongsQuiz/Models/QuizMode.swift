import Foundation

enum QuizMode: Equatable, Identifiable {
    case random
    case daily(DailyChallenge)
    case decade(Song.Era)

    var id: String {
        switch self {
        case .random: return "random"
        case .daily(let c): return "daily-\(c.date)"
        case .decade(let era): return "decade-\(era.rawValue)"
        }
    }
}
