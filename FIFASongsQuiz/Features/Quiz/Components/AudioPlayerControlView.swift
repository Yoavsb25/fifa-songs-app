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
        VStack(spacing: 16) {
            // Art placeholder with concentric ring motif
            ZStack {
                // Background gradient
                LinearGradient(
                    colors: [
                        Color(red: 0.039, green: 0.165, blue: 0.078),
                        Color(red: 0.020, green: 0.082, blue: 0.031)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                // Radial green glow
                RadialGradient(
                    colors: [AppColors.primary.opacity(0.15), .clear],
                    center: .center,
                    startRadius: 0,
                    endRadius: 100
                )

                // Concentric circles
                Circle()
                    .stroke(AppColors.primary.opacity(0.08), lineWidth: 1)
                    .frame(width: 160, height: 160)
                Circle()
                    .stroke(AppColors.primary.opacity(0.10), lineWidth: 1)
                    .frame(width: 100, height: 100)
                Circle()
                    .stroke(AppColors.primary.opacity(0.12), lineWidth: 1)
                    .frame(width: 50, height: 50)

                // Music note
                Image(systemName: "music.note")
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(AppColors.primary.opacity(0.70))
            }
            .frame(width: 120, height: 120)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: Color.black.opacity(0.60), radius: 12, x: 0, y: 4)

            // Waveform
            WaveformView(isPlaying: isPlaying)

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(AppColors.surfaceElevated)
                        .frame(height: 3)
                    LinearGradient(
                        colors: [AppColors.primary, AppColors.correct],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geo.size.width * progress, height: 3)
                    .clipShape(RoundedRectangle(cornerRadius: 2))
                }
            }
            .frame(height: 3)

            // Play/pause + preview pill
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
                    .background(AppColors.surfaceElevated)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(AppColors.border, lineWidth: 1))
            }
        }
        .padding(16)
        .background(AppColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppColors.surfaceElevated, lineWidth: 1)
        )
    }
}
