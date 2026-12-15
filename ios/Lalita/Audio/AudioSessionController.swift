import AVFoundation
import LalitaCore

/// Owns the app's `AVAudioSession`: the playback category (which, with the
/// `audio` background mode, lets a capable backend keep going on the lock
/// screen), activation, and the interruptions and route changes the session
/// has to answer.
@MainActor
final class AudioSessionController {
    private let session: PracticeSession
    private var isActive = false
    private var observers: [NSObjectProtocol] = []

    init(session: PracticeSession) {
        self.session = session
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        } catch {
            print("Audio session category failed: \(error)")
        }
        observe()
    }

    /// Activates the session the first time anything plays.
    func playbackChanged(isPlaying: Bool) {
        guard isPlaying, !isActive else { return }
        do {
            try AVAudioSession.sharedInstance().setActive(true)
            isActive = true
        } catch {
            print("Audio session activation failed: \(error)")
        }
    }

    private func observe() {
        let center = NotificationCenter.default
        let audioSession = AVAudioSession.sharedInstance()

        observers.append(center.addObserver(
            forName: AVAudioSession.interruptionNotification, object: audioSession, queue: .main
        ) { [weak self] note in
            let info = note.userInfo ?? [:]
            let type = (info[AVAudioSessionInterruptionTypeKey] as? UInt).flatMap { AVAudioSession.InterruptionType(rawValue: $0) }
            let options = AVAudioSession.InterruptionOptions(rawValue: info[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0)
            MainActor.assumeIsolated {
                switch type {
                case .began:
                    self?.isActive = false
                    self?.session.interruptionBegan()
                case .ended:
                    self?.session.interruptionEnded(shouldResume: options.contains(.shouldResume))
                default:
                    break
                }
            }
        })

        observers.append(center.addObserver(
            forName: AVAudioSession.routeChangeNotification, object: audioSession, queue: .main
        ) { [weak self] note in
            let raw = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt ?? 0
            guard AVAudioSession.RouteChangeReason(rawValue: raw) == .oldDeviceUnavailable else { return }
            MainActor.assumeIsolated { self?.session.audioRouteLost() }
        })
    }
}
