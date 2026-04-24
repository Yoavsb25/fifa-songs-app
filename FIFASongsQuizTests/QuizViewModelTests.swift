import XCTest
import StoreKit
@testable import FIFASongsQuiz

// MARK: - Test Doubles

private final class MockEntitlementService: EntitlementServiceProtocol {
    var state: EntitlementState = .free
    private(set) var grantDailyPerfectCallCount = 0

    func canStartRound(roundsPlayedToday: Int) -> Bool {
        if state == .premium { return true }
        return roundsPlayedToday < 3
    }

    func loadProducts() async throws -> [Product] { [] }

    func purchase(_ product: Product) async throws -> Bool { false }

    func restorePurchases() async {}

    func refreshEntitlement() async {}

    func grantDailyChallengePerfectReward() async -> Bool {
        grantDailyPerfectCallCount += 1
        return true
    }
}

private final class MockAudioService: AudioServiceProtocol {
    var playbackState: AudioPlaybackState = .idle
    var currentTime: Double = 0
    private(set) var playCallCount = 0
    private(set) var stopCallCount = 0
    private(set) var pauseCallCount = 0
    private(set) var lastPlayedURL: URL?

    func play(url: URL) async {
        playCallCount += 1
        lastPlayedURL = url
        playbackState = .playing
    }

    func pause() {
        pauseCallCount += 1
        playbackState = .paused
    }

    func stop() {
        stopCallCount += 1
        playbackState = .idle
    }
}

private final class MockSongRepository: SongRepositoryProtocol {
    var allSongs: [Song] = MockSongRepository.defaultSongs()

    func availableSongs(for entitlement: EntitlementState) -> [Song] {
        allSongs.filter { $0.previewURL != nil }
    }

    func randomSong() -> Song? { allSongs.first }
    func allPlayableSongs() -> [Song] { allSongs.filter { $0.previewURL != nil } }
    func songs(withIDs ids: [String]) -> [Song] {
        let lookup = Dictionary(uniqueKeysWithValues: allSongs.map { ($0.id, $0) })
        return ids.compactMap { lookup[$0] }
    }

    func songs(for era: Song.Era) -> [Song] {
        allSongs.filter { $0.era == era }
    }

    static func defaultSongs() -> [Song] {
        (2000...2020).map { year in
            Song(
                id: "song-\(year)", title: "Song \(year)", artist: "Artist \(year)",
                fifaYears: [year], previewURL: "https://example.com/\(year).m4a",
                appleMusicID: nil, spotifyID: nil, era: .golden
            )
        }
    }
}

private final class MockStatsStore: StatsStoreProtocol {
    var roundsPlayedToday: Int = 0
    var lastPlayDate: String = ""
    var lastDailyResult: DailyResult?
    var hasPlayedTodaysChallenge: Bool = false
    var totalScore: Int = 0
    var totalRoundsEver: Int = 0
    var currentDayStreak: Int = 0
    var longestStreak: Int = 0
    var totalSongsHeard: Int = 0
    var eraCorrect: [String: Int] = [:]
    var eraTotal: [String: Int] = [:]
    var roundHistory: [RoundSummary] = []

    private(set) var recordRoundCalls: [(score: Int, correctCount: Int, streakPeak: Int, isDaily: Bool)] = []

    func accuracy(for era: Song.Era) -> Double? { nil }

    func recordRound(score: Int, correctCount: Int, streakPeak: Int, isDaily: Bool,
                     eraAnswers: [(era: Song.Era, isCorrect: Bool)]) {
        recordRoundCalls.append((score, correctCount, streakPeak, isDaily))
    }

    func resetDailyCountIfNeeded() {}
}

// MARK: - SongRepository Tests (preserved from original)

@MainActor
final class QuizViewModelTests: XCTestCase {

    func testFreeUserGetsGoldenEraSongsOnly() {
        let repository = SongRepository()
        let goldenSongs = repository.availableSongs(for: .free)
        let allSongs = repository.allPlayableSongs()

        XCTAssertLessThan(goldenSongs.count, allSongs.count,
            "Free tier should have fewer songs than full catalogue")
        XCTAssertTrue(goldenSongs.allSatisfy { $0.era == .golden },
            "Free tier should only contain golden era songs (FIFA 06-16)")
    }

