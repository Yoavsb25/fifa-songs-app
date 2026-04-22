import XCTest
@testable import FIFASongsQuiz

final class SessionStoreTests: XCTestCase {

    var store: SessionStore!
    var session: QuizSession!

    override func setUp() {
        super.setUp()
        store = SessionStore()
        let questions: [QuizQuestion] = (0..<10).map { i in
            let song = Song(
                id: "song-\(i)", title: "Song \(i)", artist: "Artist \(i)",
                fifaYears: [2000 + i], previewURL: "https://example.com/\(i).m4a",
                appleMusicID: nil, spotifyID: nil, era: .golden
            )
            return QuizQuestion(
                song: song,
                yearOptions: [2000 + i, 2001 + i, 2003 + i, 2005 + i],
                correctYear: 2000 + i
            )
        }
        session = QuizSession(questions: questions, startedAt: Date())
    }

    func testInitialState() {
        XCTAssertEqual(store.score, 0)
        XCTAssertEqual(store.streak, 0)
        XCTAssertEqual(store.currentIndex, 0)
        XCTAssertTrue(store.answers.isEmpty)
        XCTAssertFalse(store.isComplete)
        XCTAssertNil(store.currentQuestion)
    }

    func testLoadSetsQuestions() {
        store.load(session)
        XCTAssertEqual(store.questions.count, 10)
        XCTAssertNotNil(store.currentQuestion)
        XCTAssertEqual(store.currentQuestion?.correctYear, 2000)
    }

    func testCorrectAnswerIncreasesScoreAndStreak() {
        store.load(session)
        let isCorrect = store.submitAnswer(2000)  // question 0 correct year
        XCTAssertTrue(isCorrect)
        XCTAssertEqual(store.streak, 1)
        XCTAssertEqual(store.score, 100)  // 100 * min(1, 5) = 100
    }

    func testWrongAnswerResetsStreakAndDoesNotChangeScore() {
        store.load(session)
        _ = store.submitAnswer(2000)  // correct: streak=1, score=100
        store.advance()
        _ = store.submitAnswer(9999)  // wrong for Q2
        XCTAssertEqual(store.streak, 0)
        XCTAssertEqual(store.score, 100)  // unchanged
    }

    func testStreakBonusCapsAtFive() {
        store.load(session)
        var expectedScore = 0
        for i in 0..<6 {
            _ = store.submitAnswer(2000 + i)
            expectedScore += 100 * min(i + 1, 5)
            if i < 5 { store.advance() }
        }
        // Q1: +100, Q2: +200, Q3: +300, Q4: +400, Q5: +500, Q6: +500 (capped)
        XCTAssertEqual(store.score, expectedScore)  // 2000
        XCTAssertEqual(store.streak, 6)
    }

    func testAdvanceIncrementsIndex() {
        store.load(session)
        _ = store.submitAnswer(2000)
        XCTAssertEqual(store.currentIndex, 0)
        store.advance()
        XCTAssertEqual(store.currentIndex, 1)
        XCTAssertEqual(store.currentQuestion?.correctYear, 2001)
    }

    func testIsCompleteAfterAllAdvances() {
        store.load(session)
        XCTAssertFalse(store.isComplete)
        for i in 0..<10 {
            _ = store.submitAnswer(2000 + i)
            store.advance()
        }
        XCTAssertTrue(store.isComplete)
        XCTAssertNil(store.currentQuestion)
    }

    func testResetClearsAllState() {
        store.load(session)
        _ = store.submitAnswer(2000)
        store.advance()
        store.reset()
        XCTAssertEqual(store.score, 0)
        XCTAssertEqual(store.streak, 0)
        XCTAssertEqual(store.currentIndex, 0)
        XCTAssertTrue(store.answers.isEmpty)
        XCTAssertTrue(store.questions.isEmpty)
    }

    func testAnswersRecorded() {
        store.load(session)
        _ = store.submitAnswer(2000)  // correct
        XCTAssertEqual(store.answers.count, 1)
        XCTAssertTrue(store.answers[0].isCorrect)
        store.advance()
        _ = store.submitAnswer(9999)  // wrong
        XCTAssertEqual(store.answers.count, 2)
        XCTAssertFalse(store.answers[1].isCorrect)
    }
}
