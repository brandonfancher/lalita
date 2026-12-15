import LalitaCore
import SwiftUI

/// The chant screen: the player, its controls, and the range's text, following along.
struct PracticeView: View {
    @Environment(AppModel.self) private var model
    @AppStorage(ScriptChoice.storageKey) private var script: ScriptChoice = .both

    var body: some View {
        let session = model.session
        VStack(spacing: 0) {
            if let surface = (session.playback as? any PlaybackSurfaceProviding)?.surfaceView {
                PlaybackSurfaceView(surface: surface)
                    .aspectRatio(16 / 9, contentMode: .fit)
                    .frame(maxWidth: .infinity)
                    .background(.black)
                Attribution(recording: session.recording, second: session.time)
            }
            TransportControls(session: session)
            Divider()
            VerseList(session: session, script: script, artwork: model.artwork)
        }
        .navigationTitle(session.range?.label ?? "Chant")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ScriptMenu(script: $script)
            }
        }
        .onDisappear {
            // A player that has to be seen can't keep going once its view is gone.
            if session.playback is any PlaybackSurfaceProviding {
                session.pause()
            }
        }
    }
}

private struct Attribution: View {
    let recording: ChantRecording
    let second: TimeInterval

    var body: some View {
        if let url = recording.watchURL(at: second) {
            Link(destination: url) {
                Label("\(recording.performers) on YouTube", systemImage: "arrow.up.right.square")
                    .font(.caption)
            }
            .padding(.top, 8)
        }
    }
}

private struct VerseList: View {
    let session: PracticeSession
    let script: ScriptChoice
    let artwork: any ShlokaArtworkProvider

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(Array(session.verses.enumerated()), id: \.element.id) { index, verse in
                        Button {
                            session.jump(to: index)
                        } label: {
                            VerseCard(
                                verse: verse,
                                script: script,
                                isCurrent: index == session.currentIndex,
                                art: artwork.image(for: verse.id)
                            )
                        }
                        .buttonStyle(.plain)
                        .id(verse.id)
                    }
                }
                .padding()
            }
            .onChange(of: session.currentIndex) { _, index in
                guard session.verses.indices.contains(index) else { return }
                withAnimation { proxy.scrollTo(session.verses[index].id, anchor: .top) }
            }
        }
    }
}

private struct VerseCard: View {
    let verse: PracticeSession.Verse
    let script: ScriptChoice
    let isCurrent: Bool
    let art: UIImage?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Text(verse.shloka.title)
                    .font(.caption.weight(.semibold))
                    .textCase(.uppercase)
                    .foregroundStyle(isCurrent ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                VerseText(lines: verse.shloka.lines, script: script, size: 20)
            }
            if let art {
                Image(uiImage: art)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 64)
                    .accessibilityHidden(true)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(isCurrent ? AnyShapeStyle(Color.accentColor.opacity(0.1)) : AnyShapeStyle(.background.secondary))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(isCurrent ? Color.accentColor.opacity(0.5) : .clear)
        )
        .contentShape(Rectangle())
        .accessibilityHint("Plays from this shloka")
    }
}

/// Hosts a backend's own view, moving it into whichever container SwiftUI makes.
struct PlaybackSurfaceView: UIViewRepresentable {
    let surface: UIView

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        container.backgroundColor = .black
        Self.embed(surface, in: container)
        return container
    }

    func updateUIView(_ container: UIView, context: Context) {
        if surface.superview !== container {
            Self.embed(surface, in: container)
        }
    }

    private static func embed(_ surface: UIView, in container: UIView) {
        surface.removeFromSuperview()
        surface.frame = container.bounds
        surface.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        container.addSubview(surface)
    }
}
