import Foundation

protocol AudioServiceProtocol: AnyObject {
    var playbackState: AudioPlaybackState { get }
    var currentTime: Double { get }
    func play(url: URL) async
    func pause()
    func stop()
}

enum AudioPlaybackState: Equatable {
    case idle
    case loading
    case playing
    case paused
    case completed
    case error(AudioError)
}

enum AudioError: Error, Equatable {
    case noNetwork
    case urlMissing
    case playbackFailed
    case stallTimeout
}
