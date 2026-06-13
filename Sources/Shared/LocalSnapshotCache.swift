import Foundation

public struct LocalSnapshotCache: Sendable {
    public static let shared = LocalSnapshotCache()

    public init() {}

    public func save(_ snapshot: CodexUsageSnapshot) throws {
        let url = try cacheURL()
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(snapshot).write(to: url, options: .atomic)
    }

    public func load() throws -> CodexUsageSnapshot {
        let url = try cacheURL()
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(CodexUsageSnapshot.self, from: Data(contentsOf: url))
    }

    private func cacheURL() throws -> URL {
        let base = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        return base
            .appendingPathComponent("CodexWatchUltra", isDirectory: true)
            .appendingPathComponent("latest-usage.json")
    }
}
