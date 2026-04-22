import Foundation

enum DailyChallengeState: Equatable {
    case loading
    case available(DailyChallenge)
    case unavailable
}

@Observable final class DailyChallengeService {

    private(set) var state: DailyChallengeState = .loading

    private let backend: any BackendServiceProtocol
    private let defaults: UserDefaults

    private static let cacheKey = "cachedDailyChallenge"

    init(backend: any BackendServiceProtocol = FirebaseBackendService(),
         defaults: UserDefaults = .standard) {
        self.backend = backend
        self.defaults = defaults
    }

    func fetchTodayChallenge() async {
        let today = Self.todayISO()

        if let cached = loadCached(), cached.date == today {
            state = .available(cached)
            return
        }

        do {
            let challenge = try await backend.fetchDailyChallenge(for: today)
            saveCache(challenge)
            state = .available(challenge)
        } catch {
            if let cached = loadCached() {
                state = .available(cached)
            } else {
                state = .unavailable
            }
        }
    }

    // MARK: - Cache

    private func loadCached() -> DailyChallenge? {
        guard let data = defaults.data(forKey: Self.cacheKey) else { return nil }
        return try? JSONDecoder().decode(DailyChallenge.self, from: data)
    }

    private func saveCache(_ challenge: DailyChallenge) {
        guard let data = try? JSONEncoder().encode(challenge) else { return }
        defaults.set(data, forKey: Self.cacheKey)
    }

    static func todayISO() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter.string(from: Date())
    }
}
