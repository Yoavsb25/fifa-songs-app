import Foundation

protocol SongRepositoryProtocol: AnyObject {
    var allSongs: [Song] { get }
    func availableSongs(for entitlement: EntitlementState) -> [Song]
    func randomSong() -> Song?
    func allPlayableSongs() -> [Song]
    func songs(withIDs ids: [String]) -> [Song]
    func songs(for era: Song.Era) -> [Song]
}
