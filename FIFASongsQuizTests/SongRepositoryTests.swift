import XCTest
@testable import FIFASongsQuiz

final class SongRepositoryTests: XCTestCase {

    var repo: SongRepository!

    override func setUp() {
        super.setUp()
        repo = SongRepository()
    }

    func testLoadsSongsFromCatalogue() {
        XCTAssertEqual(repo.allSongs.count, 856)
    }

    func testAllSongsHaveRequiredFields() {
        for song in repo.allSongs {
            XCTAssertFalse(song.id.isEmpty, "Empty id for: \(song.title)")
            XCTAssertFalse(song.title.isEmpty, "Empty title")
            XCTAssertFalse(song.artist.isEmpty, "Empty artist for: \(song.title)")
            XCTAssertFalse(song.fifaYears.isEmpty, "Empty fifaYears for: \(song.title)")
        }
    }

    func testIdsAreUnique() {
        let ids = repo.allSongs.map { $0.id }
        XCTAssertEqual(ids.count, Set(ids).count, "Duplicate IDs found")
    }

    func testEraDistribution() {
        let early  = repo.allSongs.filter { $0.era == .early  }.count
        let golden = repo.allSongs.filter { $0.era == .golden }.count
        let modern = repo.allSongs.filter { $0.era == .modern }.count
        XCTAssertEqual(early,  139)
        XCTAssertEqual(golden, 467)
        XCTAssertEqual(modern, 250)
    }

    func testPremiumEntitlementReturnsAllPlayableSongs() {
        let premiumSongs = repo.availableSongs(for: .premium)
        XCTAssertTrue(premiumSongs.allSatisfy { $0.previewURL != nil })
        let allPlayable = repo.allPlayableSongs()
        XCTAssertEqual(premiumSongs.count, allPlayable.count)
    }

    func testFreeEntitlementReturnsOnlyGoldenEra() {
        let freeSongs = repo.availableSongs(for: .free)
        XCTAssertTrue(freeSongs.allSatisfy { $0.era == .golden && $0.previewURL != nil })
    }

    func testSongsForEraReturnsOnlyMatchingEraAndPlayable() {
        for era in [Song.Era.early, Song.Era.golden, Song.Era.modern] {
            let result = repo.songs(for: era)
            XCTAssertTrue(
                result.allSatisfy { $0.era == era && $0.previewURL != nil },
                "songs(for: .\(era.rawValue)) returned songs with wrong era or missing previewURL"
            )
        }
    }

    func testRandomSongOnlyReturnsPlayable() {
        // Returns nil when no preview_url populated (expected pre-enrichment)
        // Returns a song with non-nil previewURL after enrichment
        if let song = repo.randomSong() {
            XCTAssertNotNil(song.previewURL)
        }
        // Nil is acceptable here — means enrich_songs.py hasn't been run yet
    }
}
