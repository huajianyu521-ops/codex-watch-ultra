import Foundation

public struct CodexRelayClient: Sendable {
    public static let shared = CodexRelayClient()

    private let baseURLs: [URL]

    public init(baseURLs: [URL] = CodexRelayClient.defaultBaseURLs) {
        self.baseURLs = baseURLs
    }

    public func fetchLatestSnapshot() async throws -> CodexUsageSnapshot {
        try await fetch(CodexUsageSnapshot.self, path: "snapshot")
    }

    public func fetchPendingEvents() async throws -> [TaskCompletionEvent] {
        try await fetch([TaskCompletionEvent].self, path: "events")
    }

    private func fetch<T: Decodable>(_ type: T.Type, path: String) async throws -> T {
        var lastError: Error?
        for baseURL in baseURLs {
            do {
                return try await fetch(type, baseURL: baseURL, path: path)
            } catch {
                lastError = error
            }
        }

        throw RelayError.allHostsFailed(lastError?.localizedDescription ?? "未知错误")
    }

    private func fetch<T: Decodable>(_ type: T.Type, baseURL: URL, path: String) async throws -> T {
        let url = baseURL.appendingPathComponent(path)
        var request = URLRequest(url: url)
        request.timeoutInterval = 3
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw RelayError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw RelayError.httpStatus(httpResponse.statusCode)
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(T.self, from: data)
    }

    public static var defaultBaseURLs: [URL] {
        let configured = Bundle.main.object(forInfoDictionaryKey: "CodexWatchRelayURLs") as? [String]
        let values = configured?.filter { !$0.isEmpty } ?? []
        return (values.isEmpty ? ["http://your-mac.local:8765"] : values).compactMap(URL.init(string:))
    }

    public enum RelayError: LocalizedError {
        case invalidResponse
        case httpStatus(Int)
        case allHostsFailed(String)

        public var errorDescription: String? {
            switch self {
            case .invalidResponse:
                "Mac relay 返回异常"
            case .httpStatus(let statusCode):
                "Mac relay HTTP \(statusCode)"
            case .allHostsFailed(let detail):
                "Mac relay 全部地址连接失败：\(detail)"
            }
        }
    }
}