    func testPremiumUserGetsAllSongs() {
        let repository = SongRepository()
        let premiumSongs = repository.availableSongs(for: .premium)
        let allSongs = repository.allPlayableSongs()
        XCTAssertEqual(premiumSongs.count, allSongs.count)
    }

    // MARK: - ViewModel State Machine

    /// `playCurrentSong()` schedules `audio.play` on a `Task`; yield so async work runs before assertions.
    private func drainMainActorForPlay() {
        let exp = expectation(description: "play task")
        DispatchQueue.main.async { exp.fulfill() }
        wait(for: [exp], timeout: 1.0)
    }

    private func makeSUT(mode: QuizMode = .random) -> (QuizViewModel, MockAudioService, MockSongRepository, MockStatsStore) {
        let vm = QuizViewModel(mode: mode)
        let audio = MockAudioService()
        let repo = MockSongRepository()
        let stats = MockStatsStore()
        let ent = MockEntitlementService()
        ent.state = .premium
        vm.start(
            songRepository: repo, audioService: audio, statsStore: stats,
            entitlementService: ent, entitlementState: .premium
        )
        drainMainActorForPlay()
        return (vm, audio, repo, stats)
    }

    func testStartLoadsQuestionsAndPlaysFirstSong() {
        let (vm, audio, _, _) = makeSUT()
        XCTAssertNotNil(vm.currentQuestion)
        XCTAssertEqual(vm.currentIndex, 0)
        XCTAssertEqual(vm.score, 0)
        XCTAssertEqual(audio.playCallCount, 1)
    }

    func testFreeUserAtRoundLimitCannotStart() {
        let vm = QuizViewModel()
        let audio = MockAudioService()
        let repo = MockSongRepository()
        let stats = MockStatsStore()
        let ent = MockEntitlementService()
        ent.state = .free
        stats.roundsPlayedToday = 3

        vm.start(
            songRepository: repo, audioService: audio, statsStore: stats,
            entitlementService: ent, entitlementState: .free
        )

        XCTAssertNil(vm.currentQuestion, "start() must be a no-op when free user has hit the round limit")
        XCTAssertEqual(audio.playCallCount, 0)
    }

    func testPremiumUserAboveRoundLimitCanStart() {
        let vm = QuizViewModel()
        let audio = MockAudioService()
        let repo = MockSongRepository()
        let stats = MockStatsStore()
        let ent = MockEntitlementService()
        ent.state = .premium
        stats.roundsPlayedToday = 100

        vm.start(
            songRepository: repo, audioService: audio, statsStore: stats,
            entitlementService: ent, entitlementState: .premium
        )
        drainMainActorForPlay()

        XCTAssertNotNil(vm.currentQuestion)
        XCTAssertEqual(audio.playCallCount, 1)
    }

    func testStartIsIdempotent() {
        let vm = QuizViewModel()
        let audio = MockAudioService()
        let repo = MockSongRepository()
        let stats = MockStatsStore()
        let ent = MockEntitlementService()

        vm.start(
            songRepository: repo, audioService: audio, statsStore: stats,
            entitlementService: ent, entitlementState: .free
        )
        drainMainActorForPlay()
        vm.start(
            songRepository: repo, audioService: audio, statsStore: stats,
            entitlementService: ent, entitlementState: .free
        )
        drainMainActorForPlay()

        XCTAssertEqual(audio.playCallCount, 1, "Second start() should be ignored")
    }

    func testTapAnswerSetsSelectedYear() {
        let (vm, _, _, _) = makeSUT()
        guard let question = vm.currentQuestion else {
            return XCTFail("No current question after start")
        }
        let year = question.yearOptions[0]
        vm.tapAnswer(year)
        XCTAssertEqual(vm.selectedYear, year)
    }

    func testTapAnswerIgnoredWhenAlreadySelected() {
        let (vm, _, _, _) = makeSUT()
        guard let question = vm.currentQuestion else {
            return XCTFail("No current question after start")
        }
        vm.tapAnswer(question.yearOptions[0])
        vm.tapAnswer(question.yearOptions[1])
        XCTAssertEqual(vm.selectedYear, question.yearOptions[0],
            "Second tap should be ignored while first answer is being revealed")
    }

