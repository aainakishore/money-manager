import SwiftUI

struct AppLockOverlay: View {
    @EnvironmentObject private var lockManager: AppLockManager

    var body: some View {
        ZStack {
            MoneyLensTheme.background.ignoresSafeArea()

            VStack(spacing: 14) {
                Image(systemName: "lock.shield")
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundStyle(MoneyLensTheme.teal)

                Text("MoneyLens Locked")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(MoneyLensTheme.text)

                Text("Authenticate with your device credentials to continue.")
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
                if !lockManager.authenticationError.isEmpty {
                    Text(lockManager.authenticationError).font(.caption).foregroundStyle(.orange)
                        .multilineTextAlignment(.center)
                }
            }

            .padding(16)
            .background(MoneyLensTheme.elevated)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(MoneyLensTheme.border, lineWidth: 0.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .frame(maxWidth: 420)
            .padding(.horizontal, 20)
        }
    }
}

