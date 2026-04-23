import Foundation

@Observable @MainActor final class HomeViewModel {
    var pendingMode: QuizMode? = nil
    var showComeBackAlert = false

    func fetchDailyChallenge(service: DailyChallengeService) {
        Task {
            await service.fetchTodayChallenge()
        }
    }

    func dailyChallengeTapped(service: DailyChallengeService, statsStore: StatsStore) {
        guard case .available(let challenge) = service.state else { return }

        if statsStore.hasPlayedTodaysChallenge {
            showComeBackAlert = true
        } else {
            pendingMode = .daily(challenge)
        }
    }

    func randomTapped(songRepository: SongRepository) {
        if songRepository.allPlayableSongs().isEmpty { return }
        pendingMode = .random
    }

    func formattedToday() -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        formatter.timeStyle = .none
        return formatter.string(from: Date())
    }
}
