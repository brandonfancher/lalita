import Foundation

/// The part of the site's data contract (`src/lib/types.ts`) the app reads.
/// Fields the app doesn't use yet, such as the akṣara breakdowns, are left out
/// and skipped by the decoder.

public enum ShlokaKind: String, Codable, Hashable, Sendable {
    case dhyana
    case shloka
}

/// Where a shloka sits in the Ranjani–Gayatri recording.
public struct ChantTiming: Codable, Hashable, Sendable {
    public enum Confidence: String, Codable, Hashable, Sendable {
        case detected
        case interpolated
        case manual
    }

    public var startSec: Double
    public var endSec: Double
    public var confidence: Confidence?

    public init(startSec: Double, endSec: Double, confidence: Confidence? = nil) {
        self.startSec = startSec
        self.endSec = endSec
        self.confidence = confidence
    }
}

/// A word with hyphens between the words its compound is built from.
public struct Hyphenated: Codable, Hashable, Sendable {
    public var deva: String
    public var iast: String
}

public struct WordGloss: Codable, Hashable, Sendable {
    public var gloss: String
    public var translation: String?
}

/// A word as it appears in the verse, after sandhi.
public struct Token: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    public var deva: String
    public var iast: String
    public var hyphenated: Hyphenated?
    /// The nāmas this written word carries, by their number in the thousand.
    public var namaIndices: [Int]?
    /// Analysis for words that are not one of the names, as in the dhyāna.
    public var word: WordGloss?
}

public struct VerseLine: Codable, Hashable, Sendable {
    public var deva: String
    public var iast: String
    public var tokens: [Token]
}

/// One of the thousand names.
public struct Nama: Codable, Hashable, Sendable, Identifiable {
    public var index: Int
    public var deva: String
    public var iast: String
    public var hyphenated: Hyphenated?
    public var namavaliDeva: String?
    public var namavaliIast: String?
    public var gloss: String
    public var translation: String

    public var id: Int { index }
}

public struct Commentary: Codable, Hashable, Sendable {
    public var meaning: String
    public var history: String?
    public var practice: String?
    public var reflections: String?
}

/// One module: the dhyāna (`000`) or a shloka of the stotra (`001`–`182`).
public struct Shloka: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    public var kind: ShlokaKind
    /// Verse number in the stotra; nil for the dhyāna.
    public var number: Int?
    public var title: String
    public var subtitle: String?
    /// Inclusive range of nāma indices, as `[first, last]`.
    public var namaRange: [Int]?
    public var chant: ChantTiming?
    public var lines: [VerseLine]
    public var namas: [Nama]
    public var commentary: Commentary?

    /// 0 for the dhyāna, 1–182 for the stotra, as the practice range counts.
    public var position: Int { Int(id) ?? 0 }

    /// The glosses to show for a written word: its names', or its own.
    public func glosses(for token: Token) -> [String] {
        if let indices = token.namaIndices, !indices.isEmpty {
            return indices.compactMap { index in namas.first { $0.index == index }?.gloss }
        }
        return token.word.map { [$0.gloss] } ?? []
    }
}

/// An entry of `data/index.json`: enough to list a shloka without loading it.
public struct ShlokaSummary: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    public var kind: ShlokaKind
    public var number: Int?
    public var title: String
    public var subtitle: String?
    public var namaRange: [Int]?
    public var previewDeva: String
    public var previewIast: String
    public var previewHyphenated: Hyphenated?
    public var namaCount: Int

    public var position: Int { Int(id) ?? 0 }
}

extension Array where Element == Int {
    /// "Names 1–5", or "Name 6" when the range holds one name.
    var namaRangeLabel: String? {
        guard count == 2 else { return nil }
        return self[0] == self[1] ? "Name \(self[0])" : "Names \(self[0])–\(self[1])"
    }
}

extension Shloka {
    public var namaRangeLabel: String? { namaRange?.namaRangeLabel }
}

extension ShlokaSummary {
    public var namaRangeLabel: String? { namaRange?.namaRangeLabel }
}
