import SwiftUI

struct AppLockOverlay: View {
    @EnvironmentObject private var lockManager: AppLockManager
    @AppStorage("face_id_lock_enabled") private var faceIDLockEnabled = true

    var body: some View {
        ZStack {
            MoneyLensTheme.background.ignoresSafeArea()

            VStack(spacing: 14) {
                Image(systemName: "faceid")
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundStyle(MoneyLensTheme.teal)

                Text("MoneyLens Locked")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(MoneyLensTheme.text)

                Text("Unlock with Face ID or device passcode to continue.")
                    .font(.system(size: 12))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(MoneyLensTheme.mutedText)

                Button {
                    Task { await lockManager.unlock() }
                } label: {
                    Label(lockManager.isAuthenticating ? "Unlocking..." : "Unlock", systemImage: "lock.open.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryMoneyLensButtonStyle())
                .disabled(lockManager.isAuthenticating)

                Toggle("Require Face ID lock", isOn: $faceIDLockEnabled)
                    .font(.system(size: 11))
                    .tint(MoneyLensTheme.teal)
                    .onChange(of: faceIDLockEnabled) { _, newValue in
                        lockManager.isEnabled = newValue
                        if !newValue {
                            Task { await lockManager.unlock() }
                        }
                    }
            }
            .padding(16)
            .background(MoneyLensTheme.elevated)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(MoneyLensTheme.border, lineWidth: 0.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .padding(.horizontal, 20)
        }
    }
}

