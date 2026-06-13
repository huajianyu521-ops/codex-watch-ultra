import SwiftUI

struct MacStatusView: View {
    @Bindable var coordinator: MacSyncCoordinator

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Codex Pro")
                        .font(.headline)
                    Text(coordinator.statusText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    Task { await coordinator.refreshNow() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.bordered)
            }

            if let snapshot = coordinator.snapshot {
                VStack(alignment: .leading, spacing: 8) {
                    GaugeRow(title: "5小时", window: snapshot.primary, defaultColor: .green)
                    GaugeRow(title: "7天", window: snapshot.secondary, defaultColor: .orange)
                }
                .padding(12)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                LabeledContent("Credits", value: snapshot.creditsLabel)
                LabeledContent("来源", value: snapshot.sourceHost)
                LabeledContent("同步", value: snapshot.lastSyncLabel)
            }

            Divider()

            Text("完成提醒通过 Codex Stop hook 写入 outbox，iPhone 会投递到手机和手表。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(width: 320)
    }
}

private struct GaugeRow: View {
    let title: String
    let window: UsageWindow
    let defaultColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("剩余 \(Int(window.remainingPercent))%")
                    .font(.subheadline.weight(.bold))
            }
            ProgressView(value: window.remainingPercent, total: 100)
                .tint(color)
            HStack {
                Text("已用 \(Int(window.usedPercent))%")
                Spacer()
                Text(window.resetLabel)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    private var color: Color {
        if window.usedPercent >= 90 {
            return .red
        }
        if window.usedPercent >= 80 {
            return .orange
        }
        return defaultColor
    }
}
