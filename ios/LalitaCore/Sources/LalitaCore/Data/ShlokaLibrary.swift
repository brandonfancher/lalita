import Foundation

public enum ShlokaLibraryError: Error, Equatable {
    case missingResource(String)
}

/// The shlokas bundled with the app: `index.json` for listing, and one
/// `modules/NNN.json` per shloka, loaded when first asked for.
public final class ShlokaLibrary: @unchecked Sendable {
    public let summaries: [ShlokaSummary]

    private let modulesDirectory: URL
    private let decoder = JSONDecoder()
    private let lock = NSLock()
    private var cache: [String: Shloka] = [:]

    /// A directory laid out like the repo's `data/`: `index.json` beside `modules/`.
    public convenience init(dataDirectory: URL) throws {
        try self.init(
            indexURL: dataDirectory.appendingPathComponent("index.json"),
            modulesDirectory: dataDirectory.appendingPathComponent("modules", isDirectory: true)
        )
    }

    public init(indexURL: URL, modulesDirectory: URL) throws {
        guard FileManager.default.fileExists(atPath: indexURL.path) else {
            throw ShlokaLibraryError.missingResource(indexURL.lastPathComponent)
        }
        guard FileManager.default.fileExists(atPath: modulesDirectory.path) else {
            throw ShlokaLibraryError.missingResource(modulesDirectory.lastPathComponent)
        }
        summaries = try decoder.decode([ShlokaSummary].self, from: Data(contentsOf: indexURL))
        self.modulesDirectory = modulesDirectory
    }

    /// The copy built into the app bundle by the Xcode project.
    public static func bundled(in bundle: Bundle = .main) throws -> ShlokaLibrary {
        guard let index = bundle.url(forResource: "index", withExtension: "json") else {
            throw ShlokaLibraryError.missingResource("index.json")
        }
        guard let modules = bundle.url(forResource: "modules", withExtension: nil) else {
            throw ShlokaLibraryError.missingResource("modules")
        }
        return try ShlokaLibrary(indexURL: index, modulesDirectory: modules)
    }

    public func shloka(id: String) throws -> Shloka {
        lock.lock()
        if let cached = cache[id] {
            lock.unlock()
            return cached
        }
        lock.unlock()

        let url = modulesDirectory.appendingPathComponent("\(id).json")
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw ShlokaLibraryError.missingResource("modules/\(id).json")
        }
        let shloka = try decoder.decode(Shloka.self, from: Data(contentsOf: url))

        lock.lock()
        cache[id] = shloka
        lock.unlock()
        return shloka
    }

    public func shlokas(in range: PracticeRange) throws -> [Shloka] {
        try range.ids.map(shloka(id:))
    }
}
