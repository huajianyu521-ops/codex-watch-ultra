import SwiftUI

@main
struct CodexUsageMacApp: App {
    @State private var coordinator = MacSyncCoordinator()

    var body: some Scene {
        MenuBarExtra("Codex Usage", systemImage: "gauge.with.dots.needle.bottom.50percent") {
            MacStatusView(coordinator: coordinator)
                .task {
                    await coordinator.startAutoRefresh()
                }
        }
        .menuBarExtraStyle(.window)
    }
}
