import Foundation

@MainActor
final class CodexRelayProcess {
    private var process: Process?
    private let scriptPath = RelayScriptPath.resolve("codex-watch-relay.mjs")

    func startIfNeeded() {
        if let process, process.isRunning {
            return
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["node", scriptPath]
        process.standardOutput = nil
        process.standardError = nil

        do {
            try process.run()
            self.process = process
        } catch {
            NSLog("Unable to start Codex Watch relay: \(error.localizedDescription)")
        }
    }
}

private enum RelayScriptPath {
    static func resolve(_ fileName: String) -> String {
        let environment = ProcessInfo.processInfo.environment
        if let explicit = environment["CODEX_WATCH_RELAY_HELPER"], !explicit.isEmpty {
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
