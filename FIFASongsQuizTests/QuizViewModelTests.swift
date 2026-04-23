import XCTest
@testable import FIFASongsQuiz

@MainActor
final class QuizViewModelTests: XCTestCase {

    func testFreeUserGetsGoldenEraSongsOnly() {
        let repository = SongRepository()
        let goldenSongs = repository.availableSongs(for: .free)
        let allSongs = repository.allPlayableSongs()

        XCTAssertLessThan(goldenSongs.count, allSongs.count,
            "Free tier should have fewer songs than full catalogue")
        XCTAssertTrue(goldenSongs.allSatisfy { $0.era == .golden },
            "Free tier should only contain golden era songs (FIFA 06-16)")
    }

    func testPremiumUserGetsAllSongs() {
        let repository = SongRepository()
        let premiumSongs = repository.availableSongs(for: .premium)
        let allSongs = repository.allPlayableSongs()
        XCTAssertEqual(premiumSongs.count, allSongs.count)
    }
}
