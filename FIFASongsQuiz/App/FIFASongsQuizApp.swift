import SwiftUI

@main
struct FIFASongsQuizApp: App {
    @State private var env = AppEnvironment()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(env)
        }
    }
}
