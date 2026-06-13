import Foundation

public struct UsageWindow: Identifiable, Codable, Hashable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case primary5h = "5小时"
        case secondary7d = "7天"
    }

    public let id: Kind
    public let usedPercent: Double
    public let remainingPercent: Double
    public let windowDurationMins: Int
    public let resetsAt: Date?

    public init(
        id: Kind,
        usedPercent: Double,
        remainingPercent: Double,
        windowDurationMins: Int,
        resetsAt: Date?
    ) {
        self.id = id
        self.usedPercent = usedPercent
        self.remainingPercent = remainingPercent
        self.windowDurationMins = windowDurationMins
        self.resetsAt = resetsAt
    }

    public var resetLabel: String {
        guard let resetsAt else { return "重置时间未知" }
        let interval = resetsAt.timeIntervalSinceNow
        if interval > 0, interval < 24 * 60 * 60 {
            let hours = Int(interval) / 3600
            let minutes = (Int(interval) % 3600) / 60
            return String(format: "%02d:%02d 后重置", hours, minutes)
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "E HH:mm"
        return formatter.string(from: resetsAt)
    }
}

public struct CodexUsageSnapshot: Codable, Hashable, Sendable {
    public let id: String
    public let planLabel: String
    public let accountPlanType: String?
    public let codexPlanType: String?
    public let primary: UsageWindow
    public let secondary: UsageWindow
    public let creditsLabel: String
    public let rateLimitReachedType: String?
    public let capturedAt: Date
    public let sourceHost: String
    public let latestTaskStatus: String?

    public init(
        id: String = "latest",
        planLabel: String,
        accountPlanType: String?,
        codexPlanType: String?,
        primary: UsageWindow,
        secondary: UsageWindow,
        creditsLabel: String,
        rateLimitReachedType: String?,
        capturedAt: Date,
        sourceHost: String,
        latestTaskStatus: String?
    ) {
        self.id = id
        self.planLabel = planLabel
        self.accountPlanType = accountPlanType
        self.codexPlanType = codexPlanType
        self.primary = primary
        self.secondary = secondary
        self.creditsLabel = creditsLabel
        self.rateLimitReachedType = rateLimitReachedType
        self.capturedAt = capturedAt
        self.sourceHost = sourceHost
        self.latestTaskStatus = latestTaskStatus
    }

    public var lastSyncLabel: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return "更新 \(formatter.string(from: capturedAt))"
    }

    public var taskStatusLabel: String {
        latestTaskStatus ?? "等待任务完成"
    }

    public static let preview = CodexUsageSnapshot(
        planLabel: "Codex Pro",
        accountPlanType: "plus",
        codexPlanType: "pro",
        primary: UsageWindow(
            id: .primary5h,
            usedPercent: 8,
            remainingPercent: 92,
            windowDurationMins: 300,
            resetsAt: Date().addingTimeInterval(3 * 3600 + 42 * 60)
        ),
        secondary: UsageWindow(
            id: .secondary7d,
            usedPercent: 32,
            remainingPercent: 68,
            windowDurationMins: 10_080,
            resetsAt: Date().addingTimeInterval(4 * 24 * 3600)
        ),
        creditsLabel: "credits 0",
        rateLimitReachedType: nil,
        capturedAt: Date(),
        sourceHost: "your-mac.local",
        latestTaskStatus: "最近完成 18:42"
    )
}

public struct TaskCompletionEvent: Identifiable, Codable, Hashable, Sendable {
    public enum Status: String, Codable, Sendable {
        case completed
        case needsInput
        case blockedOrFailed
    }

    public let id: String
    public let taskTitle: String
    public let status: Status
    public let completedAt: Date
    public let workspaceName: String
    public let sourceHost: String
    public var deliveredAt: Date?

    public init(
        id: String,
        taskTitle: String,
        status: Status,
        completedAt: Date,
        workspaceName: String,
        sourceHost: String,
        deliveredAt: Date?
    ) {
        self.id = id
        self.taskTitle = taskTitle
        self.status = status
        self.completedAt = completedAt
        self.workspaceName = workspaceName
        self.sourceHost = sourceHost
        self.deliveredAt = deliveredAt
    }

    public var notificationTitle: String {
        switch status {
        case .completed:
            "Codex完成"
        case .needsInput:
            "Codex需要你选择"
        case .blockedOrFailed:
            "Codex需要处理"
        }
    }

    public var notificationBody: String {
        taskTitle
    }
}
