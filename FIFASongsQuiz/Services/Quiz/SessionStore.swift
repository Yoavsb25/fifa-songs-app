import Foundation

@Observable final class SessionStore {
    private(set) var questions: [QuizQuestion] = []
    private(set) var currentIndex: Int = 0
    private(set) var answers: [AnswerResult] = []
    private(set) var score: Int = 0
    private(set) var streak: Int = 0
    private(set) var peakStreak: Int = 0

    var currentQuestion: QuizQuestion? { questions[safe: currentIndex] }
    var isComplete: Bool { currentIndex >= questions.count && !questions.isEmpty }

    func load(_ session: QuizSession) {
        questions = session.questions
    }

    @discardableResult
    func submitAnswer(_ year: Int) -> Bool {
        guard let question = currentQuestion else { return false }
        let isCorrect = year == question.correctYear
        let points: Int
        if isCorrect {
            streak += 1
            peakStreak = max(peakStreak, streak)
            points = 100 * min(streak, 5)
            score += points
        } else {
            streak = 0
            points = 0
        }
        answers.append(AnswerResult(question: question, selectedYear: year, pointsEarned: points))
        return isCorrect
    }

    func advance() {
        currentIndex += 1
    }

    func reset() {
        questions = []
        currentIndex = 0
        answers = []
        score = 0
        streak = 0
        peakStreak = 0
    }
}
