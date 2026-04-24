import Foundation
import FirebaseAnalytics

enum AnalyticsService {
    static func logQuizStarted(mode: QuizMode, isPremium: Bool) {
        Analytics.logEvent("quiz_started", parameters: [
            "mode": mode.analyticsName as NSObject,
            "is_premium": isPremium as NSObject
        ])
    }

    static func logRoundCompleted(score: Int, correctCount: Int, mode: QuizMode) {
        Analytics.logEvent("round_completed", parameters: [
            "score": score as NSObject,
            "correct_count": correctCount as NSObject,
            "mode": mode.analyticsName as NSObject
        ])
    }

    static func logPaywallViewed() {
        Analytics.logEvent("paywall_viewed", parameters: nil)
    }

    static func logPurchaseInitiated(productID: String) {
        Analytics.logEvent("purchase_initiated", parameters: [
            "product_id": productID as NSObject
        ])
    }

    static func logPurchaseCompleted(productID: String) {
        Analytics.logEvent("purchase_completed", parameters: [
            "product_id": productID as NSObject
        ])
    }
}

private extension QuizMode {
    var analyticsName: String {
        switch self {
        case .random: return "random"
        case .daily: return "daily"
        case .decade(let era): return "decade_\(era.rawValue)"
        }
    }
}
