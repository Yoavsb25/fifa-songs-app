import SwiftUI

struct AudioPlayerControlView: View {
    let audioService: any AudioServiceProtocol
    let onPlayPause: () -> Void

    private var progress: Double {
        min(audioService.currentTime / 30.0, 1.0)
    }

    private var isPlaying: Bool {
        if case .playing = audioService.playbackState { return true }
        return false
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // Background: dark-green radial gradient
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

                // Concentric circle rings
                Circle()
                    .stroke(AppColors.primary.opacity(0.06), lineWidth: 1)
                    .frame(width: 230, height: 230)
                Circle()
                    .stroke(AppColors.primary.opacity(0.08), lineWidth: 1)
                    .frame(width: 170, height: 170)
                Circle()
                    .stroke(AppColors.primary.opacity(0.10), lineWidth: 1)
                    .frame(width: 110, height: 110)
                Circle()
                    .stroke(AppColors.primary.opacity(0.13), lineWidth: 1)
                    .frame(width: 60, height: 60)
            }

            // Main content
            VStack(spacing: 12) {
                Image(systemName: "music.note")
                    .font(.system(size: 60, weight: .medium))
                    .foregroundStyle(AppColors.primary.opacity(0.80))
                    .frame(width: 100, height: 100)

                WaveformView(isPlaying: isPlaying)

                HStack(spacing: 16) {
                    Button(action: onPlayPause) {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [AppColors.surfaceElevated, AppColors.surface],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 56, height: 56)
                                .overlay(
                                    Circle().stroke(AppColors.border, lineWidth: 1)
                                )
                                .shadow(color: Color.black.opacity(0.40), radius: 6, x: 0, y: 2)

                            Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(AppColors.primary)
                        }
                    }
                    .accessibilityLabel(isPlaying ? "Pause preview" : "Play preview")

                    Text("30s preview")
                        .font(.system(size: 11))
                        .foregroundStyle(AppColors.textSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(AppColors.surfaceElevated.opacity(0.70))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(AppColors.border, lineWidth: 1))
                }
                .padding(.bottom, 20)
            }

            // Progress bar pinned to bottom edge
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.black.opacity(0.30))
                        .frame(height: 3)
                    LinearGradient(
                        colors: [AppColors.primary, AppColors.correct],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geo.size.width * progress, height: 3)
                }
            }
            .frame(height: 3)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 240)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppColors.primary.opacity(0.15), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.40), radius: 12, x: 0, y: 4)
    }
}
