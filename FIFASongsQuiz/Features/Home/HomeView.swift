import SwiftUI

struct HomeView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(AppRouter.self) private var router
    @State private var viewModel = HomeViewModel()

    var body: some View {
        @Bindable var r = router

        ZStack {
            AppColors.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    ambientHeader
                        .padding(.bottom, 4)

                    dailyChallengeCard
                        .padding(.horizontal, 14)

                    randomCard
                        .padding(.horizontal, 14)

                    decadeSection
                        .padding(.top, 8)

                    statsStrip
                        .padding(.horizontal, 14)
                }
                .padding(.bottom, 32)
            }
        }
        .fullScreenCover(item: $r.activeQuiz) { mode in
            QuizView(mode: mode)
                .environment(env)
                .environment(router)
        }
        .alert("Come back tomorrow", isPresented: $r.showAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(router.alertMessage ?? "")
        }
        .sheet(isPresented: $r.showPaywall) {
            PaywallView(entitlementService: env.entitlementService)
        }
        .onAppear {
            viewModel.fetchDailyChallenge(service: env.dailyChallengeService)
        }
    }

    private func handle(_ action: HomeAction) {
        switch action {
        case .startQuiz(let mode):
            router.presentQuiz(mode: mode)
        case .showComeBackAlert:
            router.alertMessage = "Come back tomorrow for a new challenge."
        case .showPaywall:
            router.presentPaywall()
        }
    }

    // MARK: - Ambient Header

    private var ambientHeader: some View {
        ZStack {
            RadialGradient(
                colors: [AppColors.primary.opacity(0.10), .clear],
                center: UnitPoint(x: 0.5, y: -0.2),
                startRadius: 0,
                endRadius: 200
            )
            .frame(height: 80)

            VStack(spacing: 6) {
                Text("PITCH STAR")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(AppColors.primary)
                    .tracking(2.5)

                Text("The FIFA Soundtrack Quiz")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(.white)
                    .tracking(-0.5)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.top, 56)
            .padding(.bottom, 20)
        }
    }

    // MARK: - Daily Challenge Card

    @ViewBuilder
    private var dailyChallengeCard: some View {
        let state = env.dailyChallengeService.state
        let isCompleted = env.statsStore.hasPlayedTodaysChallenge
        let dailyResult = env.statsStore.lastDailyResult
        let isUnavailable: Bool = {
            if case .unavailable = state { return true }
            return false
        }()

        Button {
            if let action = viewModel.dailyChallengeTapped(
                service: env.dailyChallengeService,
                statsStore: env.statsStore
            ) {
                handle(action)
            }
        } label: {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 18)
                    .fill(
                        LinearGradient(
                            stops: [
                                .init(color: AppColors.dailyCardGradientStart, location: 0),
                                .init(color: AppColors.dailyCardGradientMid, location: 0.6),
                                .init(color: AppColors.background, location: 1)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(AppColors.primary.opacity(0.20), lineWidth: 1)
                    )

                GeometryReader { geo in
                    HStack(spacing: 0) {
                        Spacer()
                        ZStack {
                            ForEach(0..<4, id: \.self) { i in
                                Rectangle()
                                    .fill(Color.white.opacity(0.07))
                                    .frame(width: 1, height: geo.size.height * 2)
                                    .offset(x: CGFloat(i) * 24, y: -geo.size.height * 0.2)
                            }
                        }
                        .frame(width: 120)
                        .clipped()
                        .transformEffect(.init(a: 1, b: 0, c: -0.35, d: 1, tx: 0, ty: 0))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 18))

                VStack(spacing: 0) {
                    LinearGradient(
                        colors: [AppColors.primary, AppColors.correct, .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(height: 3)
                    .clipShape(
                        .rect(topLeadingRadius: 18, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 18)
                    )
                    Spacer()
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("TODAY'S CHALLENGE")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(AppColors.primary)
                        .tracking(2)

                    Text("10 Songs. Can you place them all?")
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundStyle(.white)
                        .lineSpacing(4)

                    Text(DailyChallengeCopy.rewardDescription)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.white.opacity(0.55))
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .redacted(reason: state == .loading ? .placeholder : [])

                    HStack(alignment: .center, spacing: 12) {
                        Group {
                            if isCompleted, let result = dailyResult {
                                Text("Completed · \(result.correctCount)/10 ✓")
                                    .foregroundStyle(AppColors.correct)
                            } else {
                                Text(viewModel.formattedToday())
                                    .foregroundStyle(Color.white.opacity(0.45))
                            }
                        }
                        .font(.system(size: 11))
                        .redacted(reason: state == .loading ? .placeholder : [])

                        Spacer()

                        if isUnavailable {
                            Label("Unavailable", systemImage: "wifi.slash")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(AppColors.textSecondary)
                        } else if !isCompleted {
                            Text("Play Now")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 8)
                                .background(AppColors.primary)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }
                }
                .padding(16)
                .padding(.top, 3)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 200)
        }
        .disabled(isUnavailable || state == .loading)
        .opacity(isUnavailable ? 0.5 : 1.0)
    }

    // MARK: - Random Card

    private var randomCard: some View {
        Button {
            if let action = viewModel.randomTapped(
                songRepository: env.songRepository,
                entitlementService: env.entitlementService,
                statsStore: env.statsStore
            ) {
                handle(action)
            }
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(AppColors.surfaceElevated)
                        .frame(width: 36, height: 36)
                    Image(systemName: "shuffle")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(AppColors.primary)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Play Random")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("10 random questions · any era")
                        .font(.system(size: 11))
                        .foregroundStyle(AppColors.textSecondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppColors.border)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(AppColors.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(AppColors.surfaceElevated, lineWidth: 1)
            )
        }
    }

    // MARK: - Decade Section

    private var decadeSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("DECADE MODE")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(AppColors.primary)
                    .tracking(2)
                Spacer()
                if env.entitlementService.state == .free {
                    Label("Premium", systemImage: "lock.fill")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(AppColors.amber)
                }
            }
            .padding(.horizontal, 14)

            ForEach([Song.Era.early, .golden, .modern], id: \.self) { era in
                decadeCard(era: era)
                    .padding(.horizontal, 14)
            }
        }
    }

    private func decadeCard(era: Song.Era) -> some View {
        Button {
            if let action = viewModel.decadeTapped(
                era: era,
                entitlement: env.entitlementService,
                songRepository: env.songRepository
            ) {
                handle(action)
            }
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(AppColors.surfaceElevated)
                        .frame(width: 36, height: 36)
                    Image(systemName: "calendar")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(AppColors.primary)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(era.displayName)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("\(era.yearRange) · 10 questions")
                        .font(.system(size: 11))
                        .foregroundStyle(AppColors.textSecondary)
                }

                Spacer()

                if env.entitlementService.state == .free {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(AppColors.amber)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AppColors.border)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(AppColors.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(AppColors.surfaceElevated, lineWidth: 1)
            )
        }
    }

    // MARK: - Stats Strip

    private var statsStrip: some View {
        HStack(spacing: 0) {
            statColumn(
                value: "\(env.statsStore.currentDayStreak)",
                label: "DAY STREAK",
                valueColor: AppColors.amber
            )

            Divider()
                .frame(width: 1, height: 28)
                .background(AppColors.border)

            statColumn(
                value: "\(env.statsStore.totalScore)",
                label: "TOTAL PTS",
                valueColor: .white
            )

            Divider()
                .frame(width: 1, height: 28)
                .background(AppColors.border)

            statColumn(
                value: "\(env.statsStore.totalRoundsEver)",
                label: "ROUNDS",
                valueColor: .white
            )
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .background(AppColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(AppColors.surfaceElevated, lineWidth: 1)
        )
    }

    private func statColumn(value: String, label: String, valueColor: Color) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(valueColor)
                .contentTransition(.numericText())

            Text(label)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(AppColors.textSecondary)
                .tracking(0.5)
        }
        .frame(maxWidth: .infinity)
    }
}
