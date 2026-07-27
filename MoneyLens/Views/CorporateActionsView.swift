import SwiftUI

struct CorporateActionsView: View {
    @EnvironmentObject private var store: SpendingStore
    @State private var showAdd = false

    var body: some View {
        MoneyLensScreen {
            VStack(alignment: .leading, spacing: 10) {
                MoneyLensCard {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Corporate actions")
                                .font(.system(size: 16, weight: .bold))
                            Text("Splits, bonuses, dividends, mergers")
                                .font(.system(size: 10))
                                .foregroundStyle(MoneyLensTheme.mutedText)
                        }
                        Spacer()
                        Button {
                            showAdd = true
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(MoneyLensTheme.teal)
                        }
                    }
                }

                if store.corporateActions.isEmpty {
                    MoneyLensCard {
                        Text("No corporate actions recorded. Add splits or bonuses to auto-adjust holdings.")
                            .font(.system(size: 11))
                            .foregroundStyle(MoneyLensTheme.mutedText)
                    }
                } else {
                    ForEach(store.corporateActions) { action in
                        MoneyLensCard {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text("\(action.holdingName) · \(action.kind.title)")
                                        .font(.system(size: 12, weight: .semibold))
                                    Spacer()
                                    Text(AppFormatters.shortDate.string(from: action.effectiveDate))
                                        .font(.system(size: 10))
                                        .foregroundStyle(MoneyLensTheme.mutedText)
                                }

                                Text(actionDetails(action))
                                    .font(.system(size: 10))
                                    .foregroundStyle(MoneyLensTheme.mutedText)

                                Button(role: .destructive) {
                                    store.removeCorporateAction(id: action.id)
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundStyle(MoneyLensTheme.red)
                                }
                            }
                        }
                    }

                    Button {
                        store.applyAllCorporateActions()
                    } label: {
                        Label("Apply all to holdings", systemImage: "checkmark.seal.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryMoneyLensButtonStyle())
                }
            }
        }
        .navigationTitle("Corporate Actions")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAdd) {
            CorporateActionEditor()
        }
    }

    private func actionDetails(_ action: CorporateAction) -> String {
        switch action.kind {
        case .split:
            return "Ratio \(action.ratioNumerator):\(action.ratioDenominator)"
        case .bonus:
            return "Bonus \(action.ratioNumerator):\(action.ratioDenominator)"
        case .dividend:
            return "Dividend \(AppFormatters.currency(action.perUnitCashAmount)) per unit"
        case .merger:
            return "Merger note: \(action.note ?? "—")"
        }
    }
}

private struct CorporateActionEditor: View {
    @EnvironmentObject private var store: SpendingStore
    @Environment(\.dismiss) private var dismiss

    @State private var holdingName = ""
    @State private var kind: CorporateActionKind = .split
    @State private var numerator: Double = 2
    @State private var denominator: Double = 1
    @State private var perUnitCash: Double = 0
    @State private var effectiveDate: Date = Date()
    @State private var note: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Action details") {
                    TextField("Holding name", text: $holdingName)
                    Picker("Kind", selection: $kind) {
                        ForEach(CorporateActionKind.allCases) { kind in
                            Text(kind.title).tag(kind)
                        }
                    }
                    DatePicker("Effective date", selection: $effectiveDate, displayedComponents: .date)
                }

                if kind == .split || kind == .bonus {
                    Section("Ratio") {
                        HStack {
                            Text("Numerator")
                            Spacer()
                            Text(String(format: "%.0f", numerator))
                        }
                        Slider(value: $numerator, in: 1 ... 20, step: 1)

                        HStack {
                            Text("Denominator")
                            Spacer()
                            Text(String(format: "%.0f", denominator))
                        }
                        Slider(value: $denominator, in: 1 ... 20, step: 1)
                    }
                }

                if kind == .dividend {
                    Section("Cash per unit") {
                        HStack {
                            Text("Amount")
                            Spacer()
                            Text(AppFormatters.currency(Decimal(perUnitCash)))
                        }
                        Slider(value: $perUnitCash, in: 0 ... 500, step: 1)
                    }
                }

                if kind == .merger {
                    Section("Merger note") {
                        TextField("New name / details", text: $note)
                    }
                }
            }
            .navigationTitle("New action")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.addOrUpdate(corporateAction: CorporateAction(
                            holdingName: holdingName,
                            kind: kind,
                            ratioNumerator: Decimal(numerator),
                            ratioDenominator: Decimal(denominator),
                            perUnitCashAmount: Decimal(perUnitCash),
                            effectiveDate: effectiveDate,
                            note: note.isEmpty ? nil : note
                        ))
                        dismiss()
                    }
                    .disabled(holdingName.isEmpty)
                }
            }
        }
    }
}

