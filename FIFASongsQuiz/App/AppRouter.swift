import SwiftUI

@Observable @MainActor final class AppRouter {
    var activeQuiz: QuizMode? = nil
    var showPaywall = false
    var showOnboarding = false

    var alertMessage: String? = nil
    var showAlert: Bool {
        get { alertMessage != nil }
        set { if !newValue { alertMessage = nil } }
    }

    func presentQuiz(mode: QuizMode) {
        activeQuiz = mode
    }

    func presentPaywall() {
        showPaywall = true
    }

    func dismissQuiz() {
        activeQuiz = nil
    }
}
