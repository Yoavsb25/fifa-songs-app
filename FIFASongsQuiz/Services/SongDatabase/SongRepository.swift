import Foundation

@Observable final class SongRepository {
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

    private static func load() -> [Song] {
        guard let url = Bundle.main.url(forResource: "songs", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            return []
        }
        return (try? JSONDecoder().decode([Song].self, from: data)) ?? []
    }
}
