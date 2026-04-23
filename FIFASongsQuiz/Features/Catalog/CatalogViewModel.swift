import Foundation

@Observable @MainActor final class CatalogViewModel {
    var searchText: String = ""
    var showPaywall = false

    func groupedSongs(from repo: any SongRepositoryProtocol,
                      entitlement: EntitlementState) -> [(year: Int, songs: [Song])] {
        let pool: [Song]
        switch entitlement {
        case .premium: pool = repo.allPlayableSongs()
        case .free:    pool = repo.availableSongs(for: .free)
        }

        let filtered = searchText.isEmpty
            ? pool
            : pool.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                $0.artist.localizedCaseInsensitiveContains(searchText)
              }

        let grouped = Dictionary(grouping: filtered) { $0.fifaYears.first ?? 0 }
        return grouped
            .sorted { $0.key > $1.key }
            .map { (year: $0.key, songs: $0.value.sorted { $0.title < $1.title }) }
    }
}
