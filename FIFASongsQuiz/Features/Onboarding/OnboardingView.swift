import SwiftUI

struct OnboardingView: View {
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                // App icon placeholder
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [AppColors.primary, AppColors.primary.opacity(0.6)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 80, height: 80)

                    Image(systemName: "music.note")
                        .font(.system(size: 36, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .padding(.bottom, 32)

                // Headline
                Text("How well do you know\nthe FIFA soundtrack?")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 12)

                // Subheadline
                Text("Hear a 30-second clip, guess which FIFA year it's from. Build streaks, score points.")
                    .font(.system(size: 15))
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 40)

                // Feature rows
                VStack(spacing: 20) {
                    featureRow(icon: "music.note", label: "30-second previews")
                    featureRow(icon: "trophy.fill", label: "Score & streaks")
                    featureRow(icon: "calendar", label: "Daily Challenge")
                }
                .padding(.horizontal, 24)

                Spacer()

                // CTA button
                Button {
                    hasSeenOnboarding = true
                } label: {
                    Text("Let's Play")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AppColors.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 48)
            }
        }
    }

    private func featureRow(icon: String, label: String) -> some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(AppColors.primary)
                .frame(width: 28)

            Text(label)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.white)

            Spacer()
        }
    }
}
