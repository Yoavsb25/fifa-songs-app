import SwiftUI

struct ShareCardView: View {
    let model: ShareCardModel

    var body: some View {
        ZStack {
            AppColors.background

            VStack(spacing: 0) {
                // Top row
                HStack {
                    Text("Pitch Tunes")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)

                    Spacer()

                    Text(model.isDaily ? "TODAY'S CHALLENGE" : "QUIZ")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(AppColors.textSecondary)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)

                Spacer()

                // Score
                Text("\(model.correctCount) / 10")
                    .font(.system(size: 48, weight: .black))
                    .foregroundStyle(.white)

                Spacer()

                // Stats row
                HStack(spacing: 20) {
                    statItem(icon: "checkmark", value: "\(model.correctCount) correct", color: AppColors.correct)
                    statItem(icon: "xmark", value: "\(model.wrongCount) wrong", color: AppColors.wrong)
                    statItem(icon: "flame.fill", value: "\(model.streakPeak) best streak", color: AppColors.amber)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)

                // Bottom accent bar
                LinearGradient(
                    colors: [AppColors.primary, AppColors.primary.opacity(0.4)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(height: 3)
            }
        }
        .frame(width: 375, height: 200)
    }

    private func statItem(icon: String, value: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 13))
                .foregroundStyle(AppColors.textSecondary)
        }
    }
}
