import SwiftUI

struct EndOfRoundView: View {
    let score: Int
    let answers: [AnswerResult]
    let mode: QuizMode
    let isPremium: Bool
    let showDailyPromotionalReward: Bool
    let onShare: () -> Void
    let onPlayAgain: () -> Void
    let onHome: () -> Void
    let onPremiumTapped: () -> Void

    @State private var displayedScore: Int = 0

    private var correctCount: Int { answers.filter { $0.isCorrect }.count }

    private var isDaily: Bool {
        if case .daily = mode { return true }
        return false
    }

    private var rankLabel: String {
        switch correctCount {
        case 0...2: return "TONE DEAF"
        case 3...5: return "CASUAL FAN"
        case 6...7: return "SHARP EAR"
        case 8...9: return "FIFA HEAD"
        default:    return "LEGEND 🏆"
        }
    }

    private var bestStreak: Int {
        var current = 0
        var best = 0
        for a in answers {
            if a.isCorrect {
                current += 1
                best = max(best, current)
            } else {
                current = 0
            }
        }
        return best
    }

    private var avgScore: Int {
        guard !answers.isEmpty else { return 0 }
        return score / answers.count
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            // Amber ambient glow header
            VStack {
                RadialGradient(
                    colors: [AppColors.amber.opacity(0.12), .clear],
                    center: UnitPoint(x: 0.5, y: -0.1),
                    startRadius: 0,
                    endRadius: 300
                )
                .frame(height: 120)
                Spacer()
            }
            .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    Spacer().frame(height: 40)

                    // Rank badge
                    Text(rankLabel)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(AppColors.amber)
                        .tracking(1.5)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 4)
                        .background(AppColors.amber.opacity(0.12))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(AppColors.amber.opacity(0.30), lineWidth: 1))

                    Spacer().frame(height: 12)

                    // Score hero
                    Text("\(displayedScore)")
                        .font(.system(size: 68, weight: .heavy))
                        .foregroundStyle(.white)
                        .tracking(-2)
                        .contentTransition(.numericText())
                        .animation(.easeOut(duration: 1.2), value: displayedScore)

                    Text("\(correctCount) of \(answers.count) correct")
                        .font(.system(size: 13))
                        .foregroundStyle(AppColors.textSecondary)
                        .padding(.top, 2)

                    Spacer().frame(height: 28)

                    // Mini stats row
                    miniStatsRow
                        .padding(.horizontal, 16)

                    Spacer().frame(height: 20)

                    // Round recap
                    songRecapList
                        .padding(.horizontal, 16)

                    Spacer().frame(height: 20)

                    if isDaily, showDailyPromotionalReward {
                        dailyPromoUnlockedBanner
                            .padding(.horizontal, 16)
                        Spacer().frame(height: 16)
                    }

                    // Bottom action area
                    VStack(spacing: 12) {
                        if !isPremium { premiumCard }
                        if !isDaily { playAgainButton }
                        shareHomeRow
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 32)
                }
            }
        }
        .onAppear {
            displayedScore = score
        }
    }

    // MARK: - Song Recap List

    private var songRecapList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("ROUND RECAP")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(AppColors.primary)
                .tracking(2)

            VStack(spacing: 0) {
                ForEach(Array(answers.enumerated()), id: \.offset) { index, answer in
                    HStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(answer.isCorrect ? AppColors.correct : AppColors.wrong)
                                .frame(width: 22, height: 22)
                            Text(answer.isCorrect ? "✓" : "✕")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white)
                        }

                        Text(answer.question.song.title)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        Spacer()

                        Text(String(format: "FIFA %02d", answer.question.correctYear % 100))
                            .font(.system(size: 11))
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)

                    if index < answers.count - 1 {
                        Rectangle()
                            .fill(AppColors.border)
                            .frame(height: 1)
                    }
                }
            }
            .background(AppColors.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(AppColors.border, lineWidth: 1)
            )
        }
    }

    // MARK: - Mini Stats Row

    private var miniStatsRow: some View {
        HStack(spacing: 0) {
            miniStatColumn(
                value: "\(bestStreak) 🔥",
                label: "best streak",
                valueColor: AppColors.amber
            )

            Divider()
                .frame(width: 1, height: 28)
                .background(AppColors.border)

            miniStatColumn(
                value: "\(avgScore)",
                label: "avg score",
                valueColor: .white
            )

            Divider()
                .frame(width: 1, height: 28)
                .background(AppColors.border)

            miniStatColumn(
                value: "\(answers.count)",
                label: "rounds played",
                valueColor: .white
            )
        }
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .background(AppColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(AppColors.surfaceElevated, lineWidth: 1)
        )
    }

    private func miniStatColumn(value: String, label: String, valueColor: Color) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(valueColor)
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Daily reward banner

    private var dailyPromoUnlockedBanner: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "crown.fill")
                .font(.system(size: 20))
                .foregroundStyle(AppColors.amber)
            VStack(alignment: .leading, spacing: 4) {
                Text("1 day of Premium")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Full catalogue and unlimited rounds for 24 hours.")
                    .font(.system(size: 12))
                    .foregroundStyle(AppColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(AppColors.amber.opacity(0.12))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(AppColors.amber.opacity(0.35), lineWidth: 1)
        )
    }

    // MARK: - Premium Card

    private var premiumCard: some View {
        Button(action: onPremiumTapped) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(
                            LinearGradient(
                                colors: [AppColors.amber, Color(red: 1.0, green: 0.584, blue: 0)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 34, height: 34)
                    Image(systemName: "star.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Go Premium")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("Unlimited rounds · Full catalogue")
                        .font(.system(size: 11))
                        .foregroundStyle(AppColors.textSecondary)
                }

                Spacer()

                Text("$2.99/mo →")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(AppColors.amber)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(AppColors.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(AppColors.border, lineWidth: 1)
            )
        }
    }

    // MARK: - Play Again Button

    private var playAgainButton: some View {
        Button(action: onPlayAgain) {
            Text("Play Again")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(AppColors.primary)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    // MARK: - Share + Home Row

    private var shareHomeRow: some View {
        HStack(spacing: 12) {
            Button(action: onShare) {
                Text("↑ Share")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppColors.primary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(AppColors.primary.opacity(0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(AppColors.primary.opacity(0.25), lineWidth: 1)
                    )
            }

            Button(action: onHome) {
                Text("Home")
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
        }
    }
}
