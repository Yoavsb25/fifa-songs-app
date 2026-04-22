import Foundation
import UIKit

@Observable @MainActor final class QuizViewModel {
    let sessionStore = SessionStore()
    private(set) var selectedYear: Int? = nil
    private(set) var isAnswerRevealed = false
    private(set) var showingResult = false
    private(set) var showingEndOfRound = false

    private var audioService: AudioService?
    private var revealTask: Task<Void, Never>?
    private var autoAdvanceTask: Task<Void, Never>?
    private var hasStarted = false

    func start(songs: [Song], audioService: AudioService) {
        guard !hasStarted else { return }
        hasStarted = true
        self.audioService = audioService
        let session = QuizEngine().generateSession(from: songs)
        sessionStore.reset()
        sessionStore.load(session)
        playCurrentSong()
    }

    func tapAnswer(_ year: Int) {
        guard selectedYear == nil, !sessionStore.isComplete else { return }
        selectedYear = year

        revealTask = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            isAnswerRevealed = true
            _ = sessionStore.submitAnswer(year)
            triggerHaptic(correct: year == sessionStore.answers.last?.question.correctYear)

            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            showingResult = true
            scheduleAutoAdvance()
        }
    }

    func skip() {
        cancelTimers()
        audioService?.stop()
        advanceToNext()
    }

    func advanceToNext() {
        cancelTimers()
        showingResult = false
        resetAnswerState()
        sessionStore.advance()

        if sessionStore.isComplete {
            showingEndOfRound = true
        } else {
            playCurrentSong()
        }
    }

    func restartSession(songs: [Song]) {
        guard let audio = audioService else { return }
        cancelTimers()
        hasStarted = false
        showingResult = false
        showingEndOfRound = false
        resetAnswerState()
        start(songs: songs, audioService: audio)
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
            try? await Task.sleep(for: .seconds(4))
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
