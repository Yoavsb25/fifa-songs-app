import SwiftUI

@main
struct FIFASongsQuizApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var env = AppEnvironment()
    @State private var router = AppRouter()
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(env)
                .environment(router)
                .fullScreenCover(isPresented: .init(
                    get: { !hasSeenOnboarding },
                    set: { hasSeenOnboarding = !$0 }
                )) {
                    OnboardingView()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        env.statsStore.resetDailyCountIfNeeded()
                        Task { await env.entitlementService.refreshEntitlement() }
                    }
                }
        }
    }
}
