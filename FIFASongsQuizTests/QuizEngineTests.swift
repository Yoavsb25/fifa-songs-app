import XCTest
@testable import FIFASongsQuiz

final class QuizEngineTests: XCTestCase {

    var engine: QuizEngine!
    var songs: [Song]!

    override func setUp() {
        super.setUp()
        engine = QuizEngine()
        // 27 songs across distinct years, all with preview URLs
        songs = (1998...2024).map { year in
            Song(
                id: "song-\(year)", title: "Song \(year)", artist: "Artist \(year)",
                fifaYears: [year], previewURL: "https://example.com/\(year).m4a",
                appleMusicID: nil, spotifyID: nil, era: .golden
            )
        }
    }

    func testGeneratesExactlyTenQuestions() {
        let session = engine.generateSession(from: songs, count: 10)
        XCTAssertEqual(session.questions.count, 10)
    }

    func testGeneratesFewerQuestionsWhenPoolIsSmall() {
        let smallPool = Array(songs.prefix(5))
        let session = engine.generateSession(from: smallPool, count: 10)
        XCTAssertEqual(session.questions.count, 5)
    }

    func testGeneratesEmptySessionFromEmptyPool() {
        let session = engine.generateSession(from: [], count: 10)
        XCTAssertEqual(session.questions.count, 0)
    }

    func testNoDuplicateSongsInSession() {
        let session = engine.generateSession(from: songs, count: 10)
        let ids = session.questions.map { $0.song.id }
        XCTAssertEqual(ids.count, Set(ids).count, "Duplicate songs found in session")
    }

    func testEachQuestionHasExactlyFourYearOptions() {
        let session = engine.generateSession(from: songs, count: 10)
        for question in session.questions {
            XCTAssertEqual(question.yearOptions.count, 4, "Question has \(question.yearOptions.count) options, expected 4")
        }
    }

    func testCorrectYearAlwaysInOptions() {
        let session = engine.generateSession(from: songs, count: 10)
        for question in session.questions {
            XCTAssertTrue(
                question.yearOptions.contains(question.correctYear),
                "correctYear \(question.correctYear) not found in yearOptions \(question.yearOptions)"
            )
        }
    }

    func testDistractorsAreClosestYearsByProximity() {
        // Pool: [2005, 2007, 2008, 2009, 2012, 2015]. Correct: 2007.
        // Closest 3 (excluding 2007): 2008 (d=1), 2009 (d=2), 2005 (d=2).
        let pool = [2005, 2007, 2008, 2009, 2012, 2015]
        let distractors = engine.distractorYears(for: 2007, in: pool)
        XCTAssertEqual(distractors.count, 3)
        XCTAssertTrue(distractors.contains(2008))
        XCTAssertTrue(distractors.contains(2009))
        XCTAssertTrue(distractors.contains(2005))
        XCTAssertFalse(distractors.contains(2007))
    }

    func testExcludesSongsWithNoPreviewURL() {
        var mixedSongs = songs!
        mixedSongs[0] = Song(
            id: "no-preview", title: "No Preview", artist: "Artist",
            fifaYears: [2000], previewURL: nil,
            appleMusicID: nil, spotifyID: nil, era: .early
        )
        let session = engine.generateSession(from: mixedSongs, count: 10)
        for question in session.questions {
            XCTAssertNotNil(question.song.previewURL)
        }
    }

    func testCorrectYearEqualsFirstFifaYear() {
        let session = engine.generateSession(from: songs, count: 10)
        for question in session.questions {
            XCTAssertEqual(question.correctYear, question.song.fifaYears[0])
        }
    }

    // MARK: - generateSession(for:from:)

    func testDailySessionPreservesInputOrder() {
        let ordered = Array(songs.prefix(5))
        let session = engine.generateSession(for: ordered, from: songs)
        let sessionIDs = session.questions.map { $0.song.id }
        let expectedIDs = ordered.map { $0.id }
        XCTAssertEqual(sessionIDs, expectedIDs)
    }

    func testDailySessionDistractorsAreCorrect() {
        let orderedSongs = Array(songs.prefix(5))
        let session = engine.generateSession(for: orderedSongs, from: songs)
        for question in session.questions {
            XCTAssertTrue(question.yearOptions.contains(question.correctYear))
            XCTAssertEqual(question.yearOptions.count, 4)
        }
    }

    func testDistractorYearsWithFewerThanThreeCandidates() {
        let pool = [2007, 2010]
        let distractors = engine.distractorYears(for: 2007, in: pool)
        XCTAssertEqual(distractors.count, 1)
        XCTAssertEqual(distractors.first, 2010)
    }

    func testDistractorYearsWithEmptyPool() {
        let distractors = engine.distractorYears(for: 2007, in: [])
        XCTAssertTrue(distractors.isEmpty)
    }

    func testDistractorYearsExcludesCorrectYear() {
        let pool = [2007]
        let distractors = engine.distractorYears(for: 2007, in: pool)
        XCTAssertTrue(distractors.isEmpty)
    }

    func testDecadeModeSessionContainsOnlyEraMatchingSongs() {
        let repo = SongRepository()
        let goldenSongs = repo.songs(for: .golden)
        guard !goldenSongs.isEmpty else { return }

        let engine = QuizEngine()
        let session = engine.generateSession(from: goldenSongs, count: min(5, goldenSongs.count))
        XCTAssertTrue(
            session.questions.allSatisfy { $0.song.era == .golden },
            "Decade session must only contain songs from the selected era"
        )
    }

    func testDailySessionSkipsSongsWithoutPreviewURL() {
        var noPreview = songs[0]
        noPreview = Song(
            id: noPreview.id,
            title: noPreview.title,
            artist: noPreview.artist,
            fifaYears: noPreview.fifaYears,
            previewURL: nil,
            appleMusicID: nil,
            spotifyID: nil,
            era: noPreview.era
        )
        let ordered = [noPreview] + Array(songs.prefix(4))
        let session = engine.generateSession(for: ordered, from: songs)
        for question in session.questions {
            XCTAssertNotNil(question.song.previewURL)
        }
    }
}
