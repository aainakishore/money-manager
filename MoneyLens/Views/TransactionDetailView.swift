import SwiftUI
import PhotosUI
import UIKit
import ImageIO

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
                if store.isAwaitingUPIConfirmation(current) {
                    MoneyLensCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Awaiting UPI confirmation").font(.headline)
                            Text("If your UPI app shows success, mark this payment paid.").font(.footnote)
                            Button("Mark paid") {
                                if store.markPendingConfirmed(current.id) { dismiss() }
                                else { storageError = true }
                            }.buttonStyle(PrimaryMoneyLensButtonStyle())
                        }
                    }
                }
                MerchantIconEditor(merchant: current.merchant, category: current.category)
                ExpenseEditor(transaction: current, requireDateConfirmation: false) { updated in
                    if store.saveReviewedExpense(updated, replacing: true) { dismiss() }
                    else { storageError = true }
                }
                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Source: \(current.source.title)")
                        Text("Source app: \(current.sourceApp)")
                        if let payment = current.paymentApp { Text("Payment app: \(payment)") }
                        if !current.isCredit {
                            NavigationLink("Merchant insights") {
                                MerchantInsightDetailView(merchant: current.merchant)
                            }
                        }
                        Button("Delete transaction", role: .destructive) { showDelete = true }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .navigationTitle(current.isCredit ? "Edit credit" : "Edit expense")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Delete this transaction?", isPresented: $showDelete, titleVisibility: .visible) {
            Button("Delete transaction", role: .destructive) {
                if store.deleteReviewedExpense(id: transaction.id) { dismiss() }
                else { storageError = true }
            }
        }
        .alert("Could not write to storage", isPresented: $storageError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.transactionWriteError ?? "Your existing expense has not been removed or replaced.")
        }
    }
}

/// Shared review UI. Draft changes remain local until the user explicitly saves.
struct ExpenseEditor: View {
    @EnvironmentObject private var store: SpendingStore
    @State private var localDraft: SpendTransaction
    @State private var localDateConfirmation: Bool
    @State private var showMismatch = false
    @FocusState private var editingField: Bool
    var onSave: (SpendTransaction) -> Void
    private let retainedDraft: Binding<SpendTransaction>?
    private let retainedDateConfirmation: Binding<Bool>?
    private let retainedAmountText: Binding<String>?

    init(
        transaction: SpendTransaction,
        requireDateConfirmation: Bool,
        retainedDraft: Binding<SpendTransaction>? = nil,
        retainedDateConfirmation: Binding<Bool>? = nil,
        retainedAmountText: Binding<String>? = nil,
        onSave: @escaping (SpendTransaction) -> Void
    ) {
        var initial = transaction
        if initial.merchant.lowercased().hasPrefix("unknown") { initial.merchant = "" }
        _localDraft = State(initialValue: initial)
        _localDateConfirmation = State(initialValue: !requireDateConfirmation)
        self.retainedDraft = retainedDraft
        self.retainedDateConfirmation = retainedDateConfirmation
        self.retainedAmountText = retainedAmountText
        self.onSave = onSave
    }

    private var draftBinding: Binding<SpendTransaction> { retainedDraft ?? $localDraft }
    private var dateConfirmation: Binding<Bool> { retainedDateConfirmation ?? $localDateConfirmation }
    private var draft: SpendTransaction {
        get { draftBinding.wrappedValue }
        nonmutating set { draftBinding.wrappedValue = newValue }
    }

    private static func parseDraftAmount(_ text: String) -> Decimal {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let separator = Locale.current.decimalSeparator ?? "."
        let parts = value.components(separatedBy: separator)
        guard parts.count <= 2, parts.allSatisfy({ $0.unicodeScalars.allSatisfy(CharacterSet.decimalDigits.contains) }) else { return 0 }
        return Decimal(string: value, locale: .current) ?? 0
    }

