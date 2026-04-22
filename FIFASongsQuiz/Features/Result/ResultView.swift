import SwiftUI

struct ResultView: View {
    let answer: AnswerResult
    let onNext: () -> Void

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: 24) {
                // Correct/wrong banner
                Text(answer.isCorrect ? "Correct!" : "Wrong")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(answer.isCorrect ? AppColors.success : AppColors.error)
                    .padding(.top, 32)

                // Enlarged art placeholder
                ZStack {
                    LinearGradient(
                        colors: [
                            Color(red: 0, green: 0.784, blue: 0.325),
                            Color(red: 0, green: 0.478, blue: 0.196)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image(systemName: "music.note")
                        .font(.system(size: 48, weight: .medium))
                        .foregroundStyle(.white)
                }
                .frame(width: 180, height: 180)
                .clipShape(RoundedRectangle(cornerRadius: 16))

                // Song info reveal
                VStack(spacing: 6) {
                    Text(answer.question.song.title)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)

                    Text(answer.question.song.artist)
                        .font(.system(size: 15))
                        .foregroundStyle(AppColors.textSecondary)

                    Text("FIFA \(answer.question.correctYear.fifaYearLabel)")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(AppColors.amber)
                        .padding(.top, 4)
                }
                .padding(.horizontal, 16)

                Spacer()

                // Next button
                Button(action: onNext) {
                    Text("Next →")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AppColors.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}
