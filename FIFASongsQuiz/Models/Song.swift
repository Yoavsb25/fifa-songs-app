import Foundation

struct Song: Codable, Identifiable {
    let id: String
    let title: String
    let artist: String
    let fifaYears: [Int]
    let previewURL: String?
    let appleMusicID: String?
    let spotifyID: String?
    let era: Era

    enum Era: String, Codable {
        case early, golden, modern
    }

    enum CodingKeys: String, CodingKey {
        case id, title, artist, era
        case fifaYears = "fifa_years"
        case previewURL = "preview_url"
        case appleMusicID = "apple_music_id"
        case spotifyID = "spotify_id"
    }
}
