import SwiftUI

enum AppColors {
    static let background      = Color(red: 0.039, green: 0.039, blue: 0.039)   // #0A0A0A
    static let surface         = Color(red: 0.110, green: 0.110, blue: 0.118)   // #1C1C1E
    static let surfaceElevated = Color(red: 0.173, green: 0.173, blue: 0.180)   // #2C2C2E
    static let border          = Color(red: 0.227, green: 0.227, blue: 0.235)   // #3A3A3C
    static let primary         = Color(red: 0, green: 0.784, blue: 0.325)       // #00C853
    static let primaryPressed  = Color(red: 0, green: 0.639, blue: 0.267)       // #00A344
    static let success         = Color(red: 0.188, green: 0.820, blue: 0.345)   // #30D158
    static let error           = Color(red: 1.0, green: 0.271, blue: 0.227)     // #FF453A
    static let amber           = Color(red: 1.0, green: 0.722, blue: 0)         // #FFB800
    static let textSecondary   = Color(red: 0.557, green: 0.557, blue: 0.576)   // #8E8E93
}

extension Int {
    /// Formats a FIFA game year as its short display label, e.g. 2007 → "07", 1998 → "98".
    var fifaYearLabel: String { String(format: "%02d", self % 100) }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        guard index >= 0, index < count else { return nil }
        return self[index]
    }
}
