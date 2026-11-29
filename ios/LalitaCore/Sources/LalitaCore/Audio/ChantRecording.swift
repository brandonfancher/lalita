import Foundation

/// A performance of the stotra, and where its audio comes from.
public struct ChantRecording: Hashable, Sendable {
    public enum Media: Hashable, Sendable {
        /// Played through YouTube's embedded player, in the foreground only.
        case youTube(videoID: String)
        /// A local or streamable file the app may play itself.
        case file(URL)
    }

    public var title: String
    public var performers: String
    public var media: Media

    public init(title: String, performers: String, media: Media) {
        self.title = title
        self.performers = performers
        self.media = media
    }

    /// The recording the site's timings were measured against (`data/chant/timings.json`).
    public static let ranjaniGayatri = ChantRecording(
        title: "Lalita Sahasranamam",
        performers: "Ranjani – Gayatri",
        media: .youTube(videoID: "zgG-gjioU1g")
    )

    /// The same performance from another source, which keeps its timings valid.
    public func withMedia(_ media: Media) -> ChantRecording {
        ChantRecording(title: title, performers: performers, media: media)
    }

    /// A link to the performance on YouTube, starting at `second`, for attribution.
    public func watchURL(at second: Double = 0) -> URL? {
        guard case let .youTube(videoID) = media else { return nil }
        return URL(string: "https://youtu.be/\(videoID)?t=\(Int(second))")
    }
}

/// A stretch of a recording, in seconds of that recording's own clock.
public struct AudioSegment: Hashable, Sendable {
    public var start: TimeInterval
    public var end: TimeInterval

    public init(start: TimeInterval, end: TimeInterval) {
        self.start = start
        self.end = end
    }

    public var duration: TimeInterval { max(0, end - start) }

    public func contains(_ time: TimeInterval) -> Bool { time >= start && time < end }
}

/// Where each shloka sits on the timeline an ``AudioPlayback`` plays.
public protocol ChantTimeline: Sendable {
    func segment(for shloka: Shloka) -> AudioSegment?
}

/// The offsets published in each module's `chant` field. They were measured
/// against the Ranjani–Gayatri recording, so they hold for any copy of it:
/// the YouTube upload, or a full-length local file of the same performance.
public struct ModuleChantTimeline: ChantTimeline {
    public init() {}

    public func segment(for shloka: Shloka) -> AudioSegment? {
        shloka.chant.map { AudioSegment(start: $0.startSec, end: $0.endSec) }
    }
}
