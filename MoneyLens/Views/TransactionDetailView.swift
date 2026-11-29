import SwiftUI

struct TransactionDetailView: View {
    var transaction: SpendTransaction
    @EnvironmentObject private var store: SpendingStore
    @Environment(\.dismiss) private var dismiss
    @State private var showDelete = false
    @State private var storageError = false

    private var current: SpendTransaction { store.transaction(for: transaction.id) ?? transaction }

    var body: some View {
        MoneyLensScreen {
            VStack(alignment: .leading, spacing: 12) {
                ExpenseEditor(transaction: current, requireDateConfirmation: false) { updated in
                    if store.saveReviewedExpense(updated, replacing: true) { dismiss() }
                    else { storageError = true }
                }
                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Source: \(current.source.title)")
                        Text("Source app: \(current.sourceApp)")
                        if let payment = current.paymentApp { Text("Payment app: \(payment)") }
                        NavigationLink("Merchant insights") {
                            MerchantInsightDetailView(merchant: current.merchant)
                        }
                        Button("Delete expense", role: .destructive) { showDelete = true }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .navigationTitle("Edit expense")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Delete this expense?", isPresented: $showDelete, titleVisibility: .visible) {
            Button("Delete expense", role: .destructive) {
                if store.deleteReviewedExpense(id: transaction.id) { dismiss() }
                else { storageError = true }
            }
        }
        .alert("Could not write to storage", isPresented: $storageError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your existing expense has not been removed or replaced.")
        }
    }
}

/// Shared review UI. Draft changes remain local until the user explicitly saves.
struct ExpenseEditor: View {
    @State private var draft: SpendTransaction
    @State private var confirmedDate: Bool
    @State private var showMismatch = false
    var onSave: (SpendTransaction) -> Void

    init(transaction: SpendTransaction, requireDateConfirmation: Bool, onSave: @escaping (SpendTransaction) -> Void) {
        var initial = transaction
        if initial.merchant.lowercased().hasPrefix("unknown") { initial.merchant = "" }
        _draft = State(initialValue: initial)
        _confirmedDate = State(initialValue: !requireDateConfirmation)
        self.onSave = onSave
    }

