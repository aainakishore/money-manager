import Foundation
import LocalAuthentication

@MainActor
final class AppLockManager: ObservableObject {
    @Published private(set) var isLocked: Bool
    @Published private(set) var isAuthenticating = false
    @Published var panicLockActive: Bool = false
    @Published var hideSensitiveValues: Bool = false

    private let defaults: UserDefaults
    private let enabledKey = "face_id_lock_enabled"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if defaults.object(forKey: enabledKey) == nil {
            defaults.set(true, forKey: enabledKey)
        }
        self.isLocked = defaults.bool(forKey: enabledKey)
    }

    var isEnabled: Bool {
        get { defaults.bool(forKey: enabledKey) }
        set {
            defaults.set(newValue, forKey: enabledKey)
            isLocked = newValue ? isLocked : false
        }
    }

    func lockIfNeeded() {
        if isEnabled {
            isLocked = true
        }
    }

    func activatePanicLock() {
        panicLockActive = true
        hideSensitiveValues = true
        isLocked = true
    }

    func deactivatePanicLock() {
        panicLockActive = false
    }

    func toggleSensitiveValueRedaction() {
        hideSensitiveValues.toggle()
    }

    func unlock() async {
        guard !isAuthenticating else { return }
        guard isEnabled || panicLockActive else {
            isLocked = false
            return
        }

        isAuthenticating = true
        defer { isAuthenticating = false }

        let context = LAContext()
        context.localizedCancelTitle = "Use app without unlock"

        var error: NSError?
        let policy: LAPolicy = .deviceOwnerAuthentication
        guard context.canEvaluatePolicy(policy, error: &error) else {
            // Authentication unavailable must not bypass an explicitly enabled lock.
            isLocked = true
            return
        }

        do {
            let ok = try await context.evaluatePolicy(
                policy,
                localizedReason: "Unlock MoneyLens financial records"
            )
            isLocked = !ok
        } catch {
            isLocked = true
        }
    }
}

