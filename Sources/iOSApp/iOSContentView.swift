import SwiftUI

struct iOSContentView: View {
    @State private var snapshot: CodexUsageSnapshot?
    @State private var statusText = "等待同步"
    @State private var notificationService = NotificationDeliveryService()

    var body: some View {
        NavigationStack {
            List {
                if let snapshot {
                    Section("Codex Pro") {
                        LabeledContent("5小时剩余", value: "\(Int(snapshot.primary.remainingPercent))%")
                        LabeledContent("7天剩余", value: "\(Int(snapshot.secondary.remainingPercent))%")
                        LabeledContent("Credits", value: snapshot.creditsLabel)
                        LabeledContent("来源", value: snapshot.sourceHost)
                        LabeledContent("更新", value: snapshot.lastSyncLabel)
                    }
                }

                Section("任务提醒") {
                    Text(statusText)
                    Button("检查并推送未读完成提醒") {
                        Task { await deliverPendingNotifications() }
                    }
                }
            }
            .navigationTitle("Codex Usage")
            .toolbar {
                Button("刷新") {
                    Task { await refresh() }
                }
            }
            .task {
                iOSDiagnosticsRecorder.write(stage: "launch", statusText: statusText)
                await refresh()
                await deliverPendingNotifications()
            }
        }
    }

    private func refresh() async {
        do {
            snapshot = try await CodexRelayClient.shared.fetchLatestSnapshot()
            if let snapshot {
                try? LocalSnapshotCache.shared.save(snapshot)
                try? await notificationService.deliverUsageThresholdAlerts(snapshot: snapshot)
            }
            statusText = "已从 Mac 同步"
            iOSDiagnosticsRecorder.write(
                stage: "refresh.success",
                statusText: statusText,
                snapshot: snapshot
            )
        } catch {
            if let cached = try? LocalSnapshotCache.shared.load() {
                snapshot = cached
                statusText = "显示本机缓存"
                iOSDiagnosticsRecorder.write(
                    stage: "refresh.cache",
                    statusText: statusText,
                    snapshot: cached,
                    error: error
                )
                return
            }
            statusText = "同步失败：\(error.localizedDescription)"
            iOSDiagnosticsRecorder.write(
                stage: "refresh.failure",
                statusText: statusText,
                error: error
            )
        }
    }

    private func deliverPendingNotifications() async {
        do {
            iOSDiagnosticsRecorder.write(
                stage: "notifications.fetchingEvents",
                statusText: statusText,
                snapshot: snapshot
            )
            let pendingEvents = try await CodexRelayClient.shared.fetchPendingEvents()
            let beforeAuthorization = await notificationService.authorizationStatus()
            iOSDiagnosticsRecorder.write(
                stage: "notifications.beforeAuthorization",
                statusText: statusText,
                notificationAuthorization: beforeAuthorization,
                snapshot: snapshot,
                pendingEventCount: pendingEvents.count
            )
            try await notificationService.requestAuthorizationIfNeeded()
            let afterAuthorization = await notificationService.authorizationStatus()
            let delivered = try await notificationService.deliverPendingEvents()
            statusText = delivered == 0 ? "没有新的完成提醒" : "已推送 \(delivered) 条提醒"
            iOSDiagnosticsRecorder.write(
                stage: "notifications.delivered",
                statusText: statusText,
                notificationAuthorization: afterAuthorization,
                snapshot: snapshot,
                pendingEventCount: pendingEvents.count,
                deliveredEventCount: delivered
            )
        } catch {
            statusText = "提醒失败：\(error.localizedDescription)"
            iOSDiagnosticsRecorder.write(
                stage: "notifications.failure",
                statusText: statusText,
                snapshot: snapshot,
                error: error
            )
        }
    }
}
