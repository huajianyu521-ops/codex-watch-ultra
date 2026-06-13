import Foundation

struct CodexRateLimitsProbe {
    private let helperPath = HelperPath.resolve("codex-rate-limits.mjs")

    func fetchSnapshot() async throws -> CodexUsageSnapshot {
        let data = try await runHelper()
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let raw = try decoder.decode(RawProbeSnapshot.self, from: data)
        return raw.toSnapshot()
    }

    private func runHelper() async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            let stdout = Pipe()
            let stderr = Pipe()

            process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            process.arguments = ["node", helperPath]
            process.standardOutput = stdout
            process.standardError = stderr

            do {
                try process.run()
            } catch {
                continuation.resume(throwing: error)
                return
            }

            DispatchQueue.global(qos: .userInitiated).async {
                process.waitUntilExit()
                let output = stdout.fileHandleForReading.readDataToEndOfFile()
                if process.terminationStatus == 0 {
                    continuation.resume(returning: output)
                } else {
                    let errorData = stderr.fileHandleForReading.readDataToEndOfFile()
                    let message = String(data: errorData + output, encoding: .utf8) ?? "Codex helper failed"
                    continuation.resume(throwing: ProbeError.helperFailed(message))
                }
            }
        }
    }

    enum ProbeError: LocalizedError {
        case helperFailed(String)

        var errorDescription: String? {
            switch self {
            case .helperFailed(let message):
                message
            }
        }
    }
}

private enum HelperPath {
    static func resolve(_ fileName: String) -> String {
        let environment = ProcessInfo.processInfo.environment
        if let explicit = environment["CODEX_WATCH_RATE_LIMITS_HELPER"], !explicit.isEmpty {
            return explicit
        }
        if let projectDir = environment["CODEX_WATCH_PROJECT_DIR"], !projectDir.isEmpty {
            return URL(fileURLWithPath: projectDir)
                .appendingPathComponent("mac-helper")
                .appendingPathComponent(fileName)
                .path
        }

        let cwdPath = FileManager.default.currentDirectoryPath
        let candidates = [
            URL(fileURLWithPath: cwdPath).appendingPathComponent("mac-helper").appendingPathComponent(fileName),
            Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("mac-helper").appendingPathComponent(fileName)
        ]

        return candidates.first { FileManager.default.fileExists(atPath: $0.path) }?.path
            ?? "mac-helper/\(fileName)"
    }
}

private struct RawProbeSnapshot: Decodable {
    let capturedAt: Date
    let account: RawAccount
    let codex: RawCodex

    func toSnapshot() -> CodexUsageSnapshot {
        let primary = codex.primary.toUsageWindow(kind: .primary5h)
        let secondary = codex.secondary.toUsageWindow(kind: .secondary7d)
        let creditsBalance = codex.credits?.balance ?? "0"
        let codexPlan = codex.planType?.lowercased()
        let planLabel = codexPlan == "pro" ? "Codex Pro" : "Codex \(codex.planType ?? account.planType ?? "Plan")"

        return CodexUsageSnapshot(
            planLabel: planLabel,
            accountPlanType: account.planType,
            codexPlanType: codex.planType,
            primary: primary,
            secondary: secondary,
            creditsLabel: "credits \(creditsBalance)",
            rateLimitReachedType: codex.rateLimitReachedType,
            capturedAt: capturedAt,
            sourceHost: Host.current().localizedName ?? "Mac",
            latestTaskStatus: nil
        )
    }
}

private struct RawAccount: Decodable {
    let planType: String?
}

private struct RawCodex: Decodable {
    let planType: String?
    let primary: RawWindow
    let secondary: RawWindow
    let credits: RawCredits?
    let rateLimitReachedType: String?
}

private struct RawWindow: Decodable {
    let usedPercent: Double
    let remainingPercent: Double
    let windowDurationMins: Int
    let resetsAt: TimeInterval?

    func toUsageWindow(kind: UsageWindow.Kind) -> UsageWindow {
        UsageWindow(
            id: kind,
            usedPercent: usedPercent,
            remainingPercent: remainingPercent,
            windowDurationMins: windowDurationMins,
            resetsAt: resetsAt.map { Date(timeIntervalSince1970: $0) }
        )
    }
}

private struct RawCredits: Decodable {
    let balance: String
}
