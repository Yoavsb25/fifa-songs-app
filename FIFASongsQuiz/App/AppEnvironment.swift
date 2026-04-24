import Foundation

@Observable @MainActor final class AppEnvironment {
    let songRepository: any SongRepositoryProtocol
    let audioService: any AudioServiceProtocol
    let entitlementService: any EntitlementServiceProtocol
    let dailyChallengeService: any DailyChallengeServiceProtocol
    let statsStore: any StatsStoreProtocol

    init() {
        self.songRepository = SongRepository()
        self.audioService = AudioService()
        self.entitlementService = EntitlementService( initialState: .premium)
        self.dailyChallengeService = DailyChallengeService()
        self.statsStore = StatsStore()
        self.statsStore.resetDailyCountIfNeeded()
    }

    init(
        songRepository: any SongRepositoryProtocol,
        audioService: any AudioServiceProtocol,
        entitlementService: any EntitlementServiceProtocol,
        dailyChallengeService: any DailyChallengeServiceProtocol,
        statsStore: any StatsStoreProtocol
    ) {
        self.songRepository = songRepository
        self.audioService = audioService
        self.entitlementService = entitlementService
        self.dailyChallengeService = dailyChallengeService
        self.statsStore = statsStore
    }
}
