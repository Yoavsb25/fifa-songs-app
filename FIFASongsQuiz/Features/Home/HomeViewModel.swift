import Foundation

@Observable @MainActor final class HomeViewModel {
    var showQuiz = false
    var showEmptyPoolAlert = false

    func playTapped(songRepository: SongRepository) {
        if songRepository.allPlayableSongs().isEmpty {
            showEmptyPoolAlert = true
        } else {
            showQuiz = true
        }
    }
}
