import Foundation

@Observable @MainActor final class HomeViewModel {
    var pendingMode: QuizMode? = nil
    var showComeBackAlert = false
    var showPaywallAlert = false

    func fetchDailyChallenge(service: any DailyChallengeServiceProtocol) {
        Task {
            await service.fetchTodayChallenge()
        }
    }

    func dailyChallengeTapped(service: any DailyChallengeServiceProtocol, statsStore: any StatsStoreProtocol) {
        guard case .available(let challenge) = service.state else { return }

        if statsStore.hasPlayedTodaysChallenge {
            showComeBackAlert = true
        } else {
            pendingMode = .daily(challenge)
        }
    }

    func randomTapped(
        songRepository: any SongRepositoryProtocol,
        entitlement: any EntitlementServiceProtocol,
        statsStore: any StatsStoreProtocol
    ) {
        guard entitlement.canStartRound(roundsPlayedToday: statsStore.roundsPlayedToday) else {
            showPaywallAlert = true
            return
        }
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
