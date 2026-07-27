import Foundation
import UIKit

/// Clipboard guard with TTL auto-clear and per-scope tagging to prevent leaks.
public enum SensitiveClipboardGuard {
    public static func copy(_ value: String, ttlSeconds: TimeInterval = 30, scope: String = "general") {
        let pasteboard = UIPasteboard.general
        pasteboard.setItems(
            [[UIPasteboard.typeAutomatic: value]],
            options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(ttlSeconds)]
        )

        DispatchQueue.main.asyncAfter(deadline: .now() + ttlSeconds) {
            if pasteboard.string == value {
                pasteboard.string = ""
            }
        }

        NotificationCenter.default.post(
            name: .moneyLensClipboardCopied,
            object: nil,
            userInfo: ["scope": scope, "ttl": ttlSeconds]
        )
    }

    public static func clear() {
        UIPasteboard.general.string = ""
    }
}

public extension Notification.Name {
    static let moneyLensClipboardCopied = Notification.Name("MoneyLensClipboardCopied")
}

