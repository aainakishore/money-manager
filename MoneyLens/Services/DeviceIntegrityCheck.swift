import UIKit

/// Lightweight jailbreak/root heuristics. Use as one signal; do not rely solely on it.
public enum DeviceIntegrityCheck {
    public static func runHeuristics() -> [String] {
        var signals: [String] = []

        #if targetEnvironment(macCatalyst)
        // iOS jailbreak path heuristics are not meaningful on macOS.
        #elseif targetEnvironment(simulator)
        signals.append("Running on simulator (integrity check skipped)")
        #else
        let suspiciousPaths = [
            "/Applications/Cydia.app",
            "/Library/MobileSubstrate/MobileSubstrate.dylib",
            "/bin/bash",
            "/usr/sbin/sshd",
            "/etc/apt",
            "/private/var/lib/apt/",
            "/private/var/lib/cydia"
        ]

        for path in suspiciousPaths where FileManager.default.fileExists(atPath: path) {
            signals.append("Suspicious file present: \(path)")
        }

        if let url = URL(string: "cydia://"), UIApplication.shared.canOpenURL(url) {
            signals.append("Cydia URL scheme is reachable")
        }

        // Try writing outside sandbox
        let probePath = "/private/jailbreak_probe.txt"
        do {
            try "probe".write(toFile: probePath, atomically: true, encoding: .utf8)
            try? FileManager.default.removeItem(atPath: probePath)
            signals.append("Sandbox write outside container succeeded")
        } catch {
            // Expected — sandbox prevented write.
        }
        #endif

        return signals
    }

    public static var isLikelyCompromised: Bool {
        !runHeuristics().isEmpty
    }
}

