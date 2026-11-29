import Foundation

/// What the lock screen and Control Center should show, independent of MediaPlayer.
public struct NowPlayingSnapshot: Equatable, Sendable {
    public var shlokaID: String
    /// The shloka sounding now, e.g. "Shloka 12".
    public var title: String
    public var subtitle: String?
    public var artist: String
    /// The range being chanted, e.g. "Shlokas 1–3 · Lalitā Sahasranāma".
    public var album: String
    /// Position and length within the whole range.
    public var elapsed: TimeInterval
    public var duration: TimeInterval
    public var isPlaying: Bool
    public var rate: Double
    public var canGoBack: Bool
    public var canGoForward: Bool
}

/// The commands the lock screen, Control Center and headphones can send.
public enum MediaCommand: Equatable, Sendable {
    case play
    case pause
    case togglePlayPause
    case nextShloka
    case previousShloka
    /// Seconds into the range.
    case seek(TimeInterval)
    case changeRate(Double)
}
