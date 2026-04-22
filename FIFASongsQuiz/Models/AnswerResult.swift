import Foundation

struct AnswerResult {
    let question: QuizQuestion
    let selectedYear: Int
    var isCorrect: Bool { selectedYear == question.correctYear }
}
