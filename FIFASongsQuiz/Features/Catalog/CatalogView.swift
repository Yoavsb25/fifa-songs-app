import SwiftUI

struct CatalogView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var viewModel = CatalogViewModel()

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            if env.entitlementService.state == .free {
                premiumGate
            } else {
                catalogContent
            }
        }
        .sheet(isPresented: $viewModel.showPaywall) {
            PaywallView(entitlementService: env.entitlementService)
        }
    }

    // MARK: - Premium Gate

    private var premiumGate: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "music.note.list")
                .font(.system(size: 48))
                .foregroundStyle(AppColors.primary)
            Text("Full Catalog")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(.white)
            Text("Browse all songs across FIFA 98 to FIFA 24. Premium only.")
                .font(.system(size: 15))
                .foregroundStyle(AppColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("Unlock Premium") {
                viewModel.showPaywall = true
            }
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(AppColors.primary)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .padding(.horizontal, 32)
            Spacer()
        }
    }

    // MARK: - Catalog Content

    private var catalogContent: some View {
        let groups = viewModel.groupedSongs(
            from: env.songRepository,
            entitlement: env.entitlementService.state
        )
        return List {
            ForEach(groups, id: \.year) { group in
                Section(fifaLabel(for: group.year)) {
                    ForEach(group.songs) { song in
                        songRow(song)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(AppColors.background)
        .searchable(
            text: Binding(
                get: { viewModel.searchText },
                set: { viewModel.searchText = $0 }
            ),
            prompt: "Search songs or artists"
        )
    }

    private func songRow(_ song: Song) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(song.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Text(song.artist)
                    .font(.system(size: 13))
                    .foregroundStyle(AppColors.textSecondary)
            }

            Spacer()

            if let url = song.appleMusicURL {
                Link(destination: url) {
                    Image(systemName: "apple.logo")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .background(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.988, green: 0.227, blue: 0.373),
                                    Color(red: 0.863, green: 0.149, blue: 0.498)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 7))
                }
            }
        }
        .padding(.vertical, 2)
        .listRowBackground(AppColors.surface)
    }

    private func fifaLabel(for year: Int) -> String {
        String(format: "FIFA %02d", year % 100)
    }
}
