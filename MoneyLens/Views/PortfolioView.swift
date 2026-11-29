import SwiftUI
import Charts

struct PortfolioView: View {
    @EnvironmentObject private var store: SpendingStore
    @State private var showAddHolding = false

    private var metrics: PortfolioMetrics { store.portfolioMetrics }
    private var tax: TaxPreview { store.portfolioTaxPreview }

    var body: some View {
        NavigationStack {
            MoneyLensScreen {
                VStack(alignment: .leading, spacing: 10) {
                    MoneyLensCard {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Portfolio value")
                                .font(.system(size: 10))
                                .foregroundStyle(MoneyLensTheme.mutedText)
                            Text(AppFormatters.currency(metrics.currentValue))
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(MoneyLensTheme.text)
                            Text("Invested \(AppFormatters.currency(metrics.totalInvested)) · Return \(AppFormatters.currency(metrics.absoluteReturn)) (\(String(format: "%.2f%%", metrics.returnPercent)))")
                                .font(.system(size: 11))
                                .foregroundStyle(metrics.absoluteReturn >= 0 ? MoneyLensTheme.teal : MoneyLensTheme.red)
                        }
                    }

                    MoneyLensCard {
                        VStack(alignment: .leading, spacing: 6) {
                            MoneyLensSectionLabel(title: "Return analytics")
                            HStack {
                                StatPill(label: "XIRR", value: String(format: "%.2f%%", metrics.xirr))
                                StatPill(label: "CAGR", value: String(format: "%.2f%%", metrics.cagr))
                                StatPill(label: "Drawdown", value: String(format: "%.2f%%", metrics.drawdown))
                            }
                            Text("Top holding concentration: \(String(format: "%.1f%%", metrics.concentrationRiskTopHolding))")
                                .font(.system(size: 10))
                                .foregroundStyle(MoneyLensTheme.mutedText)
                        }
                    }

                    MoneyLensCard {
                        VStack(alignment: .leading, spacing: 6) {
                            MoneyLensSectionLabel(title: "Allocation by kind")
                            if metrics.allocationByKind.isEmpty {
                                Text("Add holdings to see allocation.")
                                    .font(.system(size: 11))
                                    .foregroundStyle(MoneyLensTheme.mutedText)
                            } else {
                                ForEach(Array(metrics.allocationByKind.keys), id: \.self) { kind in
                                    let value = metrics.allocationByKind[kind] ?? 0
                                    HStack {
                                        Text(kind.title)
                                            .font(.system(size: 11, weight: .semibold))
                                        Spacer()
                                        Text(AppFormatters.currency(value))
                                            .font(.system(size: 11))
                                    }
                                }
                            }
                        }
                    }

                    MoneyLensCard {
                        VStack(alignment: .leading, spacing: 6) {
                            MoneyLensSectionLabel(title: "Tax preview")
                            Text("STCG: \(AppFormatters.currency(tax.stcg))")
                                .font(.system(size: 11))
                            Text("LTCG: \(AppFormatters.currency(tax.ltcg))")
                                .font(.system(size: 11))
                            if !tax.harvestingOpportunities.isEmpty {
                                Text("Harvesting opportunities")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(MoneyLensTheme.orange)
                                ForEach(tax.harvestingOpportunities, id: \.self) { tip in
                                    Text("- \(tip)")
                                        .font(.system(size: 10))
                                        .foregroundStyle(MoneyLensTheme.mutedText)
                                }
                            }
                        }
                    }

                    MoneyLensCard {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                MoneyLensSectionLabel(title: "Holdings")
                                Spacer()
                                Button {
                                    showAddHolding = true
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundStyle(MoneyLensTheme.teal)
                                }
                            }

                            Text("Verify holdings against broker statements. Earlier versions could import demonstration holdings; no automatic deletion is performed.")
                                .font(.caption).foregroundStyle(.orange)
                            if store.holdings.isEmpty {
                                Text("No holdings yet. Add manually or via CAS parser.")
                                    .font(.system(size: 11))
                                    .foregroundStyle(MoneyLensTheme.mutedText)
                            } else {
                                ForEach(store.holdings) { holding in
                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack {
                                            Text(holding.name)
                                                .font(.system(size: 12, weight: .semibold))
                                                .lineLimit(1)
                                            Spacer()
                                            Text(AppFormatters.currency(holding.currentValue))
                                                .font(.system(size: 12, weight: .semibold))

                                            Button(role: .destructive) {
                                                store.removeHolding(id: holding.id)
                                            } label: {
                                                Image(systemName: "trash")
                                                    .foregroundStyle(MoneyLensTheme.red)
                                            }
                                        }
                                        Text("\(holding.kind.title) · \(holding.units) units · P&L \(String(format: "%.2f%%", holding.pnlPercent))")
                                            .font(.system(size: 10))
                                            .foregroundStyle(holding.pnl >= 0 ? MoneyLensTheme.teal : MoneyLensTheme.red)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Portfolio")
            .sheet(isPresented: $showAddHolding) {
                HoldingEditorSheet()
            }
        }
    }
}

private struct StatPill: View {
    var label: String
    var value: String

    var body: some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(MoneyLensTheme.mutedText)
            Text(value)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(MoneyLensTheme.text)
        }
        .padding(8)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

private struct HoldingEditorSheet: View {
    @EnvironmentObject private var store: SpendingStore
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var kind: HoldingKind = .mutualFund
    @State private var units: Double = 100
    @State private var avgCost: Double = 100
    @State private var price: Double = 110
    @State private var sector = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Holding details") {
                    TextField("Name", text: $name)
                    Picker("Kind", selection: $kind) {
                        ForEach(HoldingKind.allCases) { kind in
                            Text(kind.title).tag(kind)
                        }
                    }
                    TextField("Sector (optional)", text: $sector)
                }

                Section("Numbers") {
                    HStack {
                        Text("Units")
                        Spacer()
                        Text(String(format: "%.0f", units))
                    }
                    Slider(value: $units, in: 1 ... 10_000, step: 1)

                    HStack {
                        Text("Avg cost")
                        Spacer()
                        Text(AppFormatters.currency(Decimal(avgCost)))
                    }
                    Slider(value: $avgCost, in: 1 ... 10_000, step: 1)

                    HStack {
                        Text("Current price")
                        Spacer()
                        Text(AppFormatters.currency(Decimal(price)))
                    }
                    Slider(value: $price, in: 1 ... 10_000, step: 1)
                }
            }
            .navigationTitle("Add Holding")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.addOrUpdate(holding: PortfolioHolding(
                            name: name.isEmpty ? kind.title : name,
                            kind: kind,
                            units: Decimal(units),
                            avgCost: Decimal(avgCost),
                            currentPrice: Decimal(price),
                            purchaseDate: Calendar.current.date(byAdding: .day, value: -365, to: Date()) ?? Date(),
                            sector: sector.isEmpty ? nil : sector
                        ))
                        dismiss()
                    }
                }
            }
        }
    }
}

