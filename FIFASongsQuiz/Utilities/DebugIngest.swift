import Foundation
#if canImport(UIKit)
import UIKit
#endif

// #region agent log
enum DebugIngest {
    private static let endpoint = "http://127.0.0.1:7250/ingest/bf9572cd-fc7e-41da-8684-cb042fcbb9a7"
    private static let sessionId = "6c9fc2"

    static func log(
        hypothesisId: String,
        location: String,
        message: String,
        data: [String: Any] = [:],
        runId: String = "pre-fix"
    ) {
        var payload: [String: Any] = [
            "sessionId": sessionId,
            "location": location,
            "message": message,
            "timestamp": Int(Date().timeIntervalSince1970 * 1_000),
            "hypothesisId": hypothesisId,
            "runId": runId
        ]
        if !data.isEmpty {
            payload["data"] = data
        }
        guard JSONSerialization.isValidJSONObject(payload),
              let body = try? JSONSerialization.data(withJSONObject: payload) else { return }
        guard let url = URL(string: endpoint) else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(sessionId, forHTTPHeaderField: "X-Debug-Session-Id")
        req.httpBody = body
        URLSession.shared.dataTask(with: req) { _, _, _ in }.resume()
    }

    #if canImport(UIKit)
    static func uikitKeyWindowTopInset() -> CGFloat? {
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for w in windowScene.windows where w.isKeyWindow {
                return w.safeAreaInsets.top
            }
        }
        return nil
    }
    #endif
}
// #endregion
