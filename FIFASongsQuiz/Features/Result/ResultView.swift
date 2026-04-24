import SwiftUI

struct ResultView: View {
    let answer: AnswerResult
    let safeAreaTop: CGFloat
    let safeAreaBottom: CGFloat
    let onNext: () -> Void

    private var correctColor: Color {
        answer.isCorrect ? AppColors.correct : AppColors.wrong
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                Color.clear.frame(height: safeAreaTop)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        verdictCard
                        albumArtCard
                        songMetadataCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 12)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                bottomActions
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    // MARK: - Verdict

    private var verdictCard: some View {
        HStack(alignment: .center, spacing: 12) {
            RoundedRectangle(cornerRadius: 2)
                .fill(correctColor)
                .frame(width: 4)

            ZStack {
                Circle()
                    .fill(correctColor)
                    .frame(width: 32, height: 32)
                Image(systemName: answer.isCorrect ? "checkmark" : "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(answer.isCorrect ? "Correct!" : "Wrong")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(correctColor)

                if answer.isCorrect {
                    Text("+ \(answer.pointsEarned) pts")
                        .font(.system(size: 12))
                        .foregroundStyle(AppColors.textSecondary)
                } else {
                    Text("You guessed FIFA \(answer.selectedYear.fifaYearLabel) · streak broken")
                        .font(.system(size: 12))
                        .foregroundStyle(AppColors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.leading, 12)
        .padding(.trailing, 14)
        .padding(.vertical, 12)
        .background(AppColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(AppColors.border, lineWidth: 1)
        )
    }

    // MARK: - Album art

    private var albumArtCard: some View {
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
                colors: [AppColors.primary.opacity(0.18), .clear],
                center: .center,
                startRadius: 0,
                endRadius: 140
            )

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
                .font(.system(size: 48, weight: .medium))
                .foregroundStyle(AppColors.primary.opacity(0.60))
        }
        .frame(maxWidth: .infinity)
        .aspectRatio(4 / 3, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppColors.border.opacity(0.6), lineWidth: 1)
        )
    }

    // MARK: - Song metadata

    private var songMetadataCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(answer.question.song.title)
                .font(.system(size: 18, weight: .heavy))
                .foregroundStyle(.white)
                .lineLimit(3)
                .lineSpacing(2)
                .minimumScaleFactor(0.9)

            Text(answer.question.song.artist)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)

            Text("FIFA \(answer.question.correctYear.fifaYearLabel)")
                .font(.system(size: 32, weight: .heavy))
                .foregroundStyle(AppColors.amber)
                .tracking(-1)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(AppColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(AppColors.border, lineWidth: 1)
        )
    }

    // MARK: - Bottom actions

    private var bottomActions: some View {
        VStack(spacing: 10) {
            if let url = answer.question.song.appleMusicURL {
                Link(destination: url) {
                    HStack(spacing: 8) {
                        Image(systemName: "apple.logo")
                            .font(.system(size: 15, weight: .medium))
                        Text("Listen on Apple Music")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 48)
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
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }

            Button(action: onNext) {
                Text("Next →")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 48)
                    .background(AppColors.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, max(safeAreaBottom, 12))
        .background(AppColors.background)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(AppColors.border.opacity(0.45))
                .frame(height: 1)
        }
    }
}
