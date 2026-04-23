import XCTest
@testable import FIFASongsQuiz

// MARK: - Mock Backend

final class MockBackendService: BackendServiceProtocol {
    var stubbedChallenge: DailyChallenge?
    var stubbedError: Error?
    private(set) var fetchCallCount = 0

    func fetchDailyChallenge(for date: String) async throws -> DailyChallenge {
        fetchCallCount += 1
        if let error = stubbedError { throw error }
        return stubbedChallenge ?? DailyChallenge(date: date, songIDs: [], version: 1)
    }
}

// MARK: - Tests

final class DailyChallengeServiceTests: XCTestCase {

    var defaults: UserDefaults!
    var mockBackend: MockBackendService!

    let today = DateUtils.todayISO()
    let yesterday = "2000-01-01"

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: "DailyChallengeServiceTests-\(UUID().uuidString)")!
        mockBackend = MockBackendService()
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: defaults.description)
        super.tearDown()
    }

    // MARK: - Cache hit

    func testCacheHitReturnsCachedValueWithoutNetworkCall() async {
        let cached = DailyChallenge(date: today, songIDs: ["a", "b"], version: 1)
        storeCached(cached)

        let service = DailyChallengeService(backend: mockBackend, defaults: defaults)
        await service.fetchTodayChallenge()

        XCTAssertEqual(mockBackend.fetchCallCount, 0)
        if case .available(let challenge) = service.state {
            XCTAssertEqual(challenge.songIDs, ["a", "b"])
        } else {
            XCTFail("Expected .available, got \(service.state)")
        }
    }

    // MARK: - Stale cache

    func testStaleCacheTriggersNetworkFetch() async {
        let stale = DailyChallenge(date: yesterday, songIDs: ["old"], version: 1)
        storeCached(stale)

        let fresh = DailyChallenge(date: today, songIDs: ["new"], version: 2)
        mockBackend.stubbedChallenge = fresh

        let service = DailyChallengeService(backend: mockBackend, defaults: defaults)
        await service.fetchTodayChallenge()

        XCTAssertEqual(mockBackend.fetchCallCount, 1)
        if case .available(let challenge) = service.state {
            XCTAssertEqual(challenge.songIDs, ["new"])
        } else {
            XCTFail("Expected .available, got \(service.state)")
        }
    }

    // MARK: - Fetch failure with valid cache

    func testFetchFailureWithStaleCacheReturnsUnavailable() async {
        let staleCache = DailyChallenge(date: yesterday, songIDs: ["cached"], version: 1)
        storeCached(staleCache)
        mockBackend.stubbedError = BackendError.networkUnavailable

        let service = DailyChallengeService(backend: mockBackend, defaults: defaults)
        await service.fetchTodayChallenge()

        XCTAssertEqual(service.state, .unavailable,
            "Stale cache (wrong date) must not be served when network fails")
    }

    func testFetchFailureWithTodaysCacheReturnsAvailable() async {
        let todaysCache = DailyChallenge(date: today, songIDs: ["fresh"], version: 1)
        storeCached(todaysCache)
        mockBackend.stubbedError = BackendError.networkUnavailable

        let service = DailyChallengeService(backend: mockBackend, defaults: defaults)
        await service.fetchTodayChallenge()

        if case .available(let challenge) = service.state {
            XCTAssertEqual(challenge.songIDs, ["fresh"])
        } else {
            XCTFail("Expected .available from today's cache, got \(service.state)")
        }
    }

    // MARK: - Fetch failure with no cache

    func testFetchFailureWithNoCacheReturnsUnavailable() async {
        mockBackend.stubbedError = BackendError.networkUnavailable

        let service = DailyChallengeService(backend: mockBackend, defaults: defaults)
        await service.fetchTodayChallenge()

        XCTAssertEqual(service.state, .unavailable)
    }

    // MARK: - Helpers

    private func storeCached(_ challenge: DailyChallenge) {
        guard let data = try? JSONEncoder().encode(challenge) else { return }
        defaults.set(data, forKey: "cachedDailyChallenge")
    }
}
