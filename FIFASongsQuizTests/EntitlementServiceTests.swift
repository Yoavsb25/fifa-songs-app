import XCTest
import StoreKitTest
@testable import FIFASongsQuiz

@MainActor
final class EntitlementServiceTests: XCTestCase {

    var testSession: SKTestSession!

    override func setUp() async throws {
        try await super.setUp()
        testSession = try SKTestSession(configurationFileNamed: "PitchStar")
        testSession.disableDialogs = true
        testSession.clearTransactions()
        testSession.resetToDefaultState()
    }

    override func tearDown() async throws {
        testSession?.clearTransactions()
        try await super.tearDown()
    }

    // MARK: - Default state

    func testDefaultStateIsFree() {
        let service = EntitlementService()
        XCTAssertEqual(service.state, .free)
    }

    // MARK: - Free tier canStartRound

    func testFreeUserCanStartRoundWhenUnderLimit() {
        let service = EntitlementService()
        XCTAssertTrue(service.canStartRound(roundsPlayedToday: 0))
        XCTAssertTrue(service.canStartRound(roundsPlayedToday: 1))
        XCTAssertTrue(service.canStartRound(roundsPlayedToday: 2))
    }

    func testFreeUserCannotStartRoundAtOrOverLimit() {
        let service = EntitlementService()
        XCTAssertFalse(service.canStartRound(roundsPlayedToday: 3))
        XCTAssertFalse(service.canStartRound(roundsPlayedToday: 10))
    }

    // MARK: - Premium canStartRound

    func testPremiumUserCanAlwaysStartRound() {
        let service = EntitlementService(initialState: .premium)
        XCTAssertEqual(service.state, .premium)
        XCTAssertTrue(service.canStartRound(roundsPlayedToday: 0))
        XCTAssertTrue(service.canStartRound(roundsPlayedToday: 100))
    }

    /// `init(initialState:)` is used for local testing; app scene activation calls `refreshEntitlement()` and must not clear this.
    func testInitialStatePremiumSurvivesRefresh() async {
        let service = EntitlementService(initialState: .premium)
        await service.refreshEntitlement()
        XCTAssertEqual(service.state, .premium)
    }

    // MARK: - State transitions via initialState

    func testFreeStateBlocksAtLimit() {
        let service = EntitlementService(initialState: .free)
        XCTAssertEqual(service.state, .free)
        XCTAssertTrue(service.canStartRound(roundsPlayedToday: 2))
        XCTAssertFalse(service.canStartRound(roundsPlayedToday: 3))
    }

    func testPremiumStateNeverBlocks() {
        let service = EntitlementService(initialState: .premium)
        XCTAssertEqual(service.state, .premium)
        for i in 0...100 {
            XCTAssertTrue(service.canStartRound(roundsPlayedToday: i))
        }
    }

    // MARK: - StoreKit integration (requires scheme StoreKit config)

    func testStoreKitPurchaseSimulation() async throws {
        let service = EntitlementService()
        XCTAssertEqual(service.state, .free)

        do {
            try testSession.buyProduct(productIdentifier: "com.pitchtunes.premium.monthly")
            await service.refreshEntitlement()
            XCTAssertEqual(service.state, .premium)
            XCTAssertTrue(service.canStartRound(roundsPlayedToday: 100))
        } catch {
            throw XCTSkip("StoreKit purchase simulation not available in this environment: \(error)")
        }
    }

    func testStoreKitYearlyPurchaseSimulation() async throws {
        let service = EntitlementService()

        do {
            try testSession.buyProduct(productIdentifier: "com.pitchtunes.premium.yearly")
            await service.refreshEntitlement()
            XCTAssertEqual(service.state, .premium)
        } catch {
            throw XCTSkip("StoreKit purchase simulation not available in this environment: \(error)")
        }
    }

    func testStoreKitExpirySimulation() async throws {
        let service = EntitlementService()

        do {
            try testSession.buyProduct(productIdentifier: "com.pitchtunes.premium.monthly")
            await service.refreshEntitlement()
            XCTAssertEqual(service.state, .premium)

            try testSession.expireSubscription(productIdentifier: "com.pitchtunes.premium.monthly")
            await service.refreshEntitlement()
            XCTAssertEqual(service.state, .free)
        } catch {
            throw XCTSkip("StoreKit subscription expiry not available in this environment: \(error)")
        }
    }

    // MARK: - Local promotional (daily 10/10) — client-trust; must match `EntitlementService` storage key

    private let promoDefaultsKey = "entitlementPromotionalPremiumExpires"

    func testPromotionalGrantSetsPremiumAndUnlimitedRounds() async {
        let suite = UserDefaults(suiteName: "FIFASongsQuiz.tests.promo.\(UUID().uuidString)")!
        let service = EntitlementService(userDefaults: suite)
        await service.refreshEntitlement()
        let granted = await service.grantDailyChallengePerfectReward()
        XCTAssertTrue(granted)
        XCTAssertEqual(service.state, .premium)
        XCTAssertTrue(service.canStartRound(roundsPlayedToday: 100))
    }

    func testRefreshClearsExpiredPromotionalAndSetsFree() async {
        let suite = UserDefaults(suiteName: "FIFASongsQuiz.tests.promoexp.\(UUID().uuidString)")!
        suite.set(Date.distantPast.timeIntervalSinceReferenceDate, forKey: promoDefaultsKey)
        let service = EntitlementService(userDefaults: suite)
        await service.refreshEntitlement()
        XCTAssertEqual(service.state, .free)
        XCTAssertNil(suite.object(forKey: promoDefaultsKey))
    }

    func testGrantReturnsFalseWhenStoreKitSubscribed() async throws {
        let suite = UserDefaults(suiteName: "FIFASongsQuiz.tests.grantsub.\(UUID().uuidString)")!
        let service = EntitlementService(userDefaults: suite)
        do {
            try testSession.buyProduct(productIdentifier: "com.pitchtunes.premium.monthly")
            await service.refreshEntitlement()
            let granted = await service.grantDailyChallengePerfectReward()
            XCTAssertFalse(granted)
        } catch {
            throw XCTSkip("StoreKit not available: \(error)")
        }
    }
}
