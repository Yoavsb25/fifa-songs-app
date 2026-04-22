import SwiftUI

struct AudioPlayerControlView: View {
    let audioService: AudioService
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
            // Art placeholder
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
                    .font(.system(size: 36, weight: .medium))
                    .foregroundStyle(.white)
            }
            .frame(width: 140, height: 140)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            // Waveform
            WaveformView(isPlaying: isPlaying)

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(AppColors.border)
                        .frame(height: 3)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(AppColors.primary)
                        .frame(width: geo.size.width * progress, height: 3)
                }
            }
            .frame(height: 3)

            // Controls row
            HStack(spacing: 16) {
                // Play/pause button
                Button(action: onPlayPause) {
                    ZStack {
                        Circle()
                            .fill(AppColors.surfaceElevated)
                            .frame(width: 64, height: 64)
                        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(AppColors.primary)
                    }
                }
                .accessibilityLabel(isPlaying ? "Pause preview" : "Play preview")

                // "30s preview" pill
                Text("30s preview")
                    .font(.system(size: 13))
                    .foregroundStyle(AppColors.textSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(AppColors.surface, in: Capsule())
            }
        }
    }
}
