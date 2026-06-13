import Foundation
import UserNotifications

@MainActor
final class NotificationDeliveryService {
    private let center = UNUserNotificationCenter.current()
    private let relayClient = CodexRelayClient.shared
    private let defaults = UserDefaults.standard

    func requestAuthorizationIfNeeded() async throws {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        try await center.requestAuthorization(options: [.alert, .sound])
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    func deliverPendingEvents() async throws -> Int {
        let events = try await relayClient.fetchPendingEvents()
        var deliveredCount = 0
        for event in events where !defaults.bool(forKey: deliveredEventKey(event)) {
            let content = UNMutableNotificationContent()
            content.title = event.notificationTitle
            content.body = event.notificationBody
            content.sound = .default

            let request = UNNotificationRequest(
                identifier: event.id,
                content: content,
                trigger: nil
            )
            try await center.add(request)
            defaults.set(true, forKey: deliveredEventKey(event))
            deliveredCount += 1
        }
        return deliveredCount
    }

    func deliverUsageThresholdAlerts(snapshot: CodexUsageSnapshot) async throws {
        try await requestAuthorizationIfNeeded()
        try await deliverThresholdAlertIfNeeded(window: snapshot.primary, snapshot: snapshot)
        try await deliverThresholdAlertIfNeeded(window: snapshot.secondary, snapshot: snapshot)
    }

    private func deliverThresholdAlertIfNeeded(
        window: UsageWindow,
        snapshot: CodexUsageSnapshot
    ) async throws {
        let threshold: Int?
        if window.usedPercent >= 90 {
            threshold = 90
        } else if window.usedPercent >= 80 {
            threshold = 80
        } else {
            threshold = nil
        }

        guard let threshold else {
            defaults.removeObject(forKey: deliveredKey(window: window, threshold: 80))
            defaults.removeObject(forKey: deliveredKey(window: window, threshold: 90))
            return
        }

        let key = deliveredKey(window: window, threshold: threshold)
        let resetIdentity = "\(Int(window.resetsAt?.timeIntervalSince1970 ?? 0))"
        guard defaults.string(forKey: key) != resetIdentity else { return }

        let content = UNMutableNotificationContent()
        content.title = threshold >= 90 ? "Codex额度快用完" : "Codex额度提醒"
        content.body = "\(window.id.rawValue) 已用 \(Int(window.usedPercent))%，\(window.resetLabel)"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "usage-\(window.id.rawValue)-\(threshold)-\(resetIdentity)",
            content: content,
            trigger: nil
        )
        try await center.add(request)
        defaults.set(resetIdentity, forKey: key)
        _ = snapshot
    }

    private func deliveredKey(window: UsageWindow, threshold: Int) -> String {
        "usage-alert.\(window.id.rawValue).\(threshold)"
    }

    private func deliveredEventKey(_ event: TaskCompletionEvent) -> String {
        "task-event-delivered.\(event.id)"
    }
}
