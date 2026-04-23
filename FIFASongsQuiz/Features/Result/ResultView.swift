import SwiftUI

struct ResultView: View {
    let answer: AnswerResult
    let onNext: () -> Void

    private var correctColor: Color {
        answer.isCorrect ? AppColors.correct : AppColors.wrong
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                AppColors.background.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Push content below the status bar
                    Color.clear.frame(height: geo.safeAreaInsets.top)

                    // Top colour bar
                    LinearGradient(
                        colors: [.clear, correctColor, .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(height: 4)

                    // Verdict banner
                    verdictBanner

                    Spacer()

                    // Album art — full width
                    albumArt
                        .overlay(alignment: .bottom) {
                            // Bottom fade so song details float over it
                            LinearGradient(
                                colors: [.clear, AppColors.background],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .frame(height: 60)
                        }

                    // Song details (overlap art fade)
                    songDetails
                        .padding(.top, -8)

                    Spacer()

                    // Next button
                    Button(action: onNext) {
                        Text("Next →")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(AppColors.primary)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, max(geo.safeAreaInsets.bottom, 16))
                }
            }
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    // MARK: - Verdict Banner

    private var verdictBanner: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(correctColor)
                    .frame(width: 28, height: 28)
                Image(systemName: answer.isCorrect ? "checkmark" : "xmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(answer.isCorrect ? "Correct!" : "Wrong")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(correctColor)

                if answer.isCorrect {
                    Text("+ 100 pts")
                        .font(.system(size: 11))
                        .foregroundStyle(AppColors.textSecondary)
                } else {
                    Text("You guessed FIFA \(answer.selectedYear.fifaYearLabel) · streak broken")
                        .font(.system(size: 11))
                        .foregroundStyle(AppColors.textSecondary)
                }
            }

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(correctColor.opacity(0.10))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(correctColor.opacity(0.20))
                .frame(height: 1)
        }
    }

    // MARK: - Album Art

    private var albumArt: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.039, green: 0.165, blue: 0.078),
                        Color(red: 0.020, green: 0.082, blue: 0.031)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RadialGradient(
                    colors: [AppColors.primary.opacity(0.15), .clear],
                    center: .center,
                    startRadius: 0,
                    endRadius: 120
                )

                // Concentric circle rings
                Circle()
                    .stroke(AppColors.primary.opacity(0.08), lineWidth: 1)
                    .frame(width: 220, height: 220)
                Circle()
                    .stroke(AppColors.primary.opacity(0.10), lineWidth: 1)
                    .frame(width: 140, height: 140)
                Circle()
                    .stroke(AppColors.primary.opacity(0.12), lineWidth: 1)
                    .frame(width: 70, height: 70)

                Image(systemName: "music.note")
                    .font(.system(size: 56, weight: .medium))
                    .foregroundStyle(AppColors.primary.opacity(0.60))
            }
            .frame(width: geo.size.width, height: min(geo.size.width, 200))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 200)
    }

    // MARK: - Song Details

    private var songDetails: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(answer.question.song.title)
                .font(.system(size: 21, weight: .heavy))
                .foregroundStyle(.white)
                .lineLimit(2)
                .lineSpacing(4)

            Text(answer.question.song.artist)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)

            // Year hero — year number first
            HStack(alignment: .lastTextBaseline, spacing: 6) {
                Text("FIFA \(answer.question.correctYear.fifaYearLabel)")
                    .font(.system(size: 42, weight: .heavy))
                    .foregroundStyle(AppColors.amber)
                    .tracking(-1)
            }
            .padding(.top, 14)

            if let url = answer.question.song.appleMusicURL {
                Link(destination: url) {
                    HStack(spacing: 6) {
                        Image(systemName: "apple.logo")
                            .font(.system(size: 14, weight: .medium))
                        Text("Listen on Apple Music")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        LinearGradient(
                            colors: [
                                Color(red: 0.988, green: 0.227, blue: 0.373),
                                Color(red: 0.863, green: 0.149, blue: 0.498)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(Capsule())
                }
                .padding(.top, 12)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }
}
