import Foundation
import Observation

/// Chants a range of shlokas on any ``AudioPlayback``.
///
/// The range plays as one continuous stretch of the recording, from the first
/// shloka's start to the last one's end, as the website's chant page does. The
/// session watches the backend's clock to know which shloka is sounding, to
/// loop, and to stop at the end, so backends stay simple and interchangeable.
@MainActor
@Observable
public final class PracticeSession {
    public enum RepeatMode: String, CaseIterable, Sendable {
        /// Play the range once and stop.
        case off
        /// Go back to the first shloka after the last.
        case range
        /// Keep repeating the shloka sounding now.
        case shloka
    }

    public struct Verse: Identifiable, Hashable, Sendable {
        public let shloka: Shloka
        public let segment: AudioSegment?
        public var id: String { shloka.id }
    }

    /// Start this far before a shloka so the attack of its first syllable isn't dropped.
    public static let prerollSec: TimeInterval = 0.2
    /// Stop this far before a boundary, scaled by rate, to absorb backend clock lag
    /// that would otherwise leak the next shloka's first syllable.
    public static let stopLeadSec: TimeInterval = 0.15
    /// After a seek, a backend's clock can lag on the old position for a few hundred ms.
    public static let seekSettleSec: TimeInterval = 0.75
    /// "Previous" restarts the current shloka when it has been playing longer than this.
    public static let restartThresholdSec: TimeInterval = 2
    public static let rates: [Double] = [0.5, 0.75, 1]

    public private(set) var range: PracticeRange?
    public private(set) var verses: [Verse] = []
    public private(set) var currentIndex = 0
    /// Position on the backend's timeline.
    public private(set) var time: TimeInterval = 0
    public private(set) var backendStatus: PlaybackStatus = .idle
    /// Whether the session means to be playing; the backend may still be loading.
    public private(set) var isPlaying = false
    public private(set) var rate: Double = 1
    public var repeatMode: RepeatMode = .range {
        didSet { publishNowPlaying() }
    }

    public let recording: ChantRecording
    @ObservationIgnored public let playback: any AudioPlayback
    @ObservationIgnored private let timeline: any ChantTimeline
    @ObservationIgnored private let clock: () -> TimeInterval
    @ObservationIgnored private var settleUntil: TimeInterval = 0
    @ObservationIgnored private var seekTarget: TimeInterval?
    @ObservationIgnored private var resumeAfterInterruption = false

    /// Called whenever what the lock screen shows should change; nil clears it.
    @ObservationIgnored public var onNowPlayingChange: (@MainActor (NowPlayingSnapshot?) -> Void)?

