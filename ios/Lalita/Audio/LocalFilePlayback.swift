import AVFoundation
import LalitaCore

/// Plays an audio file the app may play itself, in the background and from
/// the lock screen. The file must be the same performance the module timings
/// were measured against, so a shloka's offsets point at the same place in it.
@MainActor
final class LocalFilePlayback: NSObject, AudioPlayback {
    let capabilities: AudioCapabilities = [.backgroundPlayback, .systemMediaControls, .variableRate]
    private(set) var status: PlaybackStatus = .idle
    private(set) var currentTime: TimeInterval = 0
    var onEvent: (@MainActor (PlaybackEvent) -> Void)?

    private let player: AVPlayer
    private var rate: Float = 1
    private var timeObserver: Any?
    private var controlObservation: NSKeyValueObservation?
    private var itemObservation: NSKeyValueObservation?

    init(url: URL) {
        let item = AVPlayerItem(url: url)
        // Keeps the pitch true at slow practice speeds.
        item.audioTimePitchAlgorithm = .spectral
        player = AVPlayer(playerItem: item)
        super.init()

        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.1, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            MainActor.assumeIsolated { self?.report(time.seconds) }
        }
        controlObservation = player.observe(\.timeControlStatus, options: [.new]) { [weak self] player, _ in
            let control = player.timeControlStatus
            Task { @MainActor in self?.update(control) }
        }
        itemObservation = item.observe(\.status, options: [.new]) { [weak self] item, _ in
            guard item.status == .failed else { return }
            let message = item.error?.localizedDescription ?? "The audio file couldn't be played."
            Task { @MainActor in self?.setStatus(.failed(message)) }
        }
    }

    func prepare(cueAt time: TimeInterval) {
        if status == .idle { setStatus(.paused) }
        seek(to: time)
    }

    func play() {
        player.playImmediately(atRate: rate)
    }

    func pause() {
        player.pause()
    }

    func seek(to time: TimeInterval) {
        currentTime = time
        player.seek(
            to: CMTime(seconds: time, preferredTimescale: 600),
            toleranceBefore: .zero,
            toleranceAfter: .zero
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.report(self.player.currentTime().seconds)
            }
        }
    }

    func setRate(_ newRate: Double) {
        rate = Float(newRate)
        player.defaultRate = rate
        if player.timeControlStatus != .paused { player.rate = rate }
    }

    private func report(_ seconds: Double) {
        guard seconds.isFinite else { return }
        currentTime = seconds
        onEvent?(.time(seconds))
    }

    private func update(_ control: AVPlayer.TimeControlStatus) {
        switch control {
        case .playing: setStatus(.playing)
        case .waitingToPlayAtSpecifiedRate: setStatus(.loading)
        case .paused: setStatus(.paused)
        @unknown default: break
        }
    }

    private func setStatus(_ newStatus: PlaybackStatus) {
        guard newStatus != status else { return }
        status = newStatus
        onEvent?(.status(newStatus))
    }
}