    private var subtotal: Decimal { draft.items.reduce(.zero) { $0 + $1.total } }
    private var valid: Bool {
        !draft.merchant.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !draft.merchant.lowercased().hasPrefix("unknown") &&
        draft.amount > 0 && confirmedDate &&
        draft.items.allSatisfy { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && $0.quantity > 0 && $0.unitPrice > 0 }
    }

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("Expense details").font(.headline)
                TextField("Merchant (required)", text: $draft.merchant).textFieldStyle(.roundedBorder)
                DatePicker("Purchase date", selection: $draft.date, displayedComponents: .date)
                Toggle("Purchase date is correct", isOn: $confirmedDate)
                Text("Actual amount paid (₹)").font(.subheadline)
                TextField("Amount", value: $draft.amount, format: .number).keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
                IndiaCategorySelector(category: $draft.category, subcategory: $draft.subcategory)
                if let evidence = draft.receipt {
                    DisclosureGroup("Extracted receipt evidence") {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Profile: \(evidence.adapter)")
                            if let id = evidence.invoiceNumber { Text("Invoice / order: \(id)") }
                            if let value = evidence.subtotal { Text("Subtotal: \(AppFormatters.currency(value))") }
                            if let value = evidence.fees { Text("Fees: \(AppFormatters.currency(value))") }
                            if let value = evidence.discount { Text("Discount: \(AppFormatters.currency(value))") }
                            if let value = evidence.tax { Text("Tax (may already be included): \(AppFormatters.currency(value))") }
                            ForEach(evidence.warnings, id: \.self) { warning in Text(warning).foregroundStyle(.orange) }
                        }.font(.caption).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Text("Extracted evidence is retained as read from the receipt; the reviewed expense above is authoritative.").font(.caption).foregroundStyle(.secondary)
                }
                Divider()
                Text("Items").font(.headline)
                Text("Include pack size in the name, e.g. Persimmon 500 g. Quantity is pack count. Enter the total paid for the entire line.").font(.caption).foregroundStyle(.secondary)
                ForEach($draft.items) { $item in
                    VStack(alignment: .leading, spacing: 8) {
                        TextField("Product name", text: $item.name).textFieldStyle(.roundedBorder)
                        Stepper("Quantity: \(item.quantity)", value: $item.quantity, in: 1...10000)
                        Text("Line total (₹)").font(.caption)
                        TextField("Line total", value: Binding<Decimal>(
                            get: { item.total },
                            set: { item.unitPrice = $0 / Decimal(max(1, item.quantity)) }
                        ), format: .number)
                        .keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
                        IndiaCategorySelector(category: $item.category, subcategory: $item.subcategory)
                        TextField("Comparison name (optional, no pack size)", text: Binding(
                            get: { item.productAlias ?? "" },
                            set: { item.productAlias = $0.isEmpty ? nil : $0 }
                        )).textFieldStyle(.roundedBorder)
                        Text("Use the same comparison name for equivalent products across stores. Pack sizes remain separate.").font(.caption).foregroundStyle(.secondary)
                        Button("Remove item", role: .destructive) {
                            let id = item.id
                            draft.items.removeAll { $0.id == id }
                        }
                    }
                    Divider()
                }
                Button {
                    draft.items.append(LineItem(name: "", quantity: 1, unitPrice: 0, category: draft.category))
                } label: { Label("Add item", systemImage: "plus.circle") }
                Text("Item subtotal: \(AppFormatters.currency(subtotal))")
                Text("Difference (fees / discounts / unitemized): \(AppFormatters.currency(draft.amount - subtotal))")
                    .font(.caption).foregroundStyle(.secondary)
                if !valid { Text("Confirm merchant, date and positive amounts before saving.").font(.caption).foregroundStyle(.orange) }
                Button {
                    if !draft.items.isEmpty && absDecimal(draft.amount - subtotal) > Decimal(string: "0.01")! {
                        showMismatch = true
                    } else { save() }
                } label: {
                    Text("Save expense").frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryMoneyLensButtonStyle()).disabled(!valid)
            }
        }
        .alert("Item totals differ from amount paid", isPresented: $showMismatch) {
            Button("Save with difference") { save() }
            Button("Review again", role: .cancel) {}
        } message: {
            Text("Check for missing items, fees or discounts before accepting the difference.")
        }
    }

    private func absDecimal(_ value: Decimal) -> Decimal { value < 0 ? -value : value }
    private func save() {
        guard valid else { return }
        var updated = draft
        updated.merchant = draft.merchant.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.items = draft.items.map { item in
            var copy = item
            copy.name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
            copy.categoryConfidence = .high
            return copy
        }
        onSave(updated)
    }
}


private struct IndiaCategorySelector: View {
    @Binding var category: SpendCategory
    @Binding var subcategory: String?
    @State private var showPicker = false
    @State private var search = ""
    private var groups: [SpendCategory] {
        SpendCategory.allCases.filter { group in
            search.isEmpty || group.title.localizedCaseInsensitiveContains(search) || group.subcategories.contains { $0.localizedCaseInsensitiveContains(search) }
        }
    }
    var body: some View {
        Button {
            search = ""
            showPicker = true
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(category.title).font(.subheadline).fontWeight(.medium)
                    Text(subcategory ?? "Choose subcategory").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
            }
        }.buttonStyle(.plain)
        .sheet(isPresented: $showPicker) {
            NavigationStack {
                List {
                    ForEach(groups) { group in
                        Section(group.title) {
                            Button("General / unspecified") { choose(group, nil) }
                            ForEach(group.subcategories.filter { search.isEmpty || group.title.localizedCaseInsensitiveContains(search) || $0.localizedCaseInsensitiveContains(search) }, id: \.self) { sub in
                                Button {
                                    choose(group, sub)
                                } label: {
                                    HStack {
                                        Text(sub)
                                        Spacer()
                                        if category == group && subcategory == sub { Image(systemName: "checkmark") }
                                    }
                                }
                            }
                        }
                    }
                }
                .searchable(text: $search, prompt: "Search e.g. FASTag, dal, puja")
                .navigationTitle("Category & subcategory")
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showPicker = false } } }
            }
        }
    }
    private func choose(_ group: SpendCategory, _ sub: String?) {
        category = group
        subcategory = sub
        showPicker = false
    }
}
