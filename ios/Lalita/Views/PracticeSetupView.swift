import LalitaCore
import SwiftUI

struct PracticeTab: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            PracticeSetupView()
                .navigationDestination(isPresented: $model.isPracticing) {
                    PracticeView()
                }
        }
    }
}

/// Choose an inclusive range of shlokas to chant.
struct PracticeSetupView: View {
    @Environment(AppModel.self) private var model
    @AppStorage(AppModel.rangeKey) private var range: PracticeRange = .default

    var body: some View {
        Form {
            Section {
                Picker("From", selection: start) {
                    ForEach(PracticeRange.bounds, id: \.self) { position in
                        PositionLabel(position: position, summary: model.summary(at: position)).tag(position)
                    }
                }
                Picker("To", selection: end) {
                    ForEach(PracticeRange.bounds, id: \.self) { position in
                        PositionLabel(position: position, summary: model.summary(at: position)).tag(position)
                    }
                }
            } header: {
                Text("Range")
            } footer: {
                Text("0 is the Dhyāna. The range is inclusive, up to 182.")
            }
            .pickerStyle(.navigationLink)

            Section {
                LabeledContent("Shlokas", value: "\(range.count)")
                if let names = nameSpan {
                    LabeledContent("Names", value: names)
                }
            }

            Section {
                Button {
                    model.beginPractice(range)
                } label: {
                    Label("Chant \(range.label)", systemImage: "play.fill")
                }
                if let error = model.practiceError {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Chant")
    }

    /// Moving one end past the other carries the other along.
    private var start: Binding<Int> {
        Binding(get: { range.start }, set: { range = PracticeRange($0, max($0, range.end)) })
    }

    private var end: Binding<Int> {
        Binding(get: { range.end }, set: { range = PracticeRange(min(range.start, $0), $0) })
    }

    private var nameSpan: String? {
        let names = range.positions.compactMap { model.summary(at: $0)?.namaRange }
        guard let first = names.first?.first, let last = names.last?.last else { return nil }
        return first == last ? "\(first)" : "\(first)–\(last)"
    }
}

private struct PositionLabel: View {
    let position: Int
    let summary: ShlokaSummary?

    var body: some View {
        VStack(alignment: .leading) {
            Text(PracticeRange.label(for: position))
            if let subtitle = summary?.subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
