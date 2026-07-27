import Charts
import SwiftUI

struct NetWorthManagerView: View {
    @EnvironmentObject private var store: SpendingStore

    @State private var showAddAsset = false
    @State private var showAddLiability = false

    var body: some View {
        MoneyLensScreen {
            VStack(alignment: .leading, spacing: 10) {
                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(AppFormatters.currency(store.currentNetWorth))
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(store.currentNetWorth >= 0 ? MoneyLensTheme.teal : MoneyLensTheme.red)
                        Text("Assets \(AppFormatters.currency(store.totalAssets)) · Liabilities \(AppFormatters.currency(store.totalLiabilities))")
                            .font(.system(size: 11))
                            .foregroundStyle(MoneyLensTheme.mutedText)
                    }
                }

                NetWorthTimelineChart(snapshots: store.netWorthTimeline())

                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            MoneyLensSectionLabel(title: "Assets")
                            Spacer()
                            Button {
                                showAddAsset = true
                            } label: {
                                Image(systemName: "plus.circle.fill")
                                    .foregroundStyle(MoneyLensTheme.teal)
                            }
                        }

                        if store.assetAccounts.isEmpty {
                            Text("No accounts yet. Add bank, wallet, MF, or stocks balances to power net worth.")
                                .font(.system(size: 11))
                                .foregroundStyle(MoneyLensTheme.mutedText)
                        } else {
                            ForEach(store.assetAccounts) { asset in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(asset.name)
                                            .font(.system(size: 12, weight: .semibold))
                                        Text(asset.kind.title)
                                            .font(.system(size: 10))
                                            .foregroundStyle(MoneyLensTheme.mutedText)
                                    }
                                    Spacer()
                                    Text(AppFormatters.currency(asset.balance))
                                        .font(.system(size: 12, weight: .semibold))

                                    Button(role: .destructive) {
                                        store.removeAsset(id: asset.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .foregroundStyle(MoneyLensTheme.red)
                                    }
                                }
                            }
                        }
                    }
                }

                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            MoneyLensSectionLabel(title: "Liabilities")
                            Spacer()
                            Button {
                                showAddLiability = true
                            } label: {
                                Image(systemName: "plus.circle.fill")
                                    .foregroundStyle(MoneyLensTheme.teal)
                            }
                        }

                        if store.liabilityAccounts.isEmpty {
                            Text("No liabilities yet. Add credit cards or loans to see EMI burden.")
                                .font(.system(size: 11))
                                .foregroundStyle(MoneyLensTheme.mutedText)
                        } else {
                            ForEach(store.liabilityAccounts) { liability in
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(liability.name)
                                            .font(.system(size: 12, weight: .semibold))
                                        Spacer()
                                        Text(AppFormatters.currency(liability.outstanding))
                                            .font(.system(size: 12, weight: .semibold))

                                        Button(role: .destructive) {
                                            store.removeLiability(id: liability.id)
                                        } label: {
                                            Image(systemName: "trash")
                                                .foregroundStyle(MoneyLensTheme.red)
                                        }
                                    }
                                    Text("EMI \(AppFormatters.currency(liability.emiAmount)) on day \(liability.emiDayOfMonth) · Interest burden ~\(AppFormatters.currency(liability.monthlyInterestBurden))/mo")
                                        .font(.system(size: 10))
                                        .foregroundStyle(MoneyLensTheme.mutedText)
                                }
                            }
                        }
                    }
                }

                Button {
                    store.captureNetWorthSnapshot()
                } label: {
                    Label("Capture net worth snapshot", systemImage: "camera.viewfinder")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryMoneyLensButtonStyle())
            }
        }
        .navigationTitle("Net Worth")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAddAsset) {
            AssetEditorSheet()
        }
        .sheet(isPresented: $showAddLiability) {
            LiabilityEditorSheet()
        }
    }
}

