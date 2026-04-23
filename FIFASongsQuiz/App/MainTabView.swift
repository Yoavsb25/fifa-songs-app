import SwiftUI

struct MainTabView: View {
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }

            NavigationStack {
                StatsView()
                    .navigationTitle("Stats")
                    .navigationBarTitleDisplayMode(.large)
            }
            .tabItem {
                Label("Stats", systemImage: "chart.bar.fill")
            }

            NavigationStack {
                CatalogView()
                    .navigationTitle("Catalog")
                    .navigationBarTitleDisplayMode(.large)
            }
            .tabItem {
                Label("Catalog", systemImage: "music.note.list")
            }
        }
        .tint(AppColors.primary)
    }
}
