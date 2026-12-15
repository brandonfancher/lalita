import LalitaCore
import UIKit
import WebKit

/// Plays the recording through YouTube's IFrame player in a web view, which
/// must stay visible on screen while it plays.
///
/// YouTube's terms allow neither background play nor separating the audio
/// from the player, so this backend claims neither capability: the session
/// pauses it when the app leaves the foreground, and the lock screen controls
/// stay off while it is the source.
@MainActor
final class YouTubePlayback: NSObject, AudioPlayback, PlaybackSurfaceProviding {
    let capabilities: AudioCapabilities = [.variableRate]
    private(set) var status: PlaybackStatus = .idle
    private(set) var currentTime: TimeInterval = 0
    var onEvent: (@MainActor (PlaybackEvent) -> Void)?

    let videoID: String
    /// The page's origin. YouTube refuses embeds that arrive without a real referrer.
    private let origin: URL
    private let webView: WKWebView
    private var hasLoaded = false
    private var isReady = false
    /// Commands sent before the player is ready, run in order once it is.
    private var queued: [String] = []

    static let messageName = "lalita"

    var surfaceView: UIView { webView }

    init(videoID: String, origin: URL = URL(string: "https://lalita.study")!) {
        self.videoID = videoID
        self.origin = origin

        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.allowsPictureInPictureMediaPlayback = false
        configuration.allowsAirPlayForMediaPlayback = false
        webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 320, height: 180), configuration: configuration)
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never

        super.init()
        webView.navigationDelegate = self
        webView.configuration.userContentController.add(ScriptMessageProxy(owner: self), name: Self.messageName)
    }

    // MARK: AudioPlayback

    func prepare(cueAt time: TimeInterval) {
        currentTime = time
        if hasLoaded {
            run("lalita.seek(\(time))")
        } else {
            load(cueAt: time)
        }
    }

    func play() {
        if case .failed = status {
            // Try again from scratch, e.g. once the connection is back.
            hasLoaded = false
            isReady = false
            queued = []
        }
        if !hasLoaded { load(cueAt: currentTime) }
        if !isReady { setStatus(.loading) }
        run("lalita.play()")
    }

    func pause() {
        run("lalita.pause()")
    }

    func seek(to time: TimeInterval) {
        currentTime = time
        if !hasLoaded { load(cueAt: time) }
        run("lalita.seek(\(time))")
    }

    func setRate(_ rate: Double) {
        run("lalita.setRate(\(rate))")
    }

    // MARK: Player page

    private func load(cueAt time: TimeInterval) {
        guard
            let url = Bundle.main.url(forResource: "youtube-player", withExtension: "html"),
            let template = try? String(contentsOf: url, encoding: .utf8)
        else {
            setStatus(.failed("The YouTube player page is missing from the app."))
            return
        }
        let html = template
            .replacingOccurrences(of: "__VIDEO_ID__", with: videoID)
            .replacingOccurrences(of: "__ORIGIN__", with: origin.absoluteString)
            .replacingOccurrences(of: "__START__", with: String(time))
        hasLoaded = true
        isReady = false
        setStatus(.loading)
        webView.loadHTMLString(html, baseURL: origin)
    }

    private func run(_ script: String) {
        guard isReady else {
            queued.append(script)
            return
        }
        webView.evaluateJavaScript(script, completionHandler: nil)
    }

    fileprivate func receive(_ body: Any) {
        guard let message = body as? [String: Any], let type = message["type"] as? String else { return }
        switch type {
        case "ready":
            isReady = true
            let pending = queued
            queued = []
            // With commands waiting, the player's own state events report what happens next.
            if pending.isEmpty { setStatus(.paused) }
            pending.forEach(run)
        case "state":
            switch message["state"] as? String {
            case "playing": setStatus(.playing)
            case "buffering": setStatus(.loading)
            case "paused", "ended": setStatus(.paused)
            default: break
            }
        case "time":
            if let time = message["t"] as? Double {
                currentTime = time
                onEvent?(.time(time))
            }
        case "error":
            setStatus(.failed(Self.describe(error: message["code"])))
        default:
            break
        }
    }

    private func setStatus(_ newStatus: PlaybackStatus) {
        guard newStatus != status else { return }
        status = newStatus
        onEvent?(.status(newStatus))
    }

    private static func describe(error code: Any?) -> String {
        switch code as? Int {
        case 2?: return "YouTube rejected the video ID."
        case 5?: return "YouTube's player hit a playback error."
        case 100?: return "The video has been removed or made private."
        case 101?, 150?: return "The video's owner doesn't allow it to be embedded."
        case 152?, 153?: return "YouTube rejected the player's configuration."
        default:
            if code as? String == "offline" { return "Couldn't reach YouTube. Check your connection." }
            return "YouTube couldn't play the recording."
        }
    }
}

extension YouTubePlayback: WKNavigationDelegate {
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        // The page is gone; the next command reloads it.
        hasLoaded = false
        isReady = false
        queued = []
        setStatus(.paused)
    }
}

/// Breaks the retain cycle between the web view's content controller and its handler.
@MainActor
private final class ScriptMessageProxy: NSObject, WKScriptMessageHandler {
    weak var owner: YouTubePlayback?

    init(owner: YouTubePlayback) {
        self.owner = owner
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        owner?.receive(message.body)
    }
}
