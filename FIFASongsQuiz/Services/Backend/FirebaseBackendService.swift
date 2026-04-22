import Foundation
import FirebaseFirestore

enum BackendError: Error {
    case notFound
    case networkUnavailable
    case decodingFailed
}

protocol BackendServiceProtocol {
    func fetchDailyChallenge(for date: String) async throws -> DailyChallenge
}

final class FirebaseBackendService: BackendServiceProtocol {

    private var db: Firestore { Firestore.firestore() }

    func fetchDailyChallenge(for date: String) async throws -> DailyChallenge {
        let docRef = db.collection("dailyChallenges").document(date)

        let snapshot: DocumentSnapshot
        do {
            snapshot = try await docRef.getDocument()
        } catch {
            throw BackendError.networkUnavailable
        }

        guard snapshot.exists, let data = snapshot.data() else {
            throw BackendError.notFound
        }

        guard
            let songIDs = data["song_ids"] as? [String],
            let version = data["version"] as? Int
        else {
            throw BackendError.decodingFailed
        }

        return DailyChallenge(date: date, songIDs: songIDs, version: version)
    }
}
