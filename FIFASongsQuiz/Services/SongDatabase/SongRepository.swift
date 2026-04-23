import Foundation

@Observable final class SongRepository: SongRepositoryProtocol {
    private(set) var allSongs: [Song] = []

    init() {
        allSongs = Self.load()
    }

    func availableSongs(for entitlement: EntitlementState) -> [Song] {
        let base = entitlement == .premium ? allSongs : allSongs.filter { $0.era == .golden }
        return base.filter { $0.previewURL != nil }
    }

    func randomSong() -> Song? {
        allSongs.filter { $0.previewURL != nil }.randomElement()
    }

    func allPlayableSongs() -> [Song] {
        allSongs.filter { $0.previewURL != nil }
    }

    func songs(withIDs ids: [String]) -> [Song] {
        let lookup = Dictionary(uniqueKeysWithValues: allSongs.map { ($0.id, $0) })
        return ids.compactMap { lookup[$0] }
    }

    func songs(for era: Song.Era) -> [Song] {
        allSongs.filter { $0.era == era && $0.previewURL != nil }
    }

    private static func load() -> [Song] {
        guard let url = Bundle.main.url(forResource: "songs", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            assertionFailure("songs.json missing from bundle — check Resources target membership")
            return []
        }
        guard let songs = try? JSONDecoder().decode([Song].self, from: data) else {
            assertionFailure("Failed to decode songs.json — check JSON schema matches Song model")
            return []
        }
        return songs
    }
}
