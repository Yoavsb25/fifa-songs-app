import SwiftUI

struct StatsView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var viewModel = StatsViewModel()

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            if env.entitlementService.state == .free {
                premiumGate
            } else {
                statsContent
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
            Image(systemName: "chart.bar.fill")
                .font(.system(size: 48))
                .foregroundStyle(AppColors.primary)
            Text("Stats are Premium")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(.white)
            Text("Upgrade to track your accuracy by era, longest streak, and total songs heard.")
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

    // MARK: - Stats Content

    private var statsContent: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                eraAccuracySection
                overallSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
    }

    // MARK: - Era Accuracy

    private var eraAccuracySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("ACCURACY BY ERA")
            ForEach([Song.Era.early, .golden, .modern], id: \.self) { era in
                eraRow(era: era)
            }
        }
    }

    private func eraRow(era: Song.Era) -> some View {
        let accuracy = env.statsStore.accuracy(for: era)
        let total = env.statsStore.eraTotal[era.rawValue, default: 0]

        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(era.displayName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Text(total == 0 ? "No questions yet" : "\(total) questions")
                    .font(.system(size: 12))
                    .foregroundStyle(AppColors.textSecondary)
            }
            Spacer()
            if let pct = accuracy {
                Text("\(Int(pct * 100))%")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(accuracyColor(pct))
            } else {
                Text("—")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
        .padding(16)
        .background(AppColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func accuracyColor(_ pct: Double) -> Color {
        if pct >= 0.7 { return AppColors.correct }
        if pct >= 0.4 { return AppColors.amber }
        return AppColors.wrong
    }

    // MARK: - Overall Stats

    private var overallSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("ALL TIME")
            HStack(spacing: 10) {
                statCard(value: "\(env.statsStore.longestStreak)", label: "BEST STREAK", color: AppColors.amber)
                statCard(value: "\(env.statsStore.totalSongsHeard)", label: "SONGS HEARD", color: .white)
                statCard(value: "\(env.statsStore.totalRoundsEver)", label: "ROUNDS", color: .white)
            }
        }
    }

    private func statCard(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(color)
                .contentTransition(.numericText())
            Text(label)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(AppColors.textSecondary)
                .tracking(0.5)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(AppColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(AppColors.textSecondary)
            .tracking(1.5)
    }
}
