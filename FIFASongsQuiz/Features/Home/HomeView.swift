import SwiftUI

struct HomeView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var viewModel = HomeViewModel()

    var body: some View {
        @Bindable var vm = viewModel

        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                VStack(spacing: 6) {
                    Text("Pitch Tunes")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(.white)

                    Text("Hear the song. Guess the FIFA year.")
                        .font(.system(size: 15))
                        .foregroundStyle(AppColors.textSecondary)
                }
                .padding(.top, 56)
                .padding(.bottom, 40)

                // Cards
                VStack(spacing: 12) {
                    dailyChallengeCard
                    randomCard
                }
                .padding(.horizontal, 16)

                Spacer()
            }
        }
        .fullScreenCover(item: $vm.pendingMode) { mode in
            QuizView(mode: mode)
                .environment(env)
        }
        .alert("Come back tomorrow", isPresented: $vm.showComeBackAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Come back tomorrow for a new challenge.")
        }
        .alert("Daily limit reached", isPresented: $vm.showPaywallAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Free users get 3 rounds per day. Come back tomorrow or subscribe for unlimited access.")
        }
        .onAppear {
            viewModel.fetchDailyChallenge(service: env.dailyChallengeService)
        }
    }

    // MARK: - Daily Challenge Card

    @ViewBuilder
    private var dailyChallengeCard: some View {
        let state = env.dailyChallengeService.state
        let isCompleted = env.statsStore.hasPlayedTodaysChallenge
        let dailyResult = env.statsStore.lastDailyResult

        Button {
            viewModel.dailyChallengeTapped(
                service: env.dailyChallengeService,
                statsStore: env.statsStore
            )
        } label: {
            HStack(spacing: 16) {
                Image(systemName: isCompleted ? "checkmark.circle.fill" : "calendar")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(isCompleted ? AppColors.correct : AppColors.primary)
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Today's Challenge")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)

                    Group {
                        if case .loading = state {
                            Text("Loading…")
                        } else if isCompleted, let result = dailyResult {
                            Text("Completed · \(result.correctCount)/10 ✓")
                                .foregroundStyle(AppColors.correct)
                        } else {
                            Text(viewModel.formattedToday())
                        }
                    }
                    .font(.system(size: 13))
                    .foregroundStyle(AppColors.textSecondary)
                }
                .redacted(reason: state == .loading ? .placeholder : [])

                Spacer()

                if case .unavailable = state {
                    Image(systemName: "wifi.slash")
                        .font(.system(size: 15))
                        .foregroundStyle(AppColors.textSecondary)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 88)
            .background(
                isCompleted
                    ? AppColors.correct.opacity(0.15)
                    : AppColors.surface
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(
                        isCompleted ? AppColors.correct.opacity(0.4) : AppColors.border,
                        lineWidth: 1.5
                    )
            )
        }
        .disabled({
            if case .unavailable = state { return true }
            if case .loading = state { return true }
            return false
        }())
        .opacity({
            if case .unavailable = state { return 0.5 }
            return 1.0
        }())
    }

    // MARK: - Random Card

    private var randomCard: some View {
        Button {
            viewModel.randomTapped(
                songRepository: env.songRepository,
                entitlement: env.entitlementService,
                statsStore: env.statsStore
            )
        } label: {
            HStack(spacing: 16) {
                Image(systemName: "shuffle")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(AppColors.primary)
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Play Random")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)

                    Text("10 questions")
                        .font(.system(size: 13))
                        .foregroundStyle(AppColors.textSecondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppColors.textSecondary)
            }
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 88)
            .background(AppColors.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(AppColors.border, lineWidth: 1.5)
            )
        }
    }

}
