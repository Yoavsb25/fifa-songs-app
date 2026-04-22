import SwiftUI
import FirebaseCore

@main
struct FIFASongsQuizApp: App {
    @State private var env: AppEnvironment
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false
    @Environment(\.scenePhase) private var scenePhase

    init() {
        if Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil {
            FirebaseApp.configure()
        }
        _env = State(initialValue: AppEnvironment())
    }

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(env)
                .fullScreenCover(isPresented: .init(
                    get: { !hasSeenOnboarding },
                    set: { hasSeenOnboarding = !$0 }
                )) {
                    OnboardingView()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        env.statsStore.resetDailyCountIfNeeded()
                    }
                }
        }
    }
}
