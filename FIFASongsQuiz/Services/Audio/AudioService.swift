import AVFoundation
import CoreMedia
import Foundation

@Observable @MainActor final class AudioService: AudioServiceProtocol {
    private(set) var playbackState: AudioPlaybackState = .idle

    private let player = AVPlayer()
    nonisolated(unsafe) private var timeControlObserver: NSKeyValueObservation?
    nonisolated(unsafe) private var endObserver: NSObjectProtocol?
    nonisolated(unsafe) private var interruptionObserver: NSObjectProtocol?
    nonisolated(unsafe) private var stallTimeout: Task<Void, Never>?
    private(set) var currentTime: Double = 0
    nonisolated(unsafe) private var timeObserver: Any?

    init() {
        configureAudioSession()
        observeInterruptions()
    }

    func play(url: URL) async {
        cleanup()
        playbackState = .loading

        let item = AVPlayerItem(url: url)
        player.replaceCurrentItem(with: item)

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.stallTimeout?.cancel()
                self?.playbackState = .completed
            }
        }

        timeControlObserver = player.observe(\.timeControlStatus, options: [.new]) { [weak self] player, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch player.timeControlStatus {
                case .playing:
                    self.stallTimeout?.cancel()
                    self.playbackState = .playing
                case .paused:
                    if case .loading = self.playbackState { return }
                    self.playbackState = .paused
                case .waitingToPlayAtSpecifiedRate:
                    break
                @unknown default:
                    break
                }
            }
        }

        player.play()

        let interval = CMTime(seconds: 0.1, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            Task { @MainActor [weak self] in
                self?.currentTime = time.seconds
            }
        }

        stallTimeout = Task { [weak self] in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            await MainActor.run { [weak self] in
                guard let self, case .loading = self.playbackState else { return }
                self.playbackState = .error(.stallTimeout)
            }
        }
    }

    func pause() {
        guard case .playing = playbackState else { return }
        player.pause()
        playbackState = .paused
    }

    func stop() {
        cleanup()
        player.replaceCurrentItem(with: nil)
        playbackState = .idle
    }

    private func cleanup() {
        stallTimeout?.cancel()
        stallTimeout = nil
        timeControlObserver?.invalidate()
        timeControlObserver = nil
        if let obs = endObserver {
            NotificationCenter.default.removeObserver(obs)
            endObserver = nil
        }
        if let obs = timeObserver {
            player.removeTimeObserver(obs)
            timeObserver = nil
        }
        currentTime = 0
        player.pause()
    }

    private func configureAudioSession() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    private func observeInterruptions() {
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            Task { @MainActor [weak self] in
                guard let self,
                      let typeValue = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                      let type = AVAudioSession.InterruptionType(rawValue: typeValue),
                      type == .began,
                      case .playing = self.playbackState
                else { return }
                self.playbackState = .paused
            }
        }
    }

    deinit {
        stallTimeout?.cancel()
        timeControlObserver?.invalidate()
        if let obs = endObserver { NotificationCenter.default.removeObserver(obs) }
        if let obs = interruptionObserver { NotificationCenter.default.removeObserver(obs) }
        if let obs = timeObserver { player.removeTimeObserver(obs) }
    }
}
