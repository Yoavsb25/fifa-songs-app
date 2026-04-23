import SwiftUI

struct EndOfRoundView: View {
    let score: Int
    let answers: [AnswerResult]
    let mode: QuizMode
    let onShare: () -> Void
    let onPlayAgain: () -> Void
    let onHome: () -> Void

    @State private var displayedScore: Int = 0

    private var correctCount: Int { answers.filter { $0.isCorrect }.count }

    private var isDaily: Bool {
        if case .daily = mode { return true }
        return false
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                VStack(spacing: 8) {
                    Text("\(displayedScore)")
                        .font(.system(size: 64, weight: .bold))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                        .animation(.easeOut(duration: 1.2), value: displayedScore)

                    Text("\(correctCount) out of \(answers.count) correct")
                        .font(.system(size: 15))
                        .foregroundStyle(AppColors.textSecondary)
                }

                Spacer()

                VStack(spacing: 8) {
                    Text("Unlock unlimited rounds")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("Subscribe for full catalogue access")
                        .font(.system(size: 13))
                        .foregroundStyle(AppColors.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(16)
                .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(AppColors.border, lineWidth: 1)
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 16)

                VStack(spacing: 12) {
                    Button(action: onShare) {
                        HStack(spacing: 8) {
                            Image(systemName: "square.and.arrow.up")
                            Text("Share Result")
                        }
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(AppColors.primary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AppColors.primary.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    if !isDaily {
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

                    Button(action: onHome) {
                        Text("Home")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(.clear)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(AppColors.border, lineWidth: 1.5)
                            )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 40)
            }
        }
        .onAppear {
            displayedScore = score
        }
    }
}
