import SwiftUI

struct SecurityCenterView: View {
    @EnvironmentObject private var store: SpendingStore
    @EnvironmentObject private var lockManager: AppLockManager

    var body: some View {
        MoneyLensScreen {
            VStack(alignment: .leading, spacing: 10) {
                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 6) {
                        MoneyLensSectionLabel(title: "Lock controls")
                        Toggle("Require Face ID / passcode", isOn: Binding(
                            get: { lockManager.isEnabled },
                            set: { newValue in
                                lockManager.isEnabled = newValue
                                if !newValue { Task { await lockManager.unlock() } }
                            }
                        ))
                        Toggle("Hide sensitive values (redaction)", isOn: $lockManager.hideSensitiveValues)

                        Button(role: .destructive) {
                            lockManager.activatePanicLock()
                        } label: {
                            Label("Activate panic lock", systemImage: "lock.shield.fill")
                        }
                    }
                }

                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 6) {
                        MoneyLensSectionLabel(title: "Consent ledger")
                        if store.consentLedger.isEmpty {
                            Text("No external connections recorded yet.")
                                .font(.system(size: 11))
                                .foregroundStyle(MoneyLensTheme.mutedText)
                        } else {
                            ForEach(store.consentLedger) { record in
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(record.provider)
                                            .font(.system(size: 12, weight: .semibold))
                                        Spacer()
                                        Text(record.isActive ? "Active" : "Revoked")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(record.isActive ? MoneyLensTheme.teal : MoneyLensTheme.red)
                                    }
                                    Text("Scopes: \(record.scopes.joined(separator: ", "))")
                                        .font(.system(size: 10))
                                        .foregroundStyle(MoneyLensTheme.mutedText)
                                    Text("Granted \(AppFormatters.shortDate.string(from: record.grantedAt))")
                                        .font(.system(size: 9))
                                        .foregroundStyle(MoneyLensTheme.mutedText)
                                    if record.isActive {
                                        Button("Revoke") {
                                            store.revokeConsent(id: record.id)
                                        }
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(MoneyLensTheme.red)
                                    }
                                }
                            }
                        }
                    }
                }

                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 6) {
                        MoneyLensSectionLabel(title: "Audit log (latest)")
                        if store.auditEvents.isEmpty {
                            Text("No audit events yet.")
                                .font(.system(size: 11))
                                .foregroundStyle(MoneyLensTheme.mutedText)
                        } else {
                            ForEach(store.auditEvents.suffix(8).reversed()) { event in
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(event.action)
                                        .font(.system(size: 11, weight: .semibold))
                                    Text("\(AppFormatters.shortDate.string(from: event.timestamp)) · \(event.details)")
                                        .font(.system(size: 9))
                                        .foregroundStyle(MoneyLensTheme.mutedText)
                                }
                            }
                        }
                    }
                }

                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 6) {
                        MoneyLensSectionLabel(title: "Device integrity")
                        let signals = store.deviceIntegritySignals
                        if signals.isEmpty {
                            Text("No suspicious signals detected.")
                                .font(.system(size: 11))
                                .foregroundStyle(MoneyLensTheme.teal)
                        } else {
                            ForEach(signals, id: \.self) { signal in
                                Text("- \(signal)")
                                    .font(.system(size: 11))
                                    .foregroundStyle(MoneyLensTheme.orange)
                            }
                        }
                    }
                }

                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 6) {
                        MoneyLensSectionLabel(title: "Clipboard guard")
                        Text("Sensitive copies auto-clear after 30 seconds.")
                            .font(.system(size: 11))
                            .foregroundStyle(MoneyLensTheme.mutedText)
                        Button("Clear clipboard now") {
                            SensitiveClipboardGuard.clear()
                        }
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(MoneyLensTheme.teal)
                    }
                }

                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 6) {
                        MoneyLensSectionLabel(title: "Broker connectors")
                        ForEach(BrokerProvider.allCases) { provider in
                            HStack {
                                Text(provider.title)
                                    .font(.system(size: 12, weight: .semibold))
                                Spacer()
                                Button("Import holdings") {
                                    Task { await store.importHoldingsFromBroker(provider: provider) }
                                }
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(MoneyLensTheme.teal)
                            }
                        }
                        Text("Live connectors will replace mock data once API credentials are configured.")
                            .font(.system(size: 10))
                            .foregroundStyle(MoneyLensTheme.mutedText)
                    }
                }

                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 6) {
                        MoneyLensSectionLabel(title: "Corporate actions")
                        NavigationLink {
                            CorporateActionsView()
                        } label: {
                            HStack {
                                Label("Manage splits / bonuses / dividends", systemImage: "list.bullet.rectangle.fill")
                                    .font(.system(size: 12, weight: .semibold))
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10))
                            }
                            .foregroundStyle(MoneyLensTheme.teal)
                        }
                    }
                }

                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 6) {
                        MoneyLensSectionLabel(title: "Family mode (private sharing)")
                        NavigationLink {
                            FamilyModeView()
                        } label: {
                            HStack {
                                Label("Open family dashboard", systemImage: "person.3.fill")
                                    .font(.system(size: 12, weight: .semibold))
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10))
                            }
                            .foregroundStyle(MoneyLensTheme.teal)
                        }
                    }
                }
            }
        }
        .navigationTitle("Security")
        .navigationBarTitleDisplayMode(.inline)
    }
}

