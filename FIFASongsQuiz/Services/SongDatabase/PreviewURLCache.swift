import Foundation

final class PreviewURLCache {
    private let cache = NSCache<NSString, NSURL>()

    init(countLimit: Int = 200) {
        cache.countLimit = countLimit
    }

    func url(for songID: String) -> URL? {
        cache.object(forKey: songID as NSString) as URL?
    }

    func set(_ url: URL, for songID: String) {
        cache.setObject(url as NSURL, forKey: songID as NSString)
    }

    func removeAll() {
        cache.removeAllObjects()
    }
}
