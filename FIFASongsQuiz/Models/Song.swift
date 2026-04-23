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

extension Song {
    var appleMusicURL: URL? {
        guard let id = appleMusicID else { return nil }
        return URL(string: "https://music.apple.com/song/\(id)")
    }
}

extension Song.Era {
    var displayName: String {
        switch self {
        case .early: return "Early Era"
        case .golden: return "Golden Era"
        case .modern: return "Modern Era"
        }
    }

    var yearRange: String {
        switch self {
        case .early: return "FIFA 98–05"
        case .golden: return "FIFA 06–16"
        case .modern: return "FIFA 17–24"
        }
    }
}
