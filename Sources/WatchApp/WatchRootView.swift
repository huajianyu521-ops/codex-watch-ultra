import SwiftUI

struct WatchRootView: View {
    @State private var snapshot: CodexUsageSnapshot = .preview
    @State private var errorMessage: String?
    @State private var isRefreshing = false

    var body: some View {
        CodexUsageWatchView(
            snapshot: snapshot,
            isRefreshing: isRefreshing,
            errorMessage: errorMessage,
            refresh: refresh
        )
        .task {
            await refresh()
        }
    }

    private func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        do {
            snapshot = try await CodexRelayClient.shared.fetchLatestSnapshot()
            try? LocalSnapshotCache.shared.save(snapshot)
            errorMessage = nil
        } catch {
            if let cached = try? LocalSnapshotCache.shared.load() {
                snapshot = cached
            }
            errorMessage = "读取失败"
        }
    }
}
