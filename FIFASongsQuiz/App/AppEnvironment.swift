import Foundation

@Observable final class AppEnvironment {
    let songRepository: SongRepository
    let audioService: AudioService

    init() {
        songRepository = SongRepository()
        audioService = AudioService()
    }
}
