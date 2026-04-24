import SwiftUI

struct QuizView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(AppRouter.self) private var router
    @State private var viewModel: QuizViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var shareImage: UIImage? = nil
    @State private var showShareSheet = false

    init(mode: QuizMode = .random) {
        _viewModel = State(initialValue: QuizViewModel(mode: mode))
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            if viewModel.showingEndOfRound {
                EndOfRoundView(
                    score: viewModel.score,
                    answers: viewModel.roundAnswers,
                    mode: viewModel.mode,
                    isPremium: env.entitlementService.state == .premium,
                    showDailyPromotionalReward: viewModel.didGrantDailyPromoReward,
                    onShare: handleShare,
                    onPlayAgain: {
                        if env.entitlementService.canStartRound(roundsPlayedToday: env.statsStore.roundsPlayedToday) {
                            viewModel.restartSession(
                                songRepository: env.songRepository,
                                entitlementService: env.entitlementService,
                                entitlementState: env.entitlementService.state
                            )
                        } else {
                            router.presentPaywall()
                        }
                    },
                    onHome: { dismiss() },
                    onPremiumTapped: { router.presentPaywall() }
                )
                .transition(.opacity)
            } else {
                quizContent
            }
        }
        .animation(.easeInOut(duration: 0.3), value: viewModel.showingEndOfRound)
        .onAppear {
            viewModel.start(
                songRepository: env.songRepository,
                audioService: env.audioService,
                statsStore: env.statsStore,
                entitlementService: env.entitlementService,
                entitlementState: env.entitlementService.state
            )
        }
        .onDisappear {
            env.audioService.stop()
        }
        .overlay {
            if viewModel.showingResult, let lastAnswer = viewModel.lastAnswer {
                ResultView(
                    answer: lastAnswer,
                    onNext: { viewModel.advanceToNext() }
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // #region agent log
                .onAppear {
                    #if canImport(UIKit)
                    let uikitKeyWindowTop: Any
                    if let t = DebugIngest.uikitKeyWindowTopInset() {
                        uikitKeyWindowTop = Double(t)
                    } else {
                        uikitKeyWindowTop = "nil"
                    }
                    #else
                    let uikitKeyWindowTop: Any = "n/a"
                    #endif
                    DebugIngest.log(
                        hypothesisId: "H3_H4",
                        location: "QuizView.swift:overlay+ResultView",
                        message: "UIKit at overlay (compare to ResultView GeometryReader)",
                        data: [
                            "uikitKeyWindowTop": uikitKeyWindowTop
                        ]
                    )
                }
                // #endregion
            }
        }
        .animation(.spring(duration: 0.35), value: viewModel.showingResult)
        .background {
            if let image = shareImage {
                ActivityPresenter(items: [image], isPresented: $showShareSheet)
            }
        }
        .sheet(isPresented: Binding(
            get: { router.showPaywall },
            set: { router.showPaywall = $0 }
        )) {
            PaywallView(entitlementService: env.entitlementService)
        }
    }

    private var isDailyMode: Bool {
        if case .daily = viewModel.mode { return true }
        return false
    }

    private func handleShare() {
        shareImage = ShareCardRenderer.render(
            score: viewModel.score,
            answers: viewModel.roundAnswers,
            peakStreak: viewModel.roundPeakStreak,
            mode: viewModel.mode
        )
        if shareImage != nil { showShareSheet = true }
    }

    private var quizContent: some View {
        VStack(spacing: 0) {
            // Full-width progress bar (very top, above safe area content)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(AppColors.surface)
                        .frame(height: 3)
                    Rectangle()
                        .fill(AppColors.primary)
                        .frame(
                            width: geo.size.width * (Double(min(viewModel.currentIndex + 1, 10)) / 10.0),
                            height: 3
                        )
                        .clipShape(.rect(topLeadingRadius: 0, bottomLeadingRadius: 0, bottomTrailingRadius: 2, topTrailingRadius: 2))
                        .animation(.easeInOut(duration: 0.3), value: viewModel.currentIndex)
                }
            }
            .frame(height: 3)

            if isDailyMode {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(AppColors.amber)
                    Text(DailyChallengeCopy.rewardQuizHint)
                        .font(.system(size: 11))
                        .foregroundStyle(AppColors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 4)
            }

            // Score / Streak strip
            HStack(spacing: 0) {
                // Score column (left)
                VStack(alignment: .leading, spacing: 1) {
                    Text("SCORE")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(AppColors.textSecondary)
                        .tracking(1.5)
                    Text("\(viewModel.score)")
                        .font(.system(size: 22, weight: .heavy))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                        .animation(.spring(), value: viewModel.score)
                }

                Spacer()

                // Question counter pill (center)
                Text("Q\(min(viewModel.currentIndex + 1, 10)) of 10")
                    .font(.system(size: 11))
                    .foregroundStyle(AppColors.textSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(AppColors.surface)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(AppColors.border, lineWidth: 1))

                Spacer()

                // Streak badge (right, only when > 0)
                if viewModel.streak > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 12, weight: .semibold))
                        Text("\(viewModel.streak)")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundStyle(AppColors.amber)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(AppColors.streakBadgeBackground)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(AppColors.streakBadgeBorder, lineWidth: 1))
                } else {
                    // Reserve space to keep center pill truly centered
                    Color.clear.frame(width: 44, height: 26)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 8)

            AudioPlayerControlView(
                audioService: env.audioService,
                onPlayPause: { viewModel.togglePlayPause() }
            )
            .padding(.horizontal, 16)
            .padding(.vertical, 16)

            if let question = viewModel.currentQuestion {
                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)],
                    spacing: 8
                ) {
                    ForEach(Array(question.yearOptions.enumerated()), id: \.element) { index, year in
                        AnswerTileView(
                            year: year,
                            correctYear: question.correctYear,
                            selectedYear: viewModel.selectedYear,
                            isAnswerRevealed: viewModel.isAnswerRevealed,
                            index: index,
                            onTap: { viewModel.tapAnswer(year) }
                        )
                    }
                }
                .padding(.horizontal, 16)
            }

            Button(action: { viewModel.skip() }) {
                Text("Skip")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppColors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(AppColors.border, lineWidth: 1.5)
                    )
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 32)
        }
    }
}
