import Foundation
import Testing
@testable import LalitaCore

@MainActor
final class FakePlayback: AudioPlayback {
    enum Call: Equatable {
        case prepare(TimeInterval)
        case play
        case pause
        case seek(TimeInterval)
        case rate(Double)
    }

    var capabilities: AudioCapabilities
    var status: PlaybackStatus = .idle
    var currentTime: TimeInterval = 0
    var onEvent: (@MainActor (PlaybackEvent) -> Void)?
    var calls: [Call] = []

    init(capabilities: AudioCapabilities = []) {
        self.capabilities = capabilities
    }

    func prepare(cueAt time: TimeInterval) { calls.append(.prepare(time)) }
    func play() { calls.append(.play) }
    func pause() { calls.append(.pause) }
    func seek(to time: TimeInterval) { calls.append(.seek(time)) }
    func setRate(_ rate: Double) { calls.append(.rate(rate)) }

    func emit(_ event: PlaybackEvent) { onEvent?(event) }
}

/// A session over three back-to-back shlokas, 10–20, 20–30 and 30–40 s, with a clock the test moves.
@MainActor
final class Harness {
    let playback: FakePlayback
    let session: PracticeSession

    init(capabilities: AudioCapabilities = []) {
        let playback = FakePlayback(capabilities: capabilities)
        let clock = Clock()
        self.playback = playback
        self.clockBox = clock
        session = PracticeSession(playback: playback, clock: { clock.now })

        let shlokas = (1...3).map { n in
            Shloka(
                id: PracticeRange.id(for: n), kind: .shloka, number: n, title: "Shloka \(n)",
                subtitle: nil, namaRange: nil,
                chant: ChantTiming(startSec: Double(n) * 10, endSec: Double(n + 1) * 10),
                lines: [], namas: [], commentary: nil
            )
        }
        session.load(shlokas, range: PracticeRange(1, 3))
    }

    private final class Clock {
        var now: TimeInterval = 0
    }

    private let clockBox: Clock

    /// Lets the post-seek settle window pass.
    func advance(_ seconds: TimeInterval = 1) {
        clockBox.now += seconds
    }

    /// Lets the post-seek settle window pass, then reports a position.
    func tick(_ time: TimeInterval) {
        advance()
        playback.emit(.time(time))
    }
}

@MainActor
@Suite struct PracticeSessionTests {
    @Test func loadCuesTheFirstShlokaWithPreroll() {
        let h = Harness()
        #expect(h.playback.calls == [.prepare(9.8)])
        #expect(h.session.span == AudioSegment(start: 10, end: 40))
        #expect(h.session.duration == 30)
        #expect(h.session.currentIndex == 0)
        #expect(!h.session.isPlaying)
    }

    @Test func followsTheShlokaSoundingNow() {
        let h = Harness()
        h.session.play()
        h.tick(15)
        #expect(h.session.currentIndex == 0)
        h.tick(19.9)
        #expect(h.session.currentIndex == 1, "the preroll before a shloka belongs to it")
        h.tick(35)
        #expect(h.session.currentIndex == 2)
        #expect(h.session.elapsed == 25)
    }

    @Test func stopsAtTheEndWhenNotRepeating() {
        let h = Harness()
        h.session.repeatMode = .off
        h.session.play()
        h.playback.calls.removeAll()
        h.tick(39.9)
        #expect(!h.session.isPlaying)
        #expect(h.playback.calls == [.pause, .seek(40)])
    }

    @Test func loopsTheRange() {
        let h = Harness()
        h.session.repeatMode = .range
        h.session.play()
        h.playback.calls.removeAll()
        h.tick(39.9)
        #expect(h.session.isPlaying)
        #expect(h.session.currentIndex == 0)
        #expect(h.playback.calls == [.seek(9.8)])
    }

    @Test func repeatsOneShloka() {
        let h = Harness()
        h.session.repeatMode = .shloka
        h.session.jump(to: 1)
        h.session.play()
        h.playback.calls.removeAll()
        h.tick(25)
        h.tick(29.9)
        #expect(h.session.currentIndex == 1)
        #expect(h.playback.calls == [.seek(19.8)])
    }

    @Test func ignoresAStaleClockRightAfterASeek() {
        let h = Harness()
        h.session.play()
        h.tick(39)
        h.session.jump(to: 0)
        h.playback.emit(.time(39.9))
        #expect(h.session.currentIndex == 0, "a lagging clock must not undo the jump")
        #expect(h.session.time == 9.8)
    }

    @Test func playingFromTheEndStartsOver() {
        let h = Harness()
        h.session.repeatMode = .off
        h.session.play()
        h.tick(39.9)
        h.playback.calls.removeAll()
        h.session.play()
        #expect(h.playback.calls == [.seek(9.8), .rate(1), .play])
    }

    @Test func nextAndPrevious() {
        let h = Harness()
        h.session.next()
        #expect(h.session.currentIndex == 1)
        h.session.next()
        h.session.next()
        #expect(h.session.currentIndex == 0, "wraps when repeating the range")

        h.session.jump(to: 2)
        h.session.previous()
        #expect(h.session.currentIndex == 1, "just begun, so goes back a shloka")

        h.session.play()
        h.tick(25)
        h.playback.calls.removeAll()
        h.session.previous()
        #expect(h.session.currentIndex == 1, "well under way, so restarts it")
        #expect(h.playback.calls == [.seek(19.8)])
    }

    @Test func mediaCommands() {
        let h = Harness()
        #expect(h.session.perform(.togglePlayPause))
        #expect(h.session.isPlaying)
        h.session.perform(.seek(12))
        #expect(h.session.time == 22)
        #expect(h.session.currentIndex == 1)
        h.session.perform(.changeRate(0.5))
        #expect(h.session.rate == 0.5)
        h.session.perform(.pause)
        #expect(!h.session.isPlaying)
    }

    @Test func backgroundPausesOnlyBackendsThatMayNotPlayThere() {
        let youTubeLike = Harness(capabilities: [])
        youTubeLike.session.play()
        youTubeLike.session.sceneDidEnterBackground()
        #expect(!youTubeLike.session.isPlaying)

        let fileLike = Harness(capabilities: [.backgroundPlayback, .systemMediaControls])
        fileLike.session.play()
        fileLike.session.sceneDidEnterBackground()
        #expect(fileLike.session.isPlaying)
    }

    @Test func interruptionResumesOnlyIfItWasPlaying() {
        let h = Harness()
        h.session.play()
        h.session.interruptionBegan()
        #expect(!h.session.isPlaying)
        h.session.interruptionEnded(shouldResume: true)
        #expect(h.session.isPlaying)

        h.session.pause()
        h.session.interruptionBegan()
        h.session.interruptionEnded(shouldResume: true)
        #expect(!h.session.isPlaying)
    }

    @Test func aPauseFromOutsideIsAdopted() {
        let h = Harness()
        h.session.play()
        h.advance()
        h.playback.emit(.status(.paused))
        #expect(!h.session.isPlaying)
    }

    @Test func nowPlayingDescribesTheRange() throws {
        let h = Harness()
        var published: [NowPlayingSnapshot?] = []
        h.session.onNowPlayingChange = { published.append($0) }
        h.session.play()
        h.tick(22)
        let snapshot = try #require(published.last ?? nil)
        #expect(snapshot.title == "Shloka 2")
        #expect(snapshot.artist == "Ranjani – Gayatri")
        #expect(snapshot.album == "Shlokas 1–3 · Lalitā Sahasranāma")
        #expect(snapshot.duration == 30)
        #expect(snapshot.elapsed == 12)
        #expect(snapshot.rate == 1)
    }
}
