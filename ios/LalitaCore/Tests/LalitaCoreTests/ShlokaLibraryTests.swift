import Foundation
import XCTest
@testable import LalitaCore

/// Reads the repo's own `data/`, the same files the app bundles.
final class ShlokaLibraryTests: XCTestCase {
    static let dataDirectory = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent() // LalitaCoreTests
        .deletingLastPathComponent() // Tests
        .deletingLastPathComponent() // LalitaCore
        .deletingLastPathComponent() // ios
        .deletingLastPathComponent() // repo root
        .appendingPathComponent("data", isDirectory: true)

    func testEveryModuleDecodes() throws {
        let library = try ShlokaLibrary(dataDirectory: Self.dataDirectory)
        XCTAssertEqual(library.summaries.count, 183)
        XCTAssertEqual(library.summaries.map(\.id), PracticeRange(0, 182).ids)

        for summary in library.summaries {
            let shloka = try library.shloka(id: summary.id)
            XCTAssertEqual(shloka.id, summary.id)
            XCTAssertEqual(shloka.title, summary.title)
            XCTAssertFalse(shloka.lines.isEmpty, "\(summary.id) has no lines")
            XCTAssertNotNil(shloka.chant, "\(summary.id) has no chant timing")
        }
    }

    func testDhyanaAndFirstShloka() throws {
        let library = try ShlokaLibrary(dataDirectory: Self.dataDirectory)

        let dhyana = try library.shloka(id: "000")
        XCTAssertEqual(dhyana.kind, .dhyana)
        XCTAssertNil(dhyana.number)
        XCTAssertEqual(dhyana.position, 0)

        let first = try library.shloka(id: "001")
        XCTAssertEqual(first.kind, .shloka)
        XCTAssertEqual(first.number, 1)
        XCTAssertEqual(first.namaRangeLabel, "Names 1–5")
        XCTAssertEqual(first.chant, ChantTiming(startSec: 137.5, endSec: 151.6, confidence: .detected))
        let firstWord = try XCTUnwrap(first.lines.first?.tokens.first)
        XCTAssertEqual(first.glosses(for: firstWord), ["The Resplendent Mother"])
    }

    func testTimingsAreContiguousAcrossTheWholeText() throws {
        let library = try ShlokaLibrary(dataDirectory: Self.dataDirectory)
        let shlokas = try library.shlokas(in: PracticeRange(0, 182))
        let timeline = ModuleChantTimeline()
        for (a, b) in zip(shlokas, shlokas.dropFirst()) {
            let end = try XCTUnwrap(timeline.segment(for: a)?.end)
            let start = try XCTUnwrap(timeline.segment(for: b)?.start)
            XCTAssertEqual(end, start, accuracy: 0.001, "gap between \(a.id) and \(b.id)")
        }
    }

    func testMissingDataIsReported() {
        let empty = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(UUID().uuidString)
        XCTAssertThrowsError(try ShlokaLibrary(dataDirectory: empty)) { error in
            XCTAssertEqual(error as? ShlokaLibraryError, .missingResource("index.json"))
        }
    }
}

final class PracticeRangeTests: XCTestCase {
    func testClampsAndOrders() {
        let range = PracticeRange(200, -4)
        XCTAssertEqual(range.start, 0)
        XCTAssertEqual(range.end, 182)
        XCTAssertEqual(PracticeRange(9, 7).positions, 7...9)
    }

    func testIdsAndLabels() {
        XCTAssertEqual(PracticeRange(0, 2).ids, ["000", "001", "002"])
        XCTAssertEqual(PracticeRange(0, 0).label, "Dhyāna")
        XCTAssertEqual(PracticeRange(12, 12).label, "Shloka 12")
        XCTAssertEqual(PracticeRange(0, 3).label, "Dhyāna – Shloka 3")
        XCTAssertEqual(PracticeRange(1, 3).label, "Shlokas 1–3")
    }

    func testRawValueRoundTrips() {
        XCTAssertEqual(PracticeRange(rawValue: "1-3"), PracticeRange(1, 3))
        XCTAssertEqual(PracticeRange(4, 2).rawValue, "2-4")
        XCTAssertNil(PracticeRange(rawValue: "nonsense"))
    }
}
