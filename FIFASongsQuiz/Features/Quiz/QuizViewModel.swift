import Foundation
import SwiftUI

@Observable @MainActor final class QuizViewModel {
    private let sessionStore = SessionStore()
    var score: Int { sessionStore.score }
    var currentIndex: Int { sessionStore.currentIndex }
    var streak: Int { sessionStore.streak }
    var currentQuestion: QuizQuestion? { sessionStore.currentQuestion }
    var lastAnswer: AnswerResult? { sessionStore.answers.last }
    var roundAnswers: [AnswerResult] { sessionStore.answers }
    var roundPeakStreak: Int { sessionStore.peakStreak }
    private(set) var selectedYear: Int? = nil
    private(set) var isAnswerRevealed = false
    private(set) var showingResult = false
    private(set) var showingEndOfRound = false
    /// `true` after async grant when 10/10 daily earned promotional premium (not for subscribers who were skipped).
    private(set) var didGrantDailyPromoReward = false

    let mode: QuizMode

    private var audioService: (any AudioServiceProtocol)?
    private var statsStore: (any StatsStoreProtocol)?
    private var entitlementService: (any EntitlementServiceProtocol)?
    private var revealTask: Task<Void, Never>?
    private var autoAdvanceTask: Task<Void, Never>?
    private var hasStarted = false

    init(mode: QuizMode = .random) {
        self.mode = mode
    }

    func start(
        songRepository: any SongRepositoryProtocol,
        audioService: any AudioServiceProtocol,
        statsStore: any StatsStoreProtocol,
        entitlementService: any EntitlementServiceProtocol,
        entitlementState: EntitlementState
    ) {
        guard !hasStarted else { return }
        if entitlementState == .free && statsStore.roundsPlayedToday >= 3 { return }
        hasStarted = true
        self.audioService = audioService
        self.statsStore = statsStore
        self.entitlementService = entitlementService

        let session: QuizSession
        let engine = QuizEngine()
        let allSongs = songRepository.availableSongs(for: entitlementState)

        switch mode {
        case .random:
            session = engine.generateSession(from: allSongs)
        case .daily(let challenge):
            let dailySongs = songRepository.songs(withIDs: challenge.songIDs)
                .filter { $0.previewURL != nil }
            session = engine.generateSession(for: dailySongs, from: allSongs)
        case .decade(let era):
            let eraSongs = songRepository.songs(for: era)
            session = engine.generateSession(from: eraSongs)
        }

        sessionStore.reset()
        sessionStore.load(session)
        playCurrentSong()
        AnalyticsService.logQuizStarted(mode: mode, isPremium: entitlementState == .premium)
    }

    func tapAnswer(_ year: Int) {
        guard selectedYear == nil, !sessionStore.isComplete else { return }
        selectedYear = year

        revealTask = Task {
            try? await Task.sleep(for: QuizTiming.answerRevealDelay)
            guard !Task.isCancelled else { return }
            isAnswerRevealed = true
            _ = sessionStore.submitAnswer(year)
            triggerHaptic(correct: year == sessionStore.answers.last?.question.correctYear)

            try? await Task.sleep(for: QuizTiming.resultShowDelay)
            guard !Task.isCancelled else { return }
            showingResult = true
            scheduleAutoAdvance()
        }
    }

    func skip() {
        cancelTimers()
        audioService?.stop()
        if let q = sessionStore.currentQuestion,
           let wrongYear = q.yearOptions.first(where: { $0 != q.correctYear }) {
            _ = sessionStore.submitAnswer(wrongYear)
        }
        advanceToNext()
    }

    func advanceToNext() {
        cancelTimers()
        showingResult = false
        resetAnswerState()
        sessionStore.advance()

        if sessionStore.isComplete {
            audioService?.stop()
            recordRound()
            showingEndOfRound = true
        } else {
            playCurrentSong()
        }
    }

    func restartSession(
        songRepository: any SongRepositoryProtocol,
        entitlementService: any EntitlementServiceProtocol,
        entitlementState: EntitlementState
    ) {
        guard let audio = audioService, let stats = statsStore else { return }
        cancelTimers()
        hasStarted = false
        showingResult = false
        showingEndOfRound = false
        didGrantDailyPromoReward = false
        resetAnswerState()
        start(
            songRepository: songRepository,
            audioService: audio,
            statsStore: stats,
            entitlementService: entitlementService,
            entitlementState: entitlementState
        )
    }

    func togglePlayPause() {
        guard let audio = audioService else { return }
        if case .playing = audio.playbackState {
            audio.pause()
        } else if case .paused = audio.playbackState {
            guard let url = currentURL() else { return }
            Task { await audio.play(url: url) }
        }
    }

    // MARK: - Private

    private func recordRound() {
        let isDaily: Bool
        if case .daily = mode { isDaily = true } else { isDaily = false }
        let correctCount = sessionStore.answers.filter(\.isCorrect).count
        let eraAnswers = sessionStore.answers.map { answer in
            (era: answer.question.song.era, isCorrect: answer.isCorrect)
        }
        statsStore?.recordRound(
            score: sessionStore.score,
            correctCount: correctCount,
            streakPeak: sessionStore.peakStreak,
            isDaily: isDaily,
            eraAnswers: eraAnswers
        )
        AnalyticsService.logRoundCompleted(score: sessionStore.score, correctCount: correctCount, mode: mode)
        if let rounds = statsStore?.totalRoundsEver {
            AppReviewService.requestIfEligible(totalRoundsEver: rounds)
        }
        if isDaily, correctCount == 10, let ent = entitlementService {
            Task { @MainActor in
                let granted = await ent.grantDailyChallengePerfectReward()
                didGrantDailyPromoReward = granted
            }
        }
    }

    private func playCurrentSong() {
        guard let song = sessionStore.currentQuestion?.song,
              let urlString = song.previewURL,
              let url = URL(string: urlString),
              let audio = audioService else { return }
        Task { await audio.play(url: url) }
    }

    private func currentURL() -> URL? {
        guard let urlString = sessionStore.currentQuestion?.song.previewURL else { return nil }
        return URL(string: urlString)
    }

    private func resetAnswerState() {
        selectedYear = nil
        isAnswerRevealed = false
    }

    private func scheduleAutoAdvance() {
        autoAdvanceTask = Task {
            try? await Task.sleep(for: QuizTiming.autoAdvanceDelay)
            guard !Task.isCancelled else { return }
            advanceToNext()
        }
    }

    private func cancelTimers() {
        revealTask?.cancel()
        revealTask = nil
        autoAdvanceTask?.cancel()
        autoAdvanceTask = nil
    }

    private func triggerHaptic(correct: Bool) {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(correct ? .success : .error)
    }
}
