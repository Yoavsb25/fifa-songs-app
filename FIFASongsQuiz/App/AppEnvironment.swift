import Foundation

@Observable @MainActor final class AppEnvironment {
    let songRepository: SongRepository
    let audioService: AudioService
    let entitlementService: EntitlementService
    let dailyChallengeService: DailyChallengeService
    let statsStore: StatsStore

    init() {
        songRepository = SongRepository()
        audioService = AudioService()
        entitlementService = EntitlementService()
        dailyChallengeService = DailyChallengeService()
        statsStore = StatsStore()
        statsStore.resetDailyCountIfNeeded()
    }
}
