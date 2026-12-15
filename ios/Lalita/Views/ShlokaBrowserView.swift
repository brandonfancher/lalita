import LalitaCore
import SwiftUI

struct ShlokaBrowserView: View {
    @Environment(AppModel.self) private var model
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List(filtered) { summary in
                NavigationLink(value: summary.id) {
                    ShlokaRow(summary: summary)
                }
            }
            .listStyle(.plain)
            .navigationTitle("Lalitā Sahasranāma")
            .navigationDestination(for: String.self) { id in
                ShlokaDetailView(id: id)
            }
            .searchable(text: $query, prompt: "Number, title or words")
        }
    }

    private var filtered: [ShlokaSummary] {
        let all = model.library?.summaries ?? []
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return all }
        if let number = Int(q) { return all.filter { $0.position == number } }
        let needle = Self.fold(q)
        return all.filter { summary in
            [summary.title, summary.subtitle ?? "", summary.previewIast, summary.previewDeva]
                .contains { Self.fold($0).contains(needle) }
        }
    }

    /// Lets "sri" find "śrī".
    private static func fold(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
    }
}

private struct ShlokaRow: View {
    let summary: ShlokaSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(summary.title)
                    .font(.caption.weight(.semibold))
                    .textCase(.uppercase)
                    .foregroundStyle(.tint)
                Spacer()
                if let names = summary.namaRangeLabel {
                    Text(names)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            if let subtitle = summary.subtitle {
                Text(subtitle)
                    .font(.headline)
            }
            Text(summary.previewDeva)
                .font(.body)
                .lineLimit(1)
            Text(summary.previewIast)
                .font(.footnote)
                .italic()
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(.vertical, 4)
    }
}
