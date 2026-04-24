import Foundation

struct AnswerResult {
    let question: QuizQuestion
    let selectedYear: Int
    let pointsEarned: Int
    var isCorrect: Bool { selectedYear == question.correctYear }
}
