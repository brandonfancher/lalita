import LalitaCore
import SwiftUI

/// Which scripts to show the verse in, kept across the app.
enum ScriptChoice: String, CaseIterable, Identifiable {
    case both
    case devanagari
    case iast

    static let storageKey = "script"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .both: "Both"
        case .devanagari: "देवनागरी"
        case .iast: "IAST"
        }
    }
}

struct VerseText: View {
    let lines: [VerseLine]
    let script: ScriptChoice
    var size: CGFloat = 22

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                VStack(alignment: .leading, spacing: 2) {
                    if script != .iast {
                        Text(line.deva)
                            .font(.system(size: size))
                    }
                    if script != .devanagari {
                        Text(line.iast)
                            .font(script == .iast ? .system(size: size * 0.85) : .system(size: size * 0.7))
                            .italic()
                            .foregroundStyle(script == .both ? .secondary : .primary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct ScriptMenu: View {
    @Binding var script: ScriptChoice

    var body: some View {
        Menu {
            Picker("Script", selection: $script) {
                ForEach(ScriptChoice.allCases) { choice in
                    Text(choice.label).tag(choice)
                }
            }
        } label: {
            Image(systemName: "textformat")
        }
        .accessibilityLabel("Script")
    }
}
