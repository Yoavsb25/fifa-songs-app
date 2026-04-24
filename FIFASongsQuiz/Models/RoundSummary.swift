import Foundation

struct RoundSummary: Equatable, Sendable {
    let id: UUID
    let date: String
    let score: Int
    let correctCount: Int
    let streakPeak: Int
    let isDaily: Bool
}
