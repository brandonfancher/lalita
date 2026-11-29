import LalitaCore
import MediaPlayer
import UIKit

/// Publishes the session to the lock screen and Control Center, and routes
/// their commands back to it, whenever the backend allows system media
/// controls. With a backend that doesn't, such as YouTube's, it stays silent.
@MainActor
final class NowPlayingController {
    private let session: PracticeSession
    private let artwork: any ShlokaArtworkProvider
    private let isEnabled: Bool
    private var artworkCache: (id: String, artwork: MPMediaItemArtwork?)?
    private var commandTargets: [Any] = []

    init(session: PracticeSession, artwork: any ShlokaArtworkProvider) {
        self.session = session
        self.artwork = artwork
        isEnabled = session.playback.capabilities.contains(.systemMediaControls)
        configureCommands()
    }

    func update(_ snapshot: NowPlayingSnapshot?) {
        let center = MPNowPlayingInfoCenter.default()
        guard isEnabled, let snapshot else {
            center.nowPlayingInfo = nil
            return
        }

        var info: [String: Any] = [
            MPMediaItemPropertyTitle: snapshot.title,
            MPMediaItemPropertyArtist: snapshot.artist,
            MPMediaItemPropertyAlbumTitle: snapshot.album,
            MPMediaItemPropertyPlaybackDuration: snapshot.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: snapshot.elapsed,
            MPNowPlayingInfoPropertyPlaybackRate: snapshot.rate,
            MPNowPlayingInfoPropertyDefaultPlaybackRate: 1.0,
            MPNowPlayingInfoPropertyMediaType: MPNowPlayingInfoMediaType.audio.rawValue,
        ]
        if let art = mediaArtwork(for: snapshot.shlokaID) {
            info[MPMediaItemPropertyArtwork] = art
        }
        center.nowPlayingInfo = info
        MPRemoteCommandCenter.shared().nextTrackCommand.isEnabled = snapshot.canGoForward
    }

    private func configureCommands() {
        let center = MPRemoteCommandCenter.shared()
        let commands: [(MPRemoteCommand, (MPRemoteCommandEvent) -> MediaCommand?)] = [
            (center.playCommand, { _ in .play }),
            (center.pauseCommand, { _ in .pause }),
            (center.togglePlayPauseCommand, { _ in .togglePlayPause }),
            (center.nextTrackCommand, { _ in .nextShloka }),
            (center.previousTrackCommand, { _ in .previousShloka }),
            (center.changePlaybackPositionCommand, { event in
                (event as? MPChangePlaybackPositionCommandEvent).map { MediaCommand.seek($0.positionTime) }
            }),
            (center.changePlaybackRateCommand, { event in
                (event as? MPChangePlaybackRateCommandEvent).map { MediaCommand.changeRate(Double($0.playbackRate)) }
            }),
        ]
        center.changePlaybackRateCommand.supportedPlaybackRates = PracticeSession.rates.map { NSNumber(value: $0) }

        for (command, translate) in commands {
            command.isEnabled = isEnabled
            guard isEnabled else { continue }
            commandTargets.append(command.addTarget { [weak self] event in
                guard let mediaCommand = translate(event) else { return .commandFailed }
                Task { @MainActor in self?.session.perform(mediaCommand) }
                return .success
            })
        }

        for unused in [center.skipForwardCommand, center.skipBackwardCommand, center.seekForwardCommand, center.seekBackwardCommand] {
            unused.isEnabled = false
        }
    }

    private func mediaArtwork(for shlokaID: String) -> MPMediaItemArtwork? {
        if let cached = artworkCache, cached.id == shlokaID { return cached.artwork }
        let art = artwork.image(for: shlokaID).map { image in
            MPMediaItemArtwork(boundsSize: image.size) { _ in image }
        }
        artworkCache = (shlokaID, art)
        return art
    }
}
