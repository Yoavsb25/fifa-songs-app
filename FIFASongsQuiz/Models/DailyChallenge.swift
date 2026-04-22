import Foundation

struct DailyChallenge: Codable, Equatable {
    let date: String      // "2026-04-22"
    let songIDs: [String] // exactly 10
    let version: Int

    enum CodingKeys: String, CodingKey {
        case date, version
        case songIDs = "song_ids"
    }
}
