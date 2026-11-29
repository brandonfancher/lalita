import LalitaCore
import UIKit

/// A backend that plays inside a view of its own, which has to be on screen.
@MainActor
protocol PlaybackSurfaceProviding: AudioPlayback {
    var surfaceView: UIView { get }
}

/// Chooses where the chant audio comes from.
///
/// A file named `chant` (m4a, mp3, aac, wav or caf) in the app bundle, holding
/// the full Ranjani–Gayatri performance, is played directly, with background
/// audio and lock screen controls. Without one, the app falls back to the
/// YouTube upload, foreground only.
enum ChantAudioSource {
    static let localFileName = "chant"
    static let localFileExtensions = ["m4a", "mp3", "aac", "wav", "caf"]

    struct Resolved {
        let recording: ChantRecording
        let playback: any AudioPlayback
    }

    @MainActor
    static func resolve(bundle: Bundle = .main) -> Resolved {
        let local = localFileExtensions.lazy
            .compactMap { bundle.url(forResource: localFileName, withExtension: $0) }
            .first
        let recording = local.map { ChantRecording.ranjaniGayatri.withMedia(.file($0)) } ?? .ranjaniGayatri
        return Resolved(recording: recording, playback: makePlayback(for: recording.media))
    }

    @MainActor
    static func makePlayback(for media: ChantRecording.Media) -> any AudioPlayback {
        switch media {
        case let .youTube(videoID):
            return YouTubePlayback(videoID: videoID)
        case let .file(url):
            return LocalFilePlayback(url: url)
        }
    }
}
