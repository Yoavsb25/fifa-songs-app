import SwiftUI

struct OnboardingView: View {
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    heroSection
                    bodySection
                    featureCards
                    ctaSection
                }
            }
        }
    }

    // MARK: - Hero Section

    private var heroSection: some View {
        ZStack {
            LinearGradient(
                stops: [
                    .init(color: Color(red: 0.051, green: 0.188, blue: 0.094), location: 0),
                    .init(color: Color(red: 0.027, green: 0.102, blue: 0.051), location: 0.5),
                    .init(color: AppColors.background, location: 1)
                ],
                startPoint: UnitPoint(x: 0.3, y: 0),
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .top)

            // Concentric circle rings
            ZStack {
                Circle()
                    .stroke(Color(red: 0, green: 0.784, blue: 0.325, opacity: 0.10), lineWidth: 1)
                    .frame(width: 280, height: 280)
                Circle()
                    .stroke(Color(red: 0, green: 0.784, blue: 0.325, opacity: 0.11), lineWidth: 1)
                    .frame(width: 180, height: 180)
                Circle()
                    .stroke(Color(red: 0, green: 0.784, blue: 0.325, opacity: 0.12), lineWidth: 1)
                    .frame(width: 90, height: 90)
            }

            // Diagonal pitch lines (right side)
            GeometryReader { geo in
                HStack(spacing: 0) {
                    Spacer()
                    ZStack {
                        ForEach(0..<3, id: \.self) { i in
                            Rectangle()
                                .fill(Color.white.opacity(0.05))
                                .frame(width: 1, height: geo.size.height)
                                .offset(x: CGFloat(i) * 28)
                        }
                    }
                    .frame(width: 120)
                    .clipped()
                    .transformEffect(.init(a: 1, b: 0, c: -0.45, d: 1, tx: 0, ty: 0))
                }
            }

            // Bottom fade
            VStack {
                Spacer()
                LinearGradient(
                    colors: [.clear, AppColors.background],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 80)
            }

            // Brand lockup
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(
                            LinearGradient(
                                colors: [AppColors.primary, AppColors.primaryDark],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 52, height: 52)
                        .shadow(color: AppColors.primary.opacity(0.30), radius: 12, x: 0, y: 4)

                    Image(systemName: "music.note")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(.white)
                }

                Text("Pitch Star")
                    .font(.system(size: 22, weight: .heavy))
                    .foregroundStyle(.white)

                Text("FIFA SOUNDTRACK QUIZ")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(AppColors.primary)
                    .tracking(2)
            }
            .padding(.top, 80)
            .padding(.bottom, 40)
        }
        .frame(height: 280)
    }

    // MARK: - Body Section

    private var bodySection: some View {
        VStack(spacing: 10) {
            Text("How well do you know\nthe soundtrack?")
                .font(.system(size: 22, weight: .heavy))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineSpacing(22 * 0.25)

            Text("Hear a 30-second clip, guess which FIFA year it's from. Build streaks, score points, relive the nostalgia.")
                .font(.system(size: 13))
                .foregroundStyle(AppColors.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(13 * 0.6)
                .padding(.horizontal, 8)
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, 28)
    }

    // MARK: - Feature Cards

    private var featureCards: some View {
        VStack(spacing: 10) {
            featureCard(
                icon: "music.note",
                iconColor: AppColors.primary,
                title: "30-Second Previews",
                subtitle: "Real clips from every FIFA soundtrack"
            )
            featureCard(
                icon: "flame.fill",
                iconColor: AppColors.amber,
                title: "Streaks & Points",
                subtitle: "Chain correct answers for bonus multipliers"
            )
            featureCard(
                icon: "calendar",
                iconColor: AppColors.primary,
                title: "Daily Challenge",
                subtitle: DailyChallengeCopy.onboardingSubtitle
            )
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 32)
    }

    private func featureCard(icon: String, iconColor: Color, title: String, subtitle: String) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(iconColor.opacity(0.12))
                    .frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(iconColor)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(AppColors.textSecondary)
            }

            Spacer()
        }
        .padding(12)
        .background(AppColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppColors.surfaceElevated, lineWidth: 1)
        )
    }

    // MARK: - CTA Section

    private var ctaSection: some View {
        VStack(spacing: 10) {
            Button {
                hasSeenOnboarding = true
            } label: {
                Text("Let's Play")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(AppColors.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }

            Text("FIFA 06 – 16 · 2,000+ songs")
                .font(.system(size: 11))
                .foregroundStyle(AppColors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 48)
    }
}