    func testSkipAdvancesToNextQuestion() {
        let (vm, audio, _, _) = makeSUT()
        let firstQuestion = vm.currentQuestion
        vm.skip()
        XCTAssertNotEqual(vm.currentQuestion?.song.id, firstQuestion?.song.id)
        XCTAssertEqual(vm.currentIndex, 1)
        XCTAssertGreaterThanOrEqual(audio.stopCallCount, 1)
    }

    func testSkipDoesNotAffectScore() {
        let (vm, _, _, _) = makeSUT()
        vm.skip()
        XCTAssertEqual(vm.score, 0)
    }

    func testAdvanceToNextResetsAnswerState() {
        let (vm, _, _, _) = makeSUT()
        guard let question = vm.currentQuestion else {
            return XCTFail("No current question after start")
        }
        vm.tapAnswer(question.correctYear)
        vm.advanceToNext()
        XCTAssertNil(vm.selectedYear)
        XCTAssertFalse(vm.isAnswerRevealed)
        XCTAssertFalse(vm.showingResult)
    }

    func testSessionCompletionShowsEndOfRound() {
        let (vm, _, _, _) = makeSUT()
        for _ in 0..<10 {
            vm.skip()
        }
        XCTAssertTrue(vm.showingEndOfRound)
    }

    func testSessionCompletionRecordsRound() {
        let (vm, _, _, stats) = makeSUT()
        for _ in 0..<10 {
            vm.skip()
        }
        XCTAssertEqual(stats.recordRoundCalls.count, 1)
        XCTAssertFalse(stats.recordRoundCalls[0].isDaily)
    }

    func testDailyModeRecordedAsDaily() {
        let songs = Array(MockSongRepository.defaultSongs().prefix(10))
        let challenge = DailyChallenge(
            date: "2026-04-23",
            songIDs: songs.map(\.id),
            version: 1
        )
        let vm = QuizViewModel(mode: .daily(challenge))
        let audio = MockAudioService()
        let repo = MockSongRepository()
        let stats = MockStatsStore()
        let ent = MockEntitlementService()
        ent.state = .premium
        repo.allSongs = songs

        vm.start(
            songRepository: repo, audioService: audio, statsStore: stats,
            entitlementService: ent, entitlementState: .premium
        )
        drainMainActorForPlay()
        for _ in 0..<10 {
            vm.skip()
        }
        XCTAssertEqual(stats.recordRoundCalls.count, 1)
        XCTAssertTrue(stats.recordRoundCalls[0].isDaily)
    }

    func testDailyWithSkipsDoesNotRequestPromoGrant() async throws {
        let songs = Array(MockSongRepository.defaultSongs().prefix(10))
        let challenge = DailyChallenge(
            date: "2026-04-23",
            songIDs: songs.map(\.id),
            version: 1
        )
        let vm = QuizViewModel(mode: .daily(challenge))
        let audio = MockAudioService()
        let repo = MockSongRepository()
        let stats = MockStatsStore()
        let ent = MockEntitlementService()
        ent.state = .premium
        repo.allSongs = songs
        vm.start(
            songRepository: repo, audioService: audio, statsStore: stats,
            entitlementService: ent, entitlementState: .premium
        )
        try await Task.sleep(for: .milliseconds(50))
        for _ in 0..<10 {
            vm.skip()
        }
        try await Task.sleep(for: .milliseconds(300))
        XCTAssertEqual(ent.grantDailyPerfectCallCount, 0)
    }

    func testTogglePlayPausePausesWhenPlaying() {
        let (vm, audio, _, _) = makeSUT()
        audio.playbackState = .playing
        vm.togglePlayPause()
        XCTAssertEqual(audio.pauseCallCount, 1)
    }

    func testTogglePlayPauseResumesWhenPaused() {
        let (vm, audio, _, _) = makeSUT()
        // makeSUT calls start() → playCurrentSong() → playCallCount = 1
        audio.playbackState = .paused
        vm.togglePlayPause()
        drainMainActorForPlay()
        XCTAssertEqual(audio.playCallCount, 2,
            "togglePlayPause must call play() to resume when audio is paused")
    }
}
