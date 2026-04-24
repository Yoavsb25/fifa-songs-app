import Foundation
import SwiftData

@Model
final class RoundRecord {
    var id: UUID
    var date: String
    var score: Int
    var correctCount: Int
    var streakPeak: Int
    var isDaily: Bool

    init(
        id: UUID = UUID(),
        date: String,
        score: Int,
        correctCount: Int,
        streakPeak: Int,
        isDaily: Bool
    ) {
        self.id = id
        self.date = date
        self.score = score
        self.correctCount = correctCount
        self.streakPeak = streakPeak
        self.isDaily = isDaily
    }

    var summary: RoundSummary {
        RoundSummary(id: id, date: date, score: score,
                     correctCount: correctCount, streakPeak: streakPeak, isDaily: isDaily)
    }
}
