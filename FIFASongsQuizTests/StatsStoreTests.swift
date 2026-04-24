import XCTest
@testable import FIFASongsQuiz

final class StatsStoreTests: XCTestCase {

    var defaults: UserDefaults!
    var store: StatsStore!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: "StatsStoreTests-\(UUID().uuidString)")!
        store = StatsStore(defaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: defaults.description)
        super.tearDown()
    }

    func testRecordRandomRoundIncrementsRoundsPlayedToday() {
        store.recordRound(score: 500, correctCount: 10, streakPeak: 5, isDaily: false, eraAnswers: [])
        XCTAssertEqual(store.roundsPlayedToday, 1)
    }

    func testRecordRandomRoundDoesNotSetLastDailyResult() {
        store.recordRound(score: 500, correctCount: 10, streakPeak: 5, isDaily: false, eraAnswers: [])
        XCTAssertNil(store.lastDailyResult)
    }

    func testRecordDailyRoundSetsLastDailyResult() {
        store.recordRound(score: 400, correctCount: 8, streakPeak: 4, isDaily: true, eraAnswers: [])
        XCTAssertNotNil(store.lastDailyResult)
        XCTAssertEqual(store.lastDailyResult?.score, 400)
        XCTAssertEqual(store.lastDailyResult?.correctCount, 8)
        XCTAssertEqual(store.lastDailyResult?.streakPeak, 4)
    }

    func testRecordDailyRoundDoesNotIncrementRoundsPlayedToday() {
        store.recordRound(score: 400, correctCount: 8, streakPeak: 4, isDaily: true, eraAnswers: [])
        XCTAssertEqual(store.roundsPlayedToday, 0)
    }

    func testHasPlayedTodaysChallengeIsFalseWhenNoResult() {
        XCTAssertFalse(store.hasPlayedTodaysChallenge)
    }

    func testHasPlayedTodaysChallengeIsTrueAfterDailyRecord() {
        store.recordRound(score: 300, correctCount: 6, streakPeak: 3, isDaily: true, eraAnswers: [])
        XCTAssertTrue(store.hasPlayedTodaysChallenge)
    }

    func testHasPlayedTodaysChallengeIsFalseWhenResultIsFromPreviousDay() {
        // Directly inject a yesterday result via a fresh store with prefilled defaults
        let yesterday = "2000-01-01"
        let result = DailyResult(date: yesterday, score: 100, correctCount: 5, streakPeak: 2)
        let data = try! JSONEncoder().encode(result)
        defaults.set(data, forKey: "statsLastDailyResult")
        let freshStore = StatsStore(defaults: defaults)
        XCTAssertFalse(freshStore.hasPlayedTodaysChallenge)
    }

    func testResetDailyCountIfNeededResetsWhenDateChanges() {
        // Simulate previous play date
        defaults.set("2000-01-01", forKey: "statsLastPlayDate")
        defaults.set(3, forKey: "statsRoundsPlayedToday")
        let freshStore = StatsStore(defaults: defaults)
        freshStore.resetDailyCountIfNeeded()
        XCTAssertEqual(freshStore.roundsPlayedToday, 0)
    }

    func testResetDailyCountIfNeededNoOpsWhenDateIsToday() {
        let today = DateUtils.todayISO()
        defaults.set(today, forKey: "statsLastPlayDate")
        defaults.set(2, forKey: "statsRoundsPlayedToday")
        let freshStore = StatsStore(defaults: defaults)
        freshStore.resetDailyCountIfNeeded()
        XCTAssertEqual(freshStore.roundsPlayedToday, 2)
    }

    func testTotalScoreAccumulates() {
        store.recordRound(score: 200, correctCount: 4, streakPeak: 2, isDaily: false, eraAnswers: [])
        store.recordRound(score: 300, correctCount: 6, streakPeak: 3, isDaily: false, eraAnswers: [])
        XCTAssertEqual(store.totalScore, 500)
    }

    func testTotalRoundsEverIncrements() {
        store.recordRound(score: 100, correctCount: 2, streakPeak: 1, isDaily: false, eraAnswers: [])
        store.recordRound(score: 100, correctCount: 2, streakPeak: 1, isDaily: true, eraAnswers: [])
        XCTAssertEqual(store.totalRoundsEver, 2)
    }

    func testDayStreakStartsAtOneForFirstPlay() {
        store.recordRound(score: 100, correctCount: 2, streakPeak: 1, isDaily: false, eraAnswers: [])
        XCTAssertEqual(store.currentDayStreak, 1)
    }

    func testPersistedStateReloadsCorrectly() {
        store.recordRound(score: 500, correctCount: 10, streakPeak: 5, isDaily: false, eraAnswers: [])
        let reloaded = StatsStore(defaults: defaults)
        XCTAssertEqual(reloaded.totalScore, 500)
        XCTAssertEqual(reloaded.totalRoundsEver, 1)
        XCTAssertEqual(reloaded.roundsPlayedToday, 1)
    }
}
