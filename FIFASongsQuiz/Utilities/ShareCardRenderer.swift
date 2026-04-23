import SwiftUI

@MainActor
enum ShareCardRenderer {

    static func render(
        score: Int,
        answers: [AnswerResult],
        peakStreak: Int,
        mode: QuizMode
    ) -> UIImage? {
        let model = ShareCardModel(
            score: score,
            correctCount: answers.filter(\.isCorrect).count,
            wrongCount: answers.filter { !$0.isCorrect }.count,
            streakPeak: peakStreak,
            isDaily: mode != .random,
            date: {
                if case .daily(let c) = mode { return c.date }
                return nil
            }()
        )
        let renderer = ImageRenderer(content: ShareCardView(model: model))
        let scale = UITraitCollection.current.displayScale
        renderer.scale = scale
        let image = renderer.uiImage
        // #region agent log
        let logPayload_SCR = "{\"sessionId\":\"037b96\",\"hypothesisId\":\"H_B\",\"location\":\"ShareCardRenderer.swift:24\",\"message\":\"render result\",\"data\":{\"imageIsNil\":\(image == nil),\"scale\":\(scale)},\"timestamp\":\(Int(Date().timeIntervalSince1970 * 1000))}\n"
        if let d = logPayload_SCR.data(using: .utf8) {
            let u = URL(fileURLWithPath: "/Users/yoavsborovsky/Documents/GitHub/fifa-songs-app/.cursor/debug-037b96.log")
            if FileManager.default.fileExists(atPath: u.path) { if let fh = try? FileHandle(forWritingTo: u) { fh.seekToEndOfFile(); fh.write(d); try? fh.close() } } else { try? d.write(to: u) }
        }
        // #endregion
        return image
    }
}
