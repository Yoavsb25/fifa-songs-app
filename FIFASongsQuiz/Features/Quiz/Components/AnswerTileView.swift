import SwiftUI
import UIKit

enum TileDisplayState: Equatable {
    case idle, locked, correct, wrong
}

struct AnswerTileView: View {
    let year: Int
    let correctYear: Int
    let selectedYear: Int?
    let isAnswerRevealed: Bool
    let index: Int
    let onTap: () -> Void

    private var displayState: TileDisplayState {
        guard let selected = selectedYear else { return .idle }
        if year != selected { return .locked }
        guard isAnswerRevealed else { return .idle }
        return year == correctYear ? .correct : .wrong
    }

    var body: some View {
        Button(action: triggerTap) {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(backgroundColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(borderColor, lineWidth: 1.5)
                    )
                HStack(spacing: 8) {
                    VStack(spacing: 1) {
                        Text("FIFA")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(labelColor)
                            .tracking(1)
                        Text(year.fifaYearLabel)
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    if let icon = stateIcon {
                        Image(systemName: icon)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                }
            }
            .frame(minHeight: 72)
        }
        .buttonStyle(TileButtonStyle())
        .opacity(displayState == .locked ? 0.5 : 1.0)
        .allowsHitTesting(selectedYear == nil)
        .animation(.easeOut(duration: 0.2), value: displayState)
        .accessibilityLabel("FIFA \(year.fifaYearLabel), option \(index + 1) of 4")
    }

    private func triggerTap() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        onTap()
    }

    private var backgroundColor: Color {
        switch displayState {
        case .idle, .locked: return AppColors.surface
        case .correct: return AppColors.success
        case .wrong: return AppColors.error
        }
    }

    private var borderColor: Color {
        switch displayState {
        case .idle, .locked: return AppColors.border
        case .correct: return AppColors.success
        case .wrong: return AppColors.error
        }
    }

    private var labelColor: Color {
        switch displayState {
        case .idle, .locked: return AppColors.textSecondary
        case .correct, .wrong: return .white.opacity(0.8)
        }
    }

    private var stateIcon: String? {
        switch displayState {
        case .idle, .locked: return nil
        case .correct: return "checkmark"
        case .wrong: return "xmark"
        }
    }
}

private struct TileButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
            .animation(.spring(duration: 0.15), value: configuration.isPressed)
    }
}
