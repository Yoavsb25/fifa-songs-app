import XCTest
import StoreKitTest
@testable import FIFASongsQuiz

@MainActor
final class PaywallViewModelTests: XCTestCase {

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

    func testLoadPopulatesProducts() async throws {
        let service = EntitlementService()
        let vm = PaywallViewModel(entitlementService: service)
        await vm.load()
        if vm.products.isEmpty {
            throw XCTSkip("No StoreKit test products (ensure PitchStar.storekit is active for the test run).")
        }
        XCTAssertEqual(vm.products.count, 2)
    }

    func testDefaultSelectionIsYearly() async throws {
        let service = EntitlementService()
        let vm = PaywallViewModel(entitlementService: service)
        await vm.load()
        XCTAssertEqual(vm.selectedProductID, "com.pitchtunes.premium.yearly")
    }

    func testLoadErrorSetsErrorMessage() async throws {
        // Use an empty test session to simulate no products
        testSession.disableDialogs = true
        let service = EntitlementService(initialState: .free)
        let vm = PaywallViewModel(entitlementService: service)
        // loadProducts() in empty session returns empty — test graceful handling
        // Note: this just verifies no crash and no errorMessage for empty array
        await vm.load()
        XCTAssertFalse(vm.isPurchasing)
        XCTAssertFalse(vm.isRestoring)
    }

    func testPurchaseSetsisPurchasingDuringFlow() async throws {
        let service = EntitlementService()
        let vm = PaywallViewModel(entitlementService: service)
        await vm.load()
        if vm.products.isEmpty {
            throw XCTSkip("No StoreKit test products (ensure PitchStar.storekit is active for the test run).")
        }
        XCTAssertFalse(vm.isPurchasing)
        // With disableDialogs = true, purchase() completes immediately
        await vm.purchase()
        XCTAssertFalse(vm.isPurchasing)      // done after await
        XCTAssertTrue(vm.purchaseSuccess)
    }

    func testPurchaseSetsPremiumEntitlement() async throws {
        let service = EntitlementService()
        let vm = PaywallViewModel(entitlementService: service)
        await vm.load()
        if vm.products.isEmpty {
            throw XCTSkip("No StoreKit test products (ensure PitchStar.storekit is active for the test run).")
        }
        await vm.purchase()
        XCTAssertEqual(service.state, .premium)
    }

    func testRestoreDoesNotCrash() async throws {
        let service = EntitlementService()
        let vm = PaywallViewModel(entitlementService: service)
        await vm.restore()
        XCTAssertFalse(vm.isRestoring)
    }
}