    private var subtotal: Decimal { draft.items.reduce(.zero) { $0 + $1.total } }
    private var topUps: [SpendTransaction] {
        store.transactions.filter { $0.isLiteTopUp && $0.id != draft.id &&
            ($0.id == draft.liteFundingID || ($0.date <= draft.date && remaining($0) > 0)) }
    }

    private func remaining(_ topUp: SpendTransaction) -> Decimal {
        UPILiteLedger.remaining(for: topUp, in: store.transactions, excluding: draft.id)
    }

    private var transactionType: Binding<String> {
        Binding {
            draft.creditKind?.rawValue ?? (draft.isLiteTopUp ? "UPI Lite top-up" : "Debit / expense")
        } set: { value in
            draft.creditKind = CreditKind(rawValue: value)
            draft.liteTopUp = value == "UPI Lite top-up" ? true : nil
            if draft.isCredit || draft.isLiteTopUp { draft.liteFundingID = nil }
        }
    }

    private var valid: Bool {
        !draft.merchant.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !draft.merchant.lowercased().hasPrefix("unknown") &&
        draft.amount > 0 && dateConfirmation.wrappedValue &&
        draft.items.allSatisfy { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && $0.quantity > 0 && $0.unitPrice > 0 }
    }

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("Transaction details").font(.headline)
                if draft.source == .manual && draft.receipt == nil && draft.items.isEmpty {
                    Picker("Transaction type", selection: transactionType) {
                        Text("Debit / expense").tag("Debit / expense")
                        Text("UPI Lite top-up").tag("UPI Lite top-up")
                        ForEach(CreditKind.allCases, id: \.self) { kind in
                            Text(kind.rawValue).tag(kind.rawValue)
                        }
                    }
                }
                Text(draft.isCredit ? "Received from" : draft.isLiteTopUp ? "Bank or wallet label" : "Merchant").font(.subheadline.weight(.medium)).foregroundStyle(MoneyLensTheme.mutedText)
                TextField(draft.isCredit ? "Payer or merchant name" : draft.isLiteTopUp ? "e.g. UPI Lite" : "Merchant name", text: draftBinding.merchant).moneyLensField().focused($editingField)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Transaction date").font(.subheadline.weight(.medium)).foregroundStyle(MoneyLensTheme.mutedText)
                    DatePicker("Transaction date", selection: draftBinding.date, displayedComponents: .date)
                        .labelsHidden().datePickerStyle(.compact)
                }
                Toggle("Transaction date is correct", isOn: dateConfirmation)
                Text(draft.isCredit ? "Amount received (₹)" : draft.isLiteTopUp ? "Amount loaded (₹)" : "Actual amount paid (₹)").font(.subheadline)
                if let retainedAmountText {
                    TextField("Amount", text: Binding(
                        get: { retainedAmountText.wrappedValue },
                        set: { text in
                            retainedAmountText.wrappedValue = text
                            draft.amount = Self.parseDraftAmount(text)
                        }
                    )).keyboardType(.decimalPad).moneyLensField().focused($editingField)
                } else {
                    TextField("Amount", value: draftBinding.amount, format: .number).keyboardType(.decimalPad).moneyLensField().focused($editingField)
                }
                if draft.isLiteTopUp {
                    Text("Recorded as a bank debit. Purchases funded by this balance count toward spending when you make them.").font(.footnote)
                }
                if !draft.isCredit && !draft.isLiteTopUp {
                    if !topUps.isEmpty {
                        Picker("Paid from", selection: draftBinding.liteFundingID) {
                            Text("Bank / other").tag(nil as UUID?)
                            ForEach(topUps) { topUp in
                                Text("\(topUp.merchant) · \(AppFormatters.shortDate.string(from: topUp.date)) · \(AppFormatters.currency(remaining(topUp))) left")
                                    .tag(Optional(topUp.id))
                            }
                        }
                        if draft.liteFundingID != nil {
                            Text("Linked to a UPI Lite top-up. No new bank debit.").font(.footnote)
                        }
                    }
                    IndiaCategorySelector(category: draftBinding.category, subcategory: draftBinding.subcategory)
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
                    Text("Items (optional)").font(.headline)
                    Text("Include pack size in the name, e.g. Persimmon 500 g. Quantity is pack count. Enter the total paid for the entire line.").font(.caption).foregroundStyle(.secondary)
                    ForEach(draftBinding.items) { $item in
                        VStack(alignment: .leading, spacing: 8) {
                            TextField("Product name", text: $item.name).moneyLensField()
                            Stepper("Quantity: \(item.quantity)", value: $item.quantity, in: 1...10000)
                            Text("Line total (₹)").font(.caption)
                            TextField("Line total", value: Binding<Decimal>(
                                get: { item.total },
                                set: { item.unitPrice = $0 / Decimal(max(1, item.quantity)) }
                            ), format: .number)
                            .keyboardType(.decimalPad).moneyLensField()
                            IndiaCategorySelector(category: $item.category, subcategory: $item.subcategory)
                            Text("Comparison name (optional)").font(.caption).foregroundStyle(MoneyLensTheme.mutedText)
                            TextField("Canonical product name", text: Binding(
                                get: { item.productAlias ?? "" },
                                set: { item.productAlias = $0.isEmpty ? nil : $0 }
                            )).moneyLensField()
                            Text("Use the same comparison name for equivalent products across stores. Pack sizes remain separate.").font(.caption).foregroundStyle(.secondary)
                            Button("Remove item", role: .destructive) {
                                let id = item.id
                                draft.items.removeAll { $0.id == id }
                            }
                        }
                        .padding(12)
                        .background(MoneyLensTheme.background, in: RoundedRectangle(cornerRadius: 12))
                    }
                    Button {
                        draft.items.append(LineItem(name: "", quantity: 1, unitPrice: 0, category: draft.category))
                    } label: { Label("Add item", systemImage: "plus.circle") }
                    if draft.items.isEmpty {
                        Text("No items added. The full amount will be recorded under the selected category.")
                            .font(.caption).foregroundStyle(.secondary)
                    } else {
                        Text("Item subtotal: \(AppFormatters.currency(subtotal))")
                        Text("Difference (fees / discounts / unitemized): \(AppFormatters.currency(draft.amount - subtotal))")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                if !valid { Text("Confirm the name, date and positive amounts before saving.").font(.caption).foregroundStyle(.orange) }
                Button {
                    editingField = false
                    if !draft.items.isEmpty && absDecimal(draft.amount - subtotal) > Decimal(string: "0.01")! {
                        showMismatch = true
                    } else { save() }
                } label: {
                    Text(draft.isCredit ? "Save credit" : "Save expense").frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryMoneyLensButtonStyle()).disabled(!valid)
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { editingField = false; UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }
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
        if updated.isCredit || updated.isLiteTopUp {
            updated.category = .other
            updated.subcategory = nil
        }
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
    @EnvironmentObject private var store: SpendingStore
    @State private var newName = ""
    @State private var newParent: SpendCategory = .other
    @State private var creationError = ""
    private var groups: [SpendCategory] {
        SpendCategory.allCases.filter { group in
            search.isEmpty || group.title.localizedCaseInsensitiveContains(search) || store.subcategories(for: group).contains { $0.localizedCaseInsensitiveContains(search) }
        }
    }
    var body: some View {
        Button {
            search = ""
            newName = ""
            newParent = category
            creationError = ""
            showPicker = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: category.symbolName).foregroundStyle(category.tint).frame(width: 26)
                VStack(alignment: .leading, spacing: 3) {
                    Text(category.title).font(.subheadline).fontWeight(.medium)
                    Text(subcategory ?? "Choose subcategory").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(MoneyLensTheme.mutedText)
            }.padding(12).frame(minHeight: 50)
                .background(MoneyLensTheme.background, in: RoundedRectangle(cornerRadius: 10))
                .contentShape(Rectangle())
        }.buttonStyle(.plain)
        .sheet(isPresented: $showPicker) {
            NavigationStack {
                List {
                    Section("Custom category label") {
                        Picker("Parent category", selection: $newParent) {
                            ForEach(SpendCategory.allCases) { group in Text(group.title).tag(group) }
                        }
                        TextField("New subcategory name", text: $newName)
                        Button("Create and select") {
                            do { let created = try store.addCustomSubcategory(newName, under: newParent); choose(newParent, created) }
                            catch { creationError = error.localizedDescription }
                        }.disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        if !creationError.isEmpty { Text(creationError).foregroundStyle(.orange).font(.caption) }
                    }
                    ForEach(groups) { group in
                        Section(group.title) {
                            Button("General / unspecified") { choose(group, nil) }
                            ForEach(store.subcategories(for: group).filter { search.isEmpty || group.title.localizedCaseInsensitiveContains(search) || $0.localizedCaseInsensitiveContains(search) }, id: \.self) { sub in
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


/// A picked image is downsampled and center-cropped locally. Only the tiny JPEG is stored.
private struct MerchantIconEditor: View {
    var merchant: String
    var category: SpendCategory
    @EnvironmentObject private var store: SpendingStore
    @State private var selection: PhotosPickerItem?
    @State private var preview: Data?
    @State private var status = ""
    @State private var busy = false

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    if let preview, let image = UIImage(data: preview) {
                        Image(uiImage: image).resizable().scaledToFill().frame(width: 56, height: 56).clipShape(RoundedRectangle(cornerRadius: 12))
                    } else { MerchantIconView(merchant: merchant, category: category, size: 56) }
                    VStack(alignment: .leading) {
                        Text("Merchant icon").font(.headline)
                        Text(merchant).font(.caption).foregroundStyle(.secondary)
                    }
                }
                PhotosPicker(selection: $selection, matching: .images) { Label("Choose logo from Photos", systemImage: "photo") }.disabled(busy)
                if preview != nil {
                    Button("Save icon for this merchant") {
                        do { try store.saveMerchantIcon(preview, for: merchant); preview = nil; status = "Icon saved." }
                        catch { status = error.localizedDescription }
                    }
                    Button("Discard preview") { preview = nil }
                }
                if store.merchantIcon(for: merchant) != nil {
                    Button("Remove custom icon", role: .destructive) {
                        do { try store.saveMerchantIcon(nil, for: merchant); preview = nil; status = "Default icon restored." }
                        catch { status = error.localizedDescription }
                    }
                }
                Text("Center crop preview. Applies to existing and future purchases with the same merchant name.").font(.caption).foregroundStyle(.secondary)
                if !status.isEmpty { Text(status).font(.caption) }
            }
        }
        .onChange(of: selection) { _, item in
            guard let item else { return }
            Task { @MainActor in
                busy = true
                defer { busy = false; selection = nil }
                do {
                    guard let data = try await item.loadTransferable(type: Data.self), let thumbnail = Self.iconData(data) else {
                        status = "Image could not be read. Choose a different photo."
                        return
                    }
                    preview = thumbnail
                    status = "Review crop before saving."
                } catch { status = error.localizedDescription }
            }
        }
    }

    private static func iconData(_ data: Data) -> Data? {
        guard data.count <= 25_000_000,
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 512
              ] as CFDictionary) else { return nil }
        let uiImage = UIImage(cgImage: image)
        let size: CGFloat = 160
        let scale = max(size / uiImage.size.width, size / uiImage.size.height)
        let width = uiImage.size.width * scale, height = uiImage.size.height * scale
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let output = UIGraphicsImageRenderer(size: CGSize(width: size, height: size), format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: size, height: size))
            uiImage.draw(in: CGRect(x: (size - width) / 2, y: (size - height) / 2, width: width, height: height))
        }
        return output.jpegData(compressionQuality: 0.8)
    }
}
