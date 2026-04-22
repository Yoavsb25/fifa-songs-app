import Foundation

@Observable final class AppEnvironment {
    let songRepository: SongRepository
    let audioService: AudioService
    let entitlementService: EntitlementService

    init() {
        songRepository = SongRepository()
        audioService = AudioService()
        entitlementService = EntitlementService()
    }
}
