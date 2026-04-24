import XCTest
import SwiftData
@testable import FIFASongsQuiz

@MainActor
final class StatsStoreEraTests: XCTestCase {

    var defaults: UserDefaults!
    var store: StatsStore!
    var modelContainer: ModelContainer!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: "StatsStoreEraTests-\(UUID().uuidString)")!
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        modelContainer = try! ModelContainer(for: RoundRecord.self, configurations: config)
        store = StatsStore(modelContext: modelContainer.mainContext, defaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: defaults.description)
        super.tearDown()
    }

    func testLongestStreakStartsAtZero() {
        XCTAssertEqual(store.longestStreak, 0)
    }

    func testLongestStreakUpdatesWhenPeakExceedsPrevious() {
        store.recordRound(score: 500, correctCount: 10, streakPeak: 7, isDaily: false, eraAnswers: [])
        XCTAssertEqual(store.longestStreak, 7)
        store.recordRound(score: 500, correctCount: 10, streakPeak: 3, isDaily: false, eraAnswers: [])
        XCTAssertEqual(store.longestStreak, 7)
    }

    func testLongestStreakUpdatesWhenNewPeakIsHigher() {
        store.recordRound(score: 500, correctCount: 10, streakPeak: 5, isDaily: false, eraAnswers: [])
        store.recordRound(score: 500, correctCount: 10, streakPeak: 10, isDaily: false, eraAnswers: [])
        XCTAssertEqual(store.longestStreak, 10)
    }

    func testTotalSongsHeardStartsAtZero() {
        XCTAssertEqual(store.totalSongsHeard, 0)
    }

    func testTotalSongsHeardIncrementsPerAnswer() {
        let answers: [(era: Song.Era, isCorrect: Bool)] = [
            (.golden, true), (.golden, false), (.early, true)
        ]
        store.recordRound(score: 200, correctCount: 2, streakPeak: 2, isDaily: false, eraAnswers: answers)
        XCTAssertEqual(store.totalSongsHeard, 3)
    }

    func testTotalSongsHeardAccumulatesAcrossRounds() {
        store.recordRound(score: 100, correctCount: 5, streakPeak: 2, isDaily: false,
                          eraAnswers: Array(repeating: (.golden, true), count: 5))
        store.recordRound(score: 200, correctCount: 5, streakPeak: 3, isDaily: false,
                          eraAnswers: Array(repeating: (.modern, true), count: 5))
        XCTAssertEqual(store.totalSongsHeard, 10)
    }

    func testEraAccuracyTracksCorrectAnswers() {
        let answers: [(era: Song.Era, isCorrect: Bool)] = [
            (.golden, true), (.golden, false), (.golden, true), (.early, true)
        ]
        store.recordRound(score: 300, correctCount: 3, streakPeak: 2, isDaily: false, eraAnswers: answers)

        XCTAssertEqual(store.eraTotal[Song.Era.golden.rawValue], 3)
        XCTAssertEqual(store.eraCorrect[Song.Era.golden.rawValue], 2)
        XCTAssertEqual(store.eraTotal[Song.Era.early.rawValue], 1)
        XCTAssertEqual(store.eraCorrect[Song.Era.early.rawValue], 1)
        XCTAssertNil(store.eraTotal[Song.Era.modern.rawValue])
    }

    func testAccuracyForEraReturnsNilWhenNoQuestionsAnswered() {
        XCTAssertNil(store.accuracy(for: .modern))
    }

    func testAccuracyForEraReturnsCorrectPercentage() {
        let answers: [(era: Song.Era, isCorrect: Bool)] = [
            (.modern, true), (.modern, false)
        ]
        store.recordRound(score: 100, correctCount: 1, streakPeak: 1, isDaily: false, eraAnswers: answers)
        XCTAssertEqual(store.accuracy(for: .modern)!, 0.5, accuracy: 0.001)
    }

    func testLongestStreakPersistsAcrossReinit() {
        store.recordRound(score: 500, correctCount: 10, streakPeak: 8, isDaily: false, eraAnswers: [])
        let freshStore = StatsStore(modelContext: modelContainer.mainContext, defaults: defaults)
        XCTAssertEqual(freshStore.longestStreak, 8)
    }

    func testEraAccuracyPersistsAcrossReinit() {
        let answers: [(era: Song.Era, isCorrect: Bool)] = [(.golden, true), (.golden, false)]
        store.recordRound(score: 100, correctCount: 1, streakPeak: 1, isDaily: false, eraAnswers: answers)
        let freshStore = StatsStore(modelContext: modelContainer.mainContext, defaults: defaults)
        XCTAssertEqual(freshStore.eraTotal[Song.Era.golden.rawValue], 2)
        XCTAssertEqual(freshStore.eraCorrect[Song.Era.golden.rawValue], 1)
    }
}
