import Foundation

/// An inclusive range of shlokas to chant: 0 is the dhyāna, 1–182 the stotra.
public struct PracticeRange: Hashable, Sendable {
    public static let bounds = 0...182
    public static let `default` = PracticeRange(1, 3)

    public let start: Int
    public let end: Int

    /// Clamps both ends into ``bounds`` and puts them in order.
    public init(_ a: Int, _ b: Int) {
        let lo = Self.clamp(min(a, b))
        let hi = Self.clamp(max(a, b))
        start = lo
        end = hi
    }

    public var positions: ClosedRange<Int> { start...end }
    public var count: Int { end - start + 1 }
    public var ids: [String] { positions.map(Self.id(for:)) }

    /// The module id for a position, zero-padded as the data files are named.
    public static func id(for position: Int) -> String {
        let digits = String(clamp(position))
        return String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    public static func label(for position: Int) -> String {
        position == 0 ? "Dhyāna" : "Shloka \(position)"
    }

    public var label: String {
        if start == end { return Self.label(for: start) }
        if start == 0 { return "Dhyāna – Shloka \(end)" }
        return "Shlokas \(start)–\(end)"
    }

    private static func clamp(_ n: Int) -> Int {
        Swift.min(bounds.upperBound, Swift.max(bounds.lowerBound, n))
    }
}

/// Stored as `"1-3"`, the same shape the website keeps in its cookie.
extension PracticeRange: RawRepresentable {
    public init?(rawValue: String) {
        let parts = rawValue.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 2 else { return nil }
        self.init(parts[0], parts[1])
    }

    public var rawValue: String { "\(start)-\(end)" }
}
