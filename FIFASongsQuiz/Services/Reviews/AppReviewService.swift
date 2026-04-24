import StoreKit
import UIKit

enum AppReviewService {
    private static let reviewThresholds: Set<Int> = [3, 10, 30]

    @MainActor
    static func requestIfEligible(totalRoundsEver: Int) {
        guard reviewThresholds.contains(totalRoundsEver) else { return }
        guard let scene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene
        else { return }
        SKStoreReviewController.requestReview(in: scene)
    }
}
