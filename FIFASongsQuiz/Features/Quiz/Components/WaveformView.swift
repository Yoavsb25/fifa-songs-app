import SwiftUI

struct WaveformView: View {
    let isPlaying: Bool

    private let peakHeights: [CGFloat] = [0.6, 0.9, 0.4, 0.75, 0.55, 1.0,
                                           0.35, 0.8, 0.5, 0.7, 0.45, 0.85]
    @State private var active = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .center, spacing: 3) {
            ForEach(0..<12, id: \.self) { i in
                Capsule()
                    .fill(AppColors.primary)
                    .frame(width: 4, height: barHeight(for: i))
                    .animation(barAnimation(for: i), value: active)
            }
        }
        .frame(height: 48)
        .accessibilityHidden(true)
        .onChange(of: isPlaying, initial: true) { _, playing in
            active = playing && !reduceMotion
        }
    }

    private func barHeight(for index: Int) -> CGFloat {
        active ? peakHeights[index] * 48 : 20
    }

    private func barAnimation(for index: Int) -> Animation {
        guard active else { return .easeOut(duration: 0.2) }
        return .easeInOut(duration: 0.35 + Double(index % 4) * 0.07)
            .repeatForever(autoreverses: true)
            .delay(Double(index) * 0.04)
    }
}
