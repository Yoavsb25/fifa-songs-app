import Foundation
import SwiftData

@Observable @MainActor final class AppEnvironment {
    let songRepository: any SongRepositoryProtocol
    let audioService: any AudioServiceProtocol
    let entitlementService: any EntitlementServiceProtocol
    let dailyChallengeService: any DailyChallengeServiceProtocol
    let statsStore: any StatsStoreProtocol

    static let modelContainer: ModelContainer = {
        try! ModelContainer(for: RoundRecord.self)
    }()

    init() {
        let context = AppEnvironment.modelContainer.mainContext
        self.songRepository = SongRepository()
        self.audioService = AudioService()
        self.entitlementService = EntitlementService(initialState: .premium)
        self.dailyChallengeService = DailyChallengeService()
        self.statsStore = StatsStore(modelContext: context)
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
