import Foundation
import UserNotifications

enum iOSDiagnosticsRecorder {
    struct Snapshot: Codable {
        var updatedAt: Date
        var stage: String
        var statusText: String
        var notificationAuthorization: String?
        var planLabel: String?
        var primaryRemainingPercent: Double?
        var secondaryRemainingPercent: Double?
        var latestTaskStatus: String?
        var pendingEventCount: Int?
        var deliveredEventCount: Int?
        var errorDescription: String?
    }

    static func write(
        stage: String,
        statusText: String,
        notificationAuthorization: UNAuthorizationStatus? = nil,
        snapshot: CodexUsageSnapshot? = nil,
        pendingEventCount: Int? = nil,
        deliveredEventCount: Int? = nil,
        error: Error? = nil
    ) {
        let diagnostics = Snapshot(
            updatedAt: Date(),
            stage: stage,
            statusText: statusText,
            notificationAuthorization: notificationAuthorization?.codexLabel,
            planLabel: snapshot?.planLabel,
            primaryRemainingPercent: snapshot?.primary.remainingPercent,
            secondaryRemainingPercent: snapshot?.secondary.remainingPercent,
            latestTaskStatus: snapshot?.latestTaskStatus,
            pendingEventCount: pendingEventCount,
            deliveredEventCount: deliveredEventCount,
            errorDescription: error?.localizedDescription
        )

        do {
            let directory = try diagnosticsDirectory()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let data = try JSONEncoder.codexDiagnostics.encode(diagnostics)
            try data.write(to: directory.appendingPathComponent("status.json"), options: [.atomic])
        } catch {
            print("Codex diagnostics write failed: \(error.localizedDescription)")
        }
    }

    private static func diagnosticsDirectory() throws -> URL {
        try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        .appendingPathComponent("CodexUsageDiagnostics", isDirectory: true)
    }
}

private extension JSONEncoder {
    static var codexDiagnostics: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

private extension UNAuthorizationStatus {
    var codexLabel: String {
        switch self {
        case .notDetermined:
            "notDetermined"
        case .denied:
            "denied"
        case .authorized:
            "authorized"
        case .provisional:
            "provisional"
        case .ephemeral:
            "ephemeral"
        @unknown default:
            "unknown"
        }
    }
}
