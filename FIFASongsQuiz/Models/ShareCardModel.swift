import Foundation

struct ShareCardModel {
    let score: Int
    let correctCount: Int
    let wrongCount: Int
    let streakPeak: Int
    let isDaily: Bool
    let date: String? // ISO date; non-nil only for daily
}
