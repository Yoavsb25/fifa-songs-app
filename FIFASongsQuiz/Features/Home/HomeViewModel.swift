import Foundation

enum HomeAction {
    case startQuiz(QuizMode)
    case showComeBackAlert
    case showPaywall
}

@Observable @MainActor final class HomeViewModel {

    func fetchDailyChallenge(service: any DailyChallengeServiceProtocol) {
        Task {
            await service.fetchTodayChallenge()
        }
    }

    func dailyChallengeTapped(
        service: any DailyChallengeServiceProtocol,
        statsStore: any StatsStoreProtocol
    ) -> HomeAction? {
        guard case .available(let challenge) = service.state else { return nil }

        if statsStore.hasPlayedTodaysChallenge {
            return .showComeBackAlert
        } else {
            return .startQuiz(.daily(challenge))
        }
    }

    func randomTapped(
        songRepository: any SongRepositoryProtocol,
        entitlementService: any EntitlementServiceProtocol,
        statsStore: any StatsStoreProtocol
    ) -> HomeAction? {
        guard !songRepository.allPlayableSongs().isEmpty else { return nil }
        guard entitlementService.canStartRound(roundsPlayedToday: statsStore.roundsPlayedToday) else {
            return .showPaywall
        }
        return .startQuiz(.random)
    }

    func decadeTapped(
        era: Song.Era,
        entitlement: any EntitlementServiceProtocol,
        songRepository: any SongRepositoryProtocol
    ) -> HomeAction? {
        guard entitlement.state == .premium else {
            return .showPaywall
        }
        guard !songRepository.songs(for: era).isEmpty else { return nil }
        return .startQuiz(.decade(era))
    }

    func formattedToday() -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        formatter.timeStyle = .none
        return formatter.string(from: Date())
    }
}
