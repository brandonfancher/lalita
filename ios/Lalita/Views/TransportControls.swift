import LalitaCore
import SwiftUI

struct TransportControls: View {
    @Bindable var session: PracticeSession
    /// Where the slider is while it's being dragged, in seconds into the range.
    @State private var scrubbing: TimeInterval?

    var body: some View {
        VStack(spacing: 10) {
            if let failure = session.failureMessage {
                Label(failure, systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(.red)
            }

            HStack(alignment: .firstTextBaseline) {
                Text(session.currentVerse?.shloka.title ?? "")
                    .font(.headline)
                Spacer()
                if !session.verses.isEmpty {
                    Text("\(session.currentIndex + 1) of \(session.verses.count)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Slider(
                value: Binding(get: { scrubbing ?? session.elapsed }, set: { scrubbing = $0 }),
                in: 0...max(session.duration, 0.1)
            ) { editing in
                if !editing, let target = scrubbing {
                    session.seek(toElapsed: target)
                    scrubbing = nil
                }
            }

            HStack {
                Text(Self.format(scrubbing ?? session.elapsed))
                Spacer()
                Text(Self.format(session.duration))
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)

            HStack {
                repeatMenu
                Spacer()
                Button { session.previous() } label: {
                    Image(systemName: "backward.end.fill").font(.title2)
                }
                .accessibilityLabel("Previous shloka")
                Spacer()
                Button { session.togglePlayPause() } label: {
                    ZStack {
                        Circle().fill(Color.accentColor).frame(width: 60, height: 60)
                        if session.isLoading {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: session.isPlaying ? "pause.fill" : "play.fill")
                                .font(.title)
                                .foregroundStyle(.white)
                        }
                    }
                }
                .accessibilityLabel(session.isPlaying ? "Pause" : "Play")
                Spacer()
                Button { session.next() } label: {
                    Image(systemName: "forward.end.fill").font(.title2)
                }
                .accessibilityLabel("Next shloka")
                Spacer()
                speedMenu
            }
            .disabled(session.verses.isEmpty)
        }
        .padding()
    }

    private var repeatMenu: some View {
        Menu {
            Picker("Repeat", selection: $session.repeatMode) {
                Label("Play once", systemImage: "arrow.right").tag(PracticeSession.RepeatMode.off)
                Label("Repeat range", systemImage: "repeat").tag(PracticeSession.RepeatMode.range)
                Label("Repeat shloka", systemImage: "repeat.1").tag(PracticeSession.RepeatMode.shloka)
            }
        } label: {
            Image(systemName: Self.icon(for: session.repeatMode))
                .font(.title3)
                .foregroundStyle(session.repeatMode == .off ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tint))
                .frame(width: 44, height: 44)
        }
        .accessibilityLabel("Repeat")
    }

    @ViewBuilder
    private var speedMenu: some View {
        if session.playback.capabilities.contains(.variableRate) {
            Menu {
                Picker("Speed", selection: Binding(get: { session.rate }, set: { session.setRate($0) })) {
                    ForEach(PracticeSession.rates, id: \.self) { rate in
                        Text("\(rate.formatted())×").tag(rate)
                    }
                }
            } label: {
                Text("\(session.rate.formatted())×")
                    .font(.callout.monospacedDigit())
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Speed")
        } else {
            Color.clear.frame(width: 44, height: 44)
        }
    }

    private static func icon(for mode: PracticeSession.RepeatMode) -> String {
        switch mode {
        case .off: "repeat"
        case .range: "repeat"
        case .shloka: "repeat.1"
        }
    }

    private static func format(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded(.down))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
