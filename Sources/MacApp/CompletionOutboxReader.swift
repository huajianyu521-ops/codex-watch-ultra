import Foundation

struct CompletionOutboxReader {
    private let outboxURL: URL

    init(outboxURL: URL? = nil) {
        if let outboxURL {
            self.outboxURL = outboxURL
        } else {
            self.outboxURL = FileManager.default
                .homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Application Support/CodexWatchUltra/completion-events.jsonl")
        }
    }

    func readEvents() throws -> [TaskCompletionEvent] {
        guard FileManager.default.fileExists(atPath: outboxURL.path) else { return [] }
        let contents = try String(contentsOf: outboxURL, encoding: .utf8)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        return contents
            .split(separator: "\n")
            .compactMap { line in
                try? decoder.decode(RawCompletionEvent.self, from: Data(line.utf8)).toEvent()
            }
    }
}

private struct RawCompletionEvent: Decodable {
    let id: String
    let status: String
    let taskTitle: String
    let workspaceName: String
    let completedAt: Date
    let sourceHost: String
    let deliveredAt: Date?

    func toEvent() -> TaskCompletionEvent {
        let mappedStatus: TaskCompletionEvent.Status
        switch status {
        case "needs_input":
            mappedStatus = .needsInput
        case "blocked_or_failed":
            mappedStatus = .blockedOrFailed
        default:
            mappedStatus = .completed
        }

        return TaskCompletionEvent(
            id: id,
            taskTitle: taskTitle,
            status: mappedStatus,
            completedAt: completedAt,
            workspaceName: workspaceName,
            sourceHost: sourceHost,
            deliveredAt: deliveredAt
        )
    }
}

