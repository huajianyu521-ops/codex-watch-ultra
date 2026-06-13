import SwiftUI

struct CodexUsageWatchView: View {
    let snapshot: CodexUsageSnapshot
    let isRefreshing: Bool
    let errorMessage: String?
    let refresh: () async -> Void

    var body: some View {
        GeometryReader { proxy in
            let metrics = WatchLayoutMetrics(size: proxy.size)

            ZStack {
                Color.black.ignoresSafeArea()

                ScrollView(.vertical) {
                    VStack(alignment: .leading, spacing: metrics.sectionSpacing) {
                        header(metrics)

                        VStack(spacing: metrics.cardSpacing) {
                            UsageBarModule(window: snapshot.primary, defaultAccent: .green, metrics: metrics)
                            UsageBarModule(window: snapshot.secondary, defaultAccent: .orange, metrics: metrics)
                        }

                        bottomStrip(metrics)
                    }
                    .padding(.horizontal, metrics.horizontalPadding)
                    .padding(.top, metrics.topPadding)
                    .padding(.bottom, metrics.bottomPadding)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .topLeading)
                }
                .scrollIndicators(.hidden)
            }
        }
    }

    private func header(_ metrics: WatchLayoutMetrics) -> some View {
        HStack(alignment: .center, spacing: 6) {
            VStack(alignment: .leading, spacing: 1) {
                Text(snapshot.planLabel)
                    .font(.system(size: metrics.planSize, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .allowsTightening(true)

                Text("Pro 额度仪表盘")
                    .font(.system(size: metrics.captionSize, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.58))
                    .lineLimit(1)
            }
            .layoutPriority(1)

            Spacer(minLength: 4)

            Text("ULTRA")
                .font(.system(size: metrics.badgeSize, weight: .bold, design: .monospaced))
                .foregroundStyle(.black)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(Color.green)
                .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))

            Button {
                Task { await refresh() }
            } label: {
                Image(systemName: isRefreshing ? "arrow.triangle.2.circlepath" : "arrow.clockwise")
                    .font(.system(size: metrics.iconSize, weight: .bold))
                    .foregroundStyle(.white.opacity(0.9))
                    .frame(width: metrics.buttonSize, height: metrics.buttonSize)
                    .background(Circle().fill(Color.white.opacity(0.09)))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("刷新 Codex 用量")
        }
    }

    private func bottomStrip(_ metrics: WatchLayoutMetrics) -> some View {
        VStack(spacing: metrics.bottomSpacing) {
            Divider().overlay(.white.opacity(0.14))

            HStack(spacing: 5) {
                Image(systemName: statusIcon)
                    .foregroundStyle(statusColor)
                    .font(.system(size: metrics.statusSize, weight: .semibold))

                Text(taskStatusText)
                    .foregroundStyle(statusColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .truncationMode(.tail)
                    .layoutPriority(1)

                Spacer(minLength: 4)

                Text(snapshot.creditsLabel)
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .font(.system(size: metrics.statusSize, weight: .semibold, design: .rounded))

            HStack(spacing: 4) {
                Text(errorMessage ?? snapshot.lastSyncLabel)
                    .foregroundStyle(errorMessage == nil ? .white.opacity(0.48) : .red)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)

                Spacer(minLength: 4)

                Text(isRefreshing ? "刷新中" : "刷新")
                    .lineLimit(1)
            }
            .font(.system(size: metrics.footnoteSize, weight: .medium, design: .rounded))
            .foregroundStyle(.white.opacity(0.48))
        }
    }

    private var statusIcon: String {
        errorMessage == nil ? "checkmark.circle.fill" : "exclamationmark.triangle.fill"
    }

    private var statusColor: Color {
        errorMessage == nil ? .green : .red
    }

    private var taskStatusText: String {
        if errorMessage != nil {
            return "读取失败"
        }
        if snapshot.latestTaskStatus == nil {
            return "等待完成"
        }
        return snapshot.taskStatusLabel
    }
}

private struct UsageBarModule: View {
    let window: UsageWindow
    let defaultAccent: Color
    let metrics: WatchLayoutMetrics

    var body: some View {
        VStack(alignment: .leading, spacing: metrics.cardInnerSpacing) {
            HStack(alignment: .lastTextBaseline, spacing: 5) {
                Text(windowTitle)
                    .font(.system(size: metrics.windowTitleSize, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.88))
                    .lineLimit(1)

                Spacer(minLength: 5)

                Text("剩余")
                    .font(.system(size: metrics.captionSize, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.55))

                Text("\(Int(window.remainingPercent))%")
                    .font(.system(size: metrics.percentSize, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .monospacedDigit()
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
            }

            SegmentedUsageBar(value: window.remainingPercent / 100, accent: accent)
                .frame(height: metrics.barHeight)

            HStack(spacing: 4) {
                Text("已用 \(Int(window.usedPercent))%")

                Spacer(minLength: 4)

                Text(compactResetLabel)
            }
            .font(.system(size: metrics.secondarySize, weight: .semibold, design: .rounded))
            .foregroundStyle(.white.opacity(0.62))
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .allowsTightening(true)
        }
        .padding(metrics.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.white.opacity(0.055))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                )
        )
    }

    private var windowTitle: String {
        switch window.id {
        case .primary5h:
            "5小时"
        case .secondary7d:
            "7天"
        }
    }

    private var compactResetLabel: String {
        guard let resetsAt = window.resetsAt else {
            return "重置未知"
        }

        let interval = resetsAt.timeIntervalSinceNow
        if interval > 0, interval < 24 * 60 * 60 {
            let hours = Int(interval) / 3600
            let minutes = (Int(interval) % 3600) / 60
            return String(format: "%d:%02d 后", hours, minutes)
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "E HH:mm"
        return formatter.string(from: resetsAt)
    }

    private var accent: Color {
        if window.usedPercent >= 90 {
            return .red
        }
        if window.usedPercent >= 80 {
            return .orange
        }
        return defaultAccent
    }
}

private struct SegmentedUsageBar: View {
    let value: Double
    let accent: Color

    var body: some View {
        GeometryReader { proxy in
            let segmentCount = 18
            let gap: CGFloat = 2
            let segmentWidth = max(1, (proxy.size.width - CGFloat(segmentCount - 1) * gap) / CGFloat(segmentCount))
            let activeSegments = max(0, min(segmentCount, Int((value * Double(segmentCount)).rounded())))

            HStack(spacing: gap) {
                ForEach(0..<segmentCount, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(index < activeSegments ? accent : Color.white.opacity(0.12))
                        .frame(width: segmentWidth)
                }
            }
        }
    }
}

private struct WatchLayoutMetrics {
    let size: CGSize

    private var isTight: Bool {
        size.height < 230 || size.width < 190
    }

    var horizontalPadding: CGFloat { isTight ? 11 : 13 }
    var topPadding: CGFloat { isTight ? 6 : 8 }
    var bottomPadding: CGFloat { isTight ? 7 : 9 }
    var sectionSpacing: CGFloat { isTight ? 6 : 7 }
    var cardSpacing: CGFloat { isTight ? 5 : 6 }
    var cardPadding: CGFloat { isTight ? 7 : 8 }
    var cardInnerSpacing: CGFloat { isTight ? 4 : 5 }
    var bottomSpacing: CGFloat { isTight ? 4 : 5 }
    var barHeight: CGFloat { isTight ? 8 : 9 }
    var planSize: CGFloat { isTight ? 13 : 14 }
    var percentSize: CGFloat { isTight ? 19 : 20 }
    var windowTitleSize: CGFloat { isTight ? 11 : 12 }
    var secondarySize: CGFloat { isTight ? 8.5 : 9 }
    var statusSize: CGFloat { isTight ? 8.5 : 9 }
    var footnoteSize: CGFloat { isTight ? 8 : 8.5 }
    var captionSize: CGFloat { isTight ? 8.5 : 9 }
    var badgeSize: CGFloat { isTight ? 7.5 : 8 }
    var iconSize: CGFloat { isTight ? 10 : 11 }
    var buttonSize: CGFloat { isTight ? 21 : 23 }
}
