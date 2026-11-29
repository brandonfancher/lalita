import LalitaCore
import SwiftUI

struct ShlokaDetailView: View {
    @Environment(AppModel.self) private var model
    @AppStorage(ScriptChoice.storageKey) private var script: ScriptChoice = .both
    @State private var id: String

    init(id: String) {
        _id = State(initialValue: id)
    }

    var body: some View {
        Group {
            if let shloka = try? model.library?.shloka(id: id) {
                content(shloka)
            } else {
                ContentUnavailableView("Shloka unavailable", systemImage: "exclamationmark.triangle")
            }
        }
        .navigationTitle(PracticeRange.label(for: Int(id) ?? 0))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ScriptMenu(script: $script)
            }
            ToolbarItemGroup(placement: .bottomBar) {
                Button {
                    step(-1)
                } label: {
                    Label("Previous", systemImage: "chevron.left")
                }
                .disabled(position == PracticeRange.bounds.lowerBound)
                Spacer()
                Button {
                    step(1)
                } label: {
                    Label("Next", systemImage: "chevron.right")
                }
                .disabled(position == PracticeRange.bounds.upperBound)
            }
        }
    }

    private var position: Int { Int(id) ?? 0 }

    private func step(_ delta: Int) {
        id = PracticeRange.id(for: position + delta)
    }

    private func content(_ shloka: Shloka) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let image = model.artwork.image(for: shloka.id) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: 280)
                        .accessibilityHidden(true)
                }

                VStack(alignment: .leading, spacing: 6) {
                    if let subtitle = shloka.subtitle {
                        Text(subtitle)
                            .font(.title2.weight(.semibold))
                    }
                    if let names = shloka.namaRangeLabel {
                        Text(names)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                VerseText(lines: shloka.lines, script: script)
                    .textSelection(.enabled)

                Button {
                    model.beginPractice(PracticeRange(shloka.position, shloka.position))
                } label: {
                    Label("Chant this shloka", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                if let meaning = shloka.commentary?.meaning {
                    section("Meaning") {
                        Text(Self.markdown(meaning))
                    }
                }

                if !shloka.namas.isEmpty {
                    section("Names") {
                        VStack(alignment: .leading, spacing: 14) {
                            ForEach(shloka.namas) { nama in
                                NamaRow(nama: nama)
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .id(shloka.id)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(.secondary)
            content()
        }
    }

    private static func markdown(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
    }
}

private struct NamaRow: View {
    let nama: Nama

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(nama.index)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .trailing)
            VStack(alignment: .leading, spacing: 2) {
                Text(nama.deva)
                    .font(.title3)
                Text(nama.iast)
                    .font(.subheadline)
                    .italic()
                    .foregroundStyle(.secondary)
                Text(nama.gloss)
                    .font(.subheadline)
            }
        }
    }
}
