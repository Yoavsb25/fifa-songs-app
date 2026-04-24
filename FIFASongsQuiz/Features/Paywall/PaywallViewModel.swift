import Foundation
import StoreKit

@Observable @MainActor final class PaywallViewModel {
    private(set) var products: [Product] = []
    var selectedProductID: String = ProductIDs.yearly
    private(set) var isLoadingProducts = false
    private(set) var isPurchasing = false
    private(set) var isRestoring = false
    private(set) var purchaseSuccess = false
    private(set) var errorMessage: String? = nil

    private let entitlementService: any EntitlementServiceProtocol

    init(entitlementService: any EntitlementServiceProtocol) {
        self.entitlementService = entitlementService
    }

    var selectedProduct: Product? {
        products.first { $0.id == selectedProductID }
    }

    var monthlyProduct: Product? {
        products.first { $0.id == ProductIDs.monthly }
    }

    var yearlyProduct: Product? {
        products.first { $0.id == ProductIDs.yearly }
    }

    func load() async {
        isLoadingProducts = true
        errorMessage = nil
        do {
            products = try await entitlementService.loadProducts()
            if products.isEmpty {
                errorMessage = "Couldn't load products. Check your connection."
            }
        } catch {
            errorMessage = "Couldn't load products. Check your connection."
        }
        isLoadingProducts = false
    }

    func purchase() async {
        guard let product = selectedProduct else { return }
        isPurchasing = true
        errorMessage = nil
        do {
            let success = try await entitlementService.purchase(product)
            purchaseSuccess = success
        } catch {
            errorMessage = "Purchase failed. Please try again."
        }
        isPurchasing = false
    }

    func restore() async {
        isRestoring = true
        await entitlementService.restorePurchases()
        isRestoring = false
    }
}
