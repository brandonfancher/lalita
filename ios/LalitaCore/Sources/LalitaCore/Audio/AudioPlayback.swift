import Foundation

/// What a playback backend is allowed and able to do. The practice session and
/// the app's system integrations read these rather than checking concrete types.
public struct AudioCapabilities: OptionSet, Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    /// Keeps playing when the app leaves the foreground or the screen locks.
    public static let backgroundPlayback = AudioCapabilities(rawValue: 1 << 0)
    /// May publish Now Playing info and answer lock screen and headphone controls.
    public static let systemMediaControls = AudioCapabilities(rawValue: 1 << 1)
    /// Honours ``AudioPlayback/setRate(_:)``.
    public static let variableRate = AudioCapabilities(rawValue: 1 << 2)
}

public enum PlaybackStatus: Equatable, Sendable {
    case idle
    case loading
    case paused
    case playing
    case failed(String)
}

public enum PlaybackEvent: Equatable, Sendable {
    case status(PlaybackStatus)
    /// The current position, sent about ten times a second while playing and after each seek.
    case time(TimeInterval)
}

/// One source of chant audio, driven on its own timeline in seconds.
///
/// Backends only play, pause, seek and report; where each shloka begins and
/// ends, looping, and stopping at the end of a range all live in
/// ``PracticeSession``, so a new source only has to implement this.
@MainActor
public protocol AudioPlayback: AnyObject {
    var capabilities: AudioCapabilities { get }
    var status: PlaybackStatus { get }
    var currentTime: TimeInterval { get }
    /// Set by the session that drives this backend.
    var onEvent: (@MainActor (PlaybackEvent) -> Void)? { get set }

    /// Load the media if needed and cue it, paused, at `time`.
    func prepare(cueAt time: TimeInterval)
    func play()
    func pause()
    func seek(to time: TimeInterval)
    func setRate(_ rate: Double)
}