    public init(
        playback: any AudioPlayback,
        recording: ChantRecording = .ranjaniGayatri,
        timeline: any ChantTimeline = ModuleChantTimeline(),
        clock: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }
    ) {
        self.playback = playback
        self.recording = recording
        self.timeline = timeline
        self.clock = clock
        playback.onEvent = { [weak self] event in self?.handle(event) }
    }

    // MARK: - Derived state

    /// The whole range on the backend's timeline.
    public var span: AudioSegment? {
        let segments = verses.compactMap(\.segment)
        guard let first = segments.first, let last = segments.last else { return nil }
        return AudioSegment(start: first.start, end: last.end)
    }

    public var duration: TimeInterval { span?.duration ?? 0 }

    /// Seconds into the range; the preroll before the first shloka doesn't count.
    public var elapsed: TimeInterval {
        guard let span else { return 0 }
        return min(span.duration, max(0, time - span.start))
    }

    public var currentVerse: Verse? {
        verses.indices.contains(currentIndex) ? verses[currentIndex] : nil
    }

    public var isLoading: Bool { isPlaying && backendStatus == .loading }

    public var failureMessage: String? {
        if case let .failed(message) = backendStatus { return message }
        return nil
    }

    public var nowPlaying: NowPlayingSnapshot? {
        guard let range, let verse = currentVerse, let span else { return nil }
        return NowPlayingSnapshot(
            shlokaID: verse.id,
            title: verse.shloka.title,
            subtitle: verse.shloka.subtitle,
            artist: recording.performers,
            album: "\(range.label) · Lalitā Sahasranāma",
            elapsed: elapsed,
            duration: span.duration,
            isPlaying: isPlaying,
            rate: isPlaying ? rate : 0,
            canGoBack: true,
            canGoForward: currentIndex < verses.count - 1 || repeatMode == .range
        )
    }

    // MARK: - Loading

    /// Replaces the range, paused and cued at its first shloka.
    public func load(_ shlokas: [Shloka], range: PracticeRange) {
        if isPlaying {
            isPlaying = false
            playback.pause()
        }
        self.range = range
        verses = shlokas.map { Verse(shloka: $0, segment: timeline.segment(for: $0)) }
        currentIndex = 0
        if let first = verses.first?.segment {
            let cue = cueTime(first)
            time = cue
            markSeek(to: cue)
            playback.prepare(cueAt: cue)
        }
        publishNowPlaying()
    }

    // MARK: - Transport

    public func play() {
        guard let span, let verse = currentVerse, let segment = verse.segment else { return }
        let lead = Self.stopLeadSec * rate
        if repeatMode == .shloka, !segment.contains(time + Self.prerollSec) {
            seekBackend(to: cueTime(segment))
        } else if time < span.start - Self.prerollSec - 0.5 || time >= span.end - lead {
            currentIndex = 0
            if let first = verses.first?.segment { seekBackend(to: cueTime(first)) }
        }
        isPlaying = true
        playback.setRate(rate)
        playback.play()
        publishNowPlaying()
    }

    public func pause() {
        isPlaying = false
        playback.pause()
        publishNowPlaying()
    }

    public func togglePlayPause() {
        isPlaying ? pause() : play()
    }

    /// Back to the first shloka of the range.
    public func restart() {
        jump(to: 0)
    }

    public func next() {
        if currentIndex + 1 < verses.count {
            jump(to: currentIndex + 1)
        } else if repeatMode == .range {
            jump(to: 0)
        }
    }

    /// Restarts the current shloka, or goes to the one before when it has only just begun.
    public func previous() {
        guard let segment = currentVerse?.segment else { return }
        let intoVerse = time - segment.start
        if currentIndex == 0 || intoVerse > Self.restartThresholdSec {
            jump(to: currentIndex)
        } else {
            jump(to: currentIndex - 1)
        }
    }

    /// Moves to a shloka in the range, keeping on playing if it was.
    public func jump(to index: Int) {
        guard verses.indices.contains(index), let segment = verses[index].segment else { return }
        currentIndex = index
        seekBackend(to: cueTime(segment))
        publishNowPlaying()
    }

    /// Seeks to a point given in seconds into the range.
    public func seek(toElapsed seconds: TimeInterval) {
        guard let span else { return }
        let target = min(max(span.start + seconds, span.start), max(span.start, span.end - 0.05))
        currentIndex = index(at: target)
        seekBackend(to: target)
        publishNowPlaying()
    }

    public func setRate(_ newRate: Double) {
        rate = newRate
        playback.setRate(newRate)
        publishNowPlaying()
    }

    /// Answers a command from the lock screen, Control Center or headphones.
    @discardableResult
    public func perform(_ command: MediaCommand) -> Bool {
        guard !verses.isEmpty else { return false }
        switch command {
        case .play: play()
        case .pause: pause()
        case .togglePlayPause: togglePlayPause()
        case .nextShloka: next()
        case .previousShloka: previous()
        case let .seek(seconds): seek(toElapsed: seconds)
        case let .changeRate(newRate): setRate(newRate)
        }
        return true
    }

    // MARK: - App lifecycle and the audio session

    /// Backends that may not play in the background, like YouTube's embed, stop here.
    public func sceneDidEnterBackground() {
        if isPlaying, !playback.capabilities.contains(.backgroundPlayback) {
            pause()
        }
    }

    public func interruptionBegan() {
        resumeAfterInterruption = isPlaying
        if isPlaying { pause() }
    }

    public func interruptionEnded(shouldResume: Bool) {
        if shouldResume, resumeAfterInterruption { play() }
        resumeAfterInterruption = false
    }

    /// Headphones unplugged or a Bluetooth route lost: pause, as Apple's own apps do.
    public func audioRouteLost() {
        if isPlaying { pause() }
    }

    // MARK: - Backend events

    private func handle(_ event: PlaybackEvent) {
        switch event {
        case let .status(status):
            handleStatus(status)
        case let .time(newTime):
            handleTime(newTime)
        }
    }

    private func handleStatus(_ status: PlaybackStatus) {
        backendStatus = status
        let settled = clock() >= settleUntil
        switch status {
        case .paused where isPlaying && settled:
            // Paused from outside the session, e.g. by the system or the player's own UI.
            isPlaying = false
        case .playing where !isPlaying && settled:
            isPlaying = true
        case .failed:
            isPlaying = false
        default:
            break
        }
        publishNowPlaying()
    }

    private func handleTime(_ newTime: TimeInterval) {
        let settling = clock() < settleUntil
        if settling, let target = seekTarget, abs(newTime - target) > 1 {
            return
        }
        if !settling { seekTarget = nil }
        time = newTime

        guard isPlaying, let span else { return }
        let lead = Self.stopLeadSec * rate

        if repeatMode == .shloka {
            if let segment = currentVerse?.segment, newTime >= segment.end - lead, !settling {
                seekBackend(to: cueTime(segment))
            }
            return
        }

        let index = index(at: newTime)
        if index != currentIndex {
            currentIndex = index
            publishNowPlaying()
        }

        guard newTime >= span.end - lead, !settling else { return }
        if repeatMode == .range, let first = verses.first?.segment {
            currentIndex = 0
            seekBackend(to: cueTime(first))
        } else {
            // Pin to the boundary so a lagging clock can't roll on into the next shloka.
            isPlaying = false
            playback.pause()
            seekBackend(to: span.end)
            currentIndex = verses.count - 1
        }
        publishNowPlaying()
    }

    // MARK: - Helpers

    private func cueTime(_ segment: AudioSegment) -> TimeInterval {
        max(0, segment.start - Self.prerollSec)
    }

    /// The shloka sounding at `time`, counting its preroll as part of it.
    private func index(at time: TimeInterval) -> Int {
        var found = 0
        for (i, verse) in verses.enumerated() {
            if let segment = verse.segment, time + Self.prerollSec + 0.05 >= segment.start {
                found = i
            }
        }
        return found
    }

    private func seekBackend(to target: TimeInterval) {
        time = target
        markSeek(to: target)
        playback.seek(to: target)
    }

    private func markSeek(to target: TimeInterval) {
        seekTarget = target
        settleUntil = clock() + Self.seekSettleSec
    }

    private func publishNowPlaying() {
        onNowPlayingChange?(nowPlaying)
    }
}
