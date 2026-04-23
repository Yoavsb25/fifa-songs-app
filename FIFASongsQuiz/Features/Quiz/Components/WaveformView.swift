import SwiftUI

struct WaveformView: View {
    let isPlaying: Bool

    private let peakHeights: [CGFloat] = [
        0.65, 0.90, 0.40, 0.80, 0.55, 1.00,
        0.35, 0.85, 0.50, 0.75, 0.45, 0.90,
        0.60, 0.70, 0.42, 0.78
    ]
    @State private var active = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .center, spacing: 2.5) {
            ForEach(0..<16, id: \.self) { i in
                Capsule()
                    .fill(AppColors.primary.opacity(i.isMultiple(of: 2) ? 1.0 : 0.65))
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
        let minH: CGFloat = 10
        let maxH: CGFloat = 40
        return active ? minH + peakHeights[index] * (maxH - minH) : minH + 4
    }

    private func barAnimation(for index: Int) -> Animation {
        guard active else { return .easeOut(duration: 0.2) }
        return .easeInOut(duration: 0.35 + Double(index % 4) * 0.07)
            .repeatForever(autoreverses: true)
            .delay(Double(index) * 0.04)
    }
}