private struct NetWorthTimelineChart: View {
    var snapshots: [NetWorthSnapshot]

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 6) {
                MoneyLensSectionLabel(title: "Net worth timeline")

                if snapshots.count < 2 {
                    Text("Capture more snapshots to build a timeline.")
                        .font(.system(size: 11))
                        .foregroundStyle(MoneyLensTheme.mutedText)
                } else {
                    Chart(snapshots) { snapshot in
                        LineMark(
                            x: .value("Date", snapshot.date),
                            y: .value("Net worth", snapshot.netWorth.doubleValue)
                        )
                        .foregroundStyle(MoneyLensTheme.teal)

                        AreaMark(
                            x: .value("Date", snapshot.date),
                            y: .value("Net worth", snapshot.netWorth.doubleValue)
                        )
                        .foregroundStyle(MoneyLensTheme.teal.opacity(0.18))
                    }
                    .frame(height: 160)
                }
            }
        }
    }
}

private struct AssetEditorSheet: View {
    @EnvironmentObject private var store: SpendingStore
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var kind: AccountKind = .bank
    @State private var balance: Double = 10_000

    var body: some View {
        NavigationStack {
            Form {
                Section("Asset details") {
                    TextField("Account name", text: $name)
                    Picker("Type", selection: $kind) {
                        ForEach(AccountKind.allCases) { kind in
                            Text(kind.title).tag(kind)
                        }
                    }
                    HStack {
                        Text("Balance")
                        Spacer()
                        Text(AppFormatters.currency(Decimal(balance)))
                            .font(.system(size: 12, weight: .semibold))
                    }
                    Slider(value: $balance, in: 0 ... 5_000_000, step: 500)
                }
            }
            .navigationTitle("Add Asset")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.addOrUpdate(asset: AssetAccount(
                            name: name.isEmpty ? kind.title : name,
                            kind: kind,
                            balance: Decimal(balance)
                        ))
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct LiabilityEditorSheet: View {
    @EnvironmentObject private var store: SpendingStore
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var kind: LiabilityKind = .creditCard
    @State private var outstanding: Double = 50_000
    @State private var emi: Double = 5_000
    @State private var dayOfMonth: Double = 5
    @State private var annualInterest: Double = 12

    var body: some View {
        NavigationStack {
            Form {
                Section("Liability details") {
                    TextField("Name", text: $name)
                    Picker("Type", selection: $kind) {
                        ForEach(LiabilityKind.allCases) { kind in
                            Text(kind.title).tag(kind)
                        }
                    }
                    HStack {
                        Text("Outstanding")
                        Spacer()
                        Text(AppFormatters.currency(Decimal(outstanding)))
                            .font(.system(size: 12, weight: .semibold))
                    }
                    Slider(value: $outstanding, in: 0 ... 10_000_000, step: 1_000)

                    HStack {
                        Text("EMI")
                        Spacer()
                        Text(AppFormatters.currency(Decimal(emi)))
                            .font(.system(size: 12, weight: .semibold))
                    }
                    Slider(value: $emi, in: 0 ... 200_000, step: 500)

                    HStack {
                        Text("Day of month")
                        Spacer()
                        Text("\(Int(dayOfMonth))")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    Slider(value: $dayOfMonth, in: 1 ... 28, step: 1)

                    HStack {
                        Text("Annual interest %")
                        Spacer()
                        Text(String(format: "%.1f%%", annualInterest))
                            .font(.system(size: 12, weight: .semibold))
                    }
                    Slider(value: $annualInterest, in: 0 ... 30, step: 0.25)
                }
            }
            .navigationTitle("Add Liability")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.addOrUpdate(liability: LiabilityAccount(
                            name: name.isEmpty ? kind.title : name,
                            kind: kind,
                            outstanding: Decimal(outstanding),
                            emiAmount: Decimal(emi),
                            emiDayOfMonth: Int(dayOfMonth),
                            annualInterestRate: Decimal(annualInterest)
                        ))
                        dismiss()
                    }
                }
            }
        }
    }
}

