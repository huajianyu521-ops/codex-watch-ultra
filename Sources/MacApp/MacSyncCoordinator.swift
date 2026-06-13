import Foundation
import Observation

@Observable
@MainActor
final class MacSyncCoordinator {
    var snapshot: CodexUsageSnapshot?
    var statusText = "等待刷新"

    private let probe = CodexRateLimitsProbe()
    private let outbox = CompletionOutboxReader()
    private let relayProcess = CodexRelayProcess()

    func startAutoRefresh() async {
        relayProcess.startIfNeeded()
        while !Task.isCancelled {
            await refreshNow()
            try? await Task.sleep(for: .seconds(120))
        }
    }

    func refreshNow() async {
        statusText = "读取 Codex 用量..."
        do {
            var latest = try await probe.fetchSnapshot()
            let events = try outbox.readEvents()
            if let event = events.sorted(by: { $0.completedAt > $1.completedAt }).first {
                latest = CodexUsageSnapshot(
                    id: latest.id,
                    planLabel: latest.planLabel,
                    accountPlanType: latest.accountPlanType,
                    codexPlanType: latest.codexPlanType,
                    primary: latest.primary,
                    secondary: latest.secondary,
                    creditsLabel: latest.creditsLabel,
                    rateLimitReachedType: latest.rateLimitReachedType,
                    capturedAt: latest.capturedAt,
                    sourceHost: latest.sourceHost,
                    latestTaskStatus: "最近完成 \(Self.timeFormatter.string(from: event.completedAt))"
                )
            }

            statusText = "写入本机缓存..."
            try LocalSnapshotCache.shared.save(latest)
            snapshot = latest
            statusText = "已同步到 Mac relay"
        } catch {
            if let cached = try? LocalSnapshotCache.shared.load() {
                snapshot = cached
            }
            statusText = "失败：\(error.localizedDescription)"
        }
    }

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
}
