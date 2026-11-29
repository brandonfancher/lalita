import LalitaCore
import Observation
import SwiftUI

enum AppTab: Hashable {
    case shlokas
    case practice
}

/// The app's long-lived state: the bundled shlokas, the one practice session
/// and its audio backend, and the system integrations wired to it.
@MainActor
@Observable
final class AppModel {
    /// Where the last range chanted is remembered, as `"1-3"`.
    static let rangeKey = "practiceRange"

    var selectedTab: AppTab = .shlokas
    var isPracticing = false
    var practiceError: String?

    let library: ShlokaLibrary?
    let libraryError: String?
    let session: PracticeSession
    let artwork: any ShlokaArtworkProvider

    @ObservationIgnored private let audioSession: AudioSessionController
    @ObservationIgnored private let nowPlaying: NowPlayingController

    init() {
        do {
            library = try ShlokaLibrary.bundled()
            libraryError = nil
        } catch {
            library = nil
            libraryError = "The bundled shloka data couldn't be read: \(error)"
        }

        let audio = ChantAudioSource.resolve()
        let session = PracticeSession(playback: audio.playback, recording: audio.recording)
        let artwork = BundledArtworkProvider()
        let audioSession = AudioSessionController(session: session)
        let nowPlaying = NowPlayingController(session: session, artwork: artwork)
        session.onNowPlayingChange = { snapshot in
            audioSession.playbackChanged(isPlaying: snapshot?.isPlaying ?? false)
            nowPlaying.update(snapshot)
        }

        self.session = session
        self.artwork = artwork
        self.audioSession = audioSession
        self.nowPlaying = nowPlaying
    }

    func summary(at position: Int) -> ShlokaSummary? {
        library?.summaries.first { $0.position == position }
    }

    /// Loads a range into the session and opens the chant screen on it.
    func beginPractice(_ range: PracticeRange) {
        guard let library else { return }
        do {
            session.load(try library.shlokas(in: range), range: range)
            UserDefaults.standard.set(range.rawValue, forKey: Self.rangeKey)
            practiceError = nil
            selectedTab = .practice
            isPracticing = true
        } catch {
            practiceError = "Those shlokas couldn't be loaded: \(error)"
        }
    }

    func scenePhaseChanged(_ phase: ScenePhase) {
        if phase == .background {
            session.sceneDidEnterBackground()
        }
    }
}
