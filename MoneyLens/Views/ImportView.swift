import PhotosUI
import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct ImportView: View {
    @EnvironmentObject private var store: SpendingStore
    @EnvironmentObject private var appState: AppState
    @State private var showPDFPicker = false
    @State private var dropTargeted = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var statusMessage = "Paste receipt text, choose a photo/PDF, or add a transaction manually."
    @State private var showDuplicateAlert = false
    @State private var dedupeMatch: DedupeMatch?
    @State private var showCategoryReview = false
    @State private var uncertainItems: [LineItem] = []

    private var receiptText: String {
        get { appState.importReceiptText }
        nonmutating set { appState.importReceiptText = newValue }
    }

    private var parsedTransaction: SpendTransaction? {
        get { appState.importDraft }
        nonmutating set {
            var draft = newValue
            if let name = draft?.merchant, name.lowercased().hasPrefix("unknown") {
                draft?.merchant = ""
            }
            appState.importDraft = draft
        }
    }

    private var importedViaURL: Bool {
        get { appState.importFromURL }
        nonmutating set { appState.importFromURL = newValue }
    }

    private var isReadingImage: Bool {
        get { appState.isReadingImport }
        nonmutating set { appState.isReadingImport = newValue }
    }

    private let parser = ReceiptImportParser(calendar: SampleData.calendar)
    private let smsParser = SMSTransactionParser()

    var body: some View {
        NavigationStack {
            MoneyLensScreen {
                VStack(alignment: .leading, spacing: 16) {
                    if importedViaURL {
                        SMSSourceBanner()
                    }

                    #if targetEnvironment(macCatalyst)
                    HStack(alignment: .top, spacing: 18) {
                        VStack(alignment: .leading, spacing: 12) {
                            inputCard
                            dropZone
                        }.frame(maxWidth: .infinity, alignment: .topLeading)
                        VStack(alignment: .leading, spacing: 12) { reviewPanel }
                            .frame(maxWidth: .infinity, alignment: .topLeading)
                    }
                    #else
                    if parsedTransaction == nil { inputCard }
                    reviewPanel
                    #endif

                    Text(statusMessage)
                        .font(.subheadline)
                        .foregroundStyle(MoneyLensTheme.mutedText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .navigationTitle("Import")
            .onAppear { consumePendingImport(); consumeImportAction() }
            .onChange(of: appState.pendingImportAction) { _, _ in consumeImportAction() }
            .onChange(of: appState.pendingImportText) { _, newValue in
                if newValue != nil {
                    consumePendingImport()
                }
            }
            .onChange(of: selectedPhoto) { _, newValue in
                guard let newValue else { return }
                Task { await readPhoto(newValue) }
            }
            .alert("Possible duplicate", isPresented: $showDuplicateAlert) {
                Button("Save anyway", role: .none) {
                    if let tx = parsedTransaction { commitSave(tx) }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                if let tx = parsedTransaction {
                    let base = "Potential overlap for \(tx.merchant) \(AppFormatters.currency(tx.amount))."
                    if let dedupeMatch {
                        let confidence = Int(dedupeMatch.score * 100)
                        let reasons = dedupeMatch.reasons.joined(separator: ", ")
                        Text("\(base) Match confidence \(confidence)% (\(reasons)). Save this one too?")
                    } else {
                        Text("\(base) Save this one too?")
                    }
                }
            }
            .fileImporter(isPresented: $showPDFPicker, allowedContentTypes: [.pdf, .image]) { result in
                switch result {
                case .success(let url): Task { await readReceiptFile(url) }
                case .failure(let error): statusMessage = error.localizedDescription
                }
            }
            .sheet(isPresented: $showCategoryReview) {
                if let tx = parsedTransaction {
                    CategoryReviewSheet(items: $uncertainItems) { confirmed in
                        applyConfirmedCategories(confirmed, to: tx)
                        showCategoryReview = false
                    }
                }
            }
        }
    }

    @ViewBuilder private var reviewPanel: some View {
        if let parsedTransaction {
            ExpenseEditor(transaction: parsedTransaction, requireDateConfirmation: true, retainedDraft: Binding(
                get: { appState.importDraft ?? parsedTransaction },
                set: { if appState.importDraft?.id == $0.id { appState.importDraft = $0 } }
            ), retainedDateConfirmation: $appState.importDateConfirmed, retainedAmountText: $appState.importAmountText) { updated in
                self.parsedTransaction = updated
                attemptSave(updated)
            }.id(parsedTransaction.id)
            ReceiptDiffCard(rawText: receiptText, parsedItems: parsedTransaction.items.map(\.name))
            Button("Discard review", role: .destructive) {
                self.parsedTransaction = nil
                statusMessage = "Review discarded. No transaction was saved."
                consumePendingImport()
            }
        } else {
            #if targetEnvironment(macCatalyst)
            MoneyLensCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Receipt review").font(.headline)
                    Text("Choose or drop a receipt to review its merchant, purchase date, items and amount before saving.")
                        .foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            #endif
        }
    }

    #if targetEnvironment(macCatalyst)
    private var dropZone: some View {
        VStack(spacing: 10) {
            Image(systemName: "doc.badge.plus").font(.largeTitle)
            Text("Drop one PDF or receipt image here").font(.headline)
            Text("Finder · JPG · PNG · HEIC · PDF").font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 120)
        .padding(12)
        .background(MoneyLensTheme.elevated)
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(dropTargeted ? MoneyLensTheme.teal : MoneyLensTheme.border, style: StrokeStyle(lineWidth: 2, dash: [6, 5])))
        .onDrop(of: [UTType.fileURL.identifier], isTargeted: $dropTargeted) { providers in
            guard providers.count == 1, !isReadingImage, parsedTransaction == nil,
                  let provider = providers.first else {
                statusMessage = "Finish or discard the current review, then drop one receipt."
                return false
            }
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, error in
                let url: URL?
                if let direct = item as? URL { url = direct }
                else if let data = item as? Data { url = URL(dataRepresentation: data, relativeTo: nil) }
                else { url = nil }
                Task { @MainActor in
                    guard let url, url.isFileURL, error == nil else {
                        statusMessage = "Could not read the dropped file. Use Choose file instead."
                        return
                    }
                    await readReceiptFile(url)
                }
            }
            return true
        }
    }
    #endif

    private func consumeImportAction() {
        guard let action = appState.pendingImportAction else { return }
        appState.pendingImportAction = nil
        guard !isReadingImage, parsedTransaction == nil else {
            statusMessage = "Finish or discard the current review first."
            return
        }
        switch action {
        case .manual: beginManualExpense()
        case .chooseFile: showPDFPicker = true
        }
    }

    private func beginManualExpense() {
        guard !isReadingImage, parsedTransaction == nil else { return }
        importedViaURL = false
        receiptText = ""
        parsedTransaction = SpendTransaction(date: Date(), merchant: "", sourceApp: "Manual", amount: 0, category: .other, source: .manual, items: [])
        statusMessage = "Choose the transaction type and enter the details."
    }

    // MARK: - Input card

    private var inputCard: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("Add a transaction").font(.headline)
                Text("Choose a receipt or enter the details yourself. Review every amount before saving.")
                    .font(.subheadline).foregroundStyle(MoneyLensTheme.mutedText)
                VStack(spacing: 10) {
                    Button { beginManualExpense() } label: {
                        Label("Manual entry", systemImage: "plus").frame(maxWidth: .infinity)
                    }.buttonStyle(PrimaryMoneyLensButtonStyle())
                    Button { showPDFPicker = true } label: {
                        Label("Choose PDF or image", systemImage: "doc").frame(maxWidth: .infinity)
                    }.buttonStyle(SecondaryMoneyLensButtonStyle())
                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        Label(isReadingImage ? "Reading receipt…" : "Choose from Photos", systemImage: "photo")
                            .frame(maxWidth: .infinity)
                    }.buttonStyle(SecondaryMoneyLensButtonStyle())
                }.disabled(isReadingImage || parsedTransaction != nil)
                Divider()
                Text("Or paste receipt text").font(.subheadline.weight(.medium))
                TextEditor(text: $appState.importReceiptText)
                    .font(.body)
                    .foregroundStyle(MoneyLensTheme.text)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 120, maxHeight: 180)
                    .padding(8)
                    .background(MoneyLensTheme.background, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(MoneyLensTheme.border, lineWidth: 1))
                Button {
                    importedViaURL = false
                    parseCurrentText(source: .manual)
                } label: {
                    Label("Parse text", systemImage: "text.viewfinder").frame(maxWidth: .infinity)
                }.buttonStyle(SecondaryMoneyLensButtonStyle())
                    .disabled(isReadingImage || parsedTransaction != nil || receiptText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                Button("Load example receipt") {
                    importedViaURL = false
                    receiptText = ImportSamples.blinkitText
                    parsedTransaction = nil
                    statusMessage = "Sample receipt loaded. Do not save it as a real expense."
                }.font(.caption).disabled(isReadingImage || parsedTransaction != nil)
            }
        }
    }

    // MARK: - Actions

    private func consumePendingImport() {
        guard let text = appState.pendingImportText,
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }
        guard !isReadingImage, parsedTransaction == nil else {
            statusMessage = "Another receipt is waiting. Finish or discard this review first."
            return
        }

        receiptText = text
        importedViaURL = true
        appState.clearPending()

        if let sms = smsParser.parse(text), sms.isValid {
            parsedTransaction = makeSMSImportTransaction(from: sms)
            statusMessage = "Bank SMS received - review and save."
            uncertainItems = []
        } else {
            statusMessage = "Bank SMS received - trying generic parser."
            parseCurrentText(source: .paymentNotification)
        }
    }

    private func parseCurrentText(source: TransactionSource) {
        parsedTransaction = parser.parse(text: receiptText, source: source, importedAt: Date())
        if let tx = parsedTransaction {
            statusMessage = parser.detectedPurchaseDate(in: receiptText) == nil ? "Purchase date not found. Confirm the date before saving." : "Review merchant, date, amounts and all items before saving."
            uncertainItems = tx.items.filter { $0.categoryConfidence == .low }

        } else {
            statusMessage = "Could not find a usable total or item prices. Try a clearer receipt/order summary."
        }
    }

    private func makeSMSImportTransaction(from sms: SMSTransaction) -> SpendTransaction {
        let category = categoryForSMSMerchant(sms.merchant)
        let note = sms.upiRef.map { "UPI Ref \($0)" } ?? "Bank SMS"
        let itemName = "\(sms.merchant) payment (\(note))"

        return SpendTransaction(
            date: sms.date ?? Date(),
            merchant: sms.merchant,
            sourceApp: sms.bankName ?? "Bank SMS",
            paymentApp: "UPI",
            amount: sms.amount,
            category: category,
            source: .paymentNotification,
            items: [
                LineItem(name: itemName, quantity: 1, unitPrice: sms.amount, category: category, categoryConfidence: .medium)
            ],
            confidence: 0.86
        )
    }

    private func categoryForSMSMerchant(_ merchant: String) -> SpendCategory {
        let lower = merchant.lowercased()
        if ["swiggy", "zomato"].contains(where: { lower.contains($0) }) { return .foodDelivery }
        if ["blinkit", "zepto", "bigbasket", "jiomart", "dmart", "instamart", "milkbasket"].contains(where: { lower.contains($0) }) { return .groceries }
        if ["uber", "ola", "rapido"].contains(where: { lower.contains($0) }) { return .transport }
        if ["netflix", "spotify", "prime", "hotstar"].contains(where: { lower.contains($0) }) { return .subscriptions }
        if ["amazon", "myntra", "nykaa"].contains(where: { lower.contains($0) }) { return .shopping }
        return .other
    }

    private func attemptSave(_ transaction: SpendTransaction) {
        dedupeMatch = store.bestDedupeMatch(for: transaction)
        if let dedupeMatch, dedupeMatch.score >= 0.75 {
            showDuplicateAlert = true
        } else {
            commitSave(transaction)
        }
    }

    private func commitSave(_ transaction: SpendTransaction) {
        guard store.saveReviewedExpense(transaction) else {
            statusMessage = "Could not save: \(store.transactionWriteError ?? "Unknown persistence error.") Your existing records and draft were preserved."
            return
        }
        parsedTransaction = nil
        statusMessage = "Saved \(transaction.merchant) \(transaction.isCredit ? "credit" : "expense")."
        consumePendingImport()
    }

    private func applyConfirmedCategories(_ confirmed: [LineItem], to tx: SpendTransaction) {
        // Learn rules for each confirmed item
        confirmed.forEach { item in
            CategoryLearner.shared.learn(keyword: item.name, category: item.category)
        }
        // Rebuild the transaction with updated items
        let updatedItems = tx.items.map { original -> LineItem in
            if let updated = confirmed.first(where: { $0.id == original.id }) {
                return updated
            }
            return original
        }
        parsedTransaction = SpendTransaction(
            id: tx.id, date: tx.date, merchant: tx.merchant,
            sourceApp: tx.sourceApp, paymentApp: tx.paymentApp,
            amount: tx.amount, category: tx.category,
            source: tx.source, items: updatedItems,
            confidence: tx.confidence, receipt: tx.receipt, subcategory: tx.subcategory
        )
    }

    @MainActor
    private func readReceiptFile(_ url: URL) async {
        guard !isReadingImage, parsedTransaction == nil else {
            statusMessage = "Finish or discard the current review first."
            return
        }
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        do {
            let values = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey, .contentTypeKey])
            guard values.isRegularFile == true, let size = values.fileSize, size <= 25_000_000 else {
                statusMessage = "Choose a receipt file smaller than 25 MB."
                return
            }
            let type = values.contentType ?? UTType(filenameExtension: url.pathExtension)
            if type?.conforms(to: .pdf) == true {
                await readPDF(url)
            } else if type?.conforms(to: .image) == true {
                isReadingImage = true
                defer { isReadingImage = false }
                statusMessage = "Reading receipt image..."
                guard let image = UIImage(contentsOfFile: url.path) else {
                    statusMessage = "Could not open this image."
                    return
                }
                receiptText = try await ReceiptTextRecognizer.recognizeText(in: image)
                importedViaURL = false
                parseCurrentText(source: .screenshotOCR)
            } else {
                statusMessage = "Choose a PDF or supported image."
            }
        } catch { statusMessage = error.localizedDescription }
    }

    @MainActor
    private func readPDF(_ url: URL) async {
        isReadingImage = true
        parsedTransaction = nil
        statusMessage = "Reading PDF pages..."
        defer { isReadingImage = false }
        do {
            receiptText = try await ReceiptTextRecognizer.recognizePDF(at: url)
            importedViaURL = false
            parseCurrentText(source: .shareSheet)
        } catch {
            statusMessage = "PDF reading failed: \(error.localizedDescription)"
        }
    }

    @MainActor
    private func readPhoto(_ item: PhotosPickerItem) async {
        guard !isReadingImage, parsedTransaction == nil else { return }
        isReadingImage = true
        parsedTransaction = nil
        statusMessage = "Reading photo..."
        defer { isReadingImage = false }
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else {
                statusMessage = "Could not load that image."
                return
            }
            receiptText = try await ReceiptTextRecognizer.recognizeText(in: image)
            importedViaURL = false
            parseCurrentText(source: .screenshotOCR)
        } catch {
            statusMessage = "Screenshot reading failed: \(error.localizedDescription)"
        }
    }
}

private struct SMSSourceBanner: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "message.fill")
                .foregroundStyle(MoneyLensTheme.teal)
                .font(.system(size: 12))
            Text("Auto-detected from bank SMS via Shortcuts")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(MoneyLensTheme.teal)
            Spacer()
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 7)
        .background(MoneyLensTheme.teal.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(MoneyLensTheme.teal.opacity(0.25), lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

private struct ReceiptDiffCard: View {
    var rawText: String
    var parsedItems: [String]

    private var unmatchedLines: [String] {
        let itemTokens = parsedItems
            .flatMap { $0.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted) }
            .filter { $0.count >= 3 }

        let lines = rawText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.count >= 4 }

        return lines.filter { line in
            let lower = line.lowercased()
            let isMeta = lower.contains("total") || lower.contains("paid") || lower.contains("invoice")
            if isMeta { return false }
            let matchesItem = itemTokens.contains { token in lower.contains(token) }
            return !matchesItem
        }
    }

    var body: some View {
        if !unmatchedLines.isEmpty {
            MoneyLensCard {
                VStack(alignment: .leading, spacing: 6) {
                    MoneyLensSectionLabel(title: "Receipt diff")
                    Text("Lines not mapped to parsed items (review for misses):")
                        .font(.system(size: 10))
                        .foregroundStyle(MoneyLensTheme.mutedText)

                    ForEach(unmatchedLines.prefix(4), id: \.self) { line in
                        Text("- \(line)")
                            .font(.system(size: 11))
                            .foregroundStyle(MoneyLensTheme.text)
                            .lineLimit(2)
                    }
                }
            }
        }
    }
}

// MARK: - ParsedTransactionCard

private struct ParsedTransactionCard: View {
    var transaction: SpendTransaction
    var onReviewCategories: () -> Void
    var onSave: () -> Void

    private var uncertainCount: Int {
        transaction.items.filter { $0.categoryConfidence == .low }.count
    }

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(transaction.merchant)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(MoneyLensTheme.text)
                        Text("\(transaction.items.count) items found")
                            .font(.system(size: 10))
                            .foregroundStyle(MoneyLensTheme.mutedText)
                    }
                    Spacer()
                    Text(AppFormatters.currency(transaction.amount))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(MoneyLensTheme.teal)
                }

                ForEach(transaction.items.prefix(5)) { item in
                    HStack(spacing: 6) {
                        if item.categoryConfidence == .low {
                            Text("?")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(Color.orange)
                                .frame(width: 14, height: 14)
                                .background(Color.orange.opacity(0.15))
                                .clipShape(Circle())
                        }
                        Text(item.name)
                            .font(.system(size: 11))
                            .foregroundStyle(MoneyLensTheme.text.opacity(0.82))
                            .lineLimit(1)
                        Spacer(minLength: 8)
                        Text(AppFormatters.currency(item.total))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(MoneyLensTheme.text)
                    }
                    .padding(.top, 5)
                    .overlay(alignment: .top) {
                        Rectangle()
                            .fill(Color.white.opacity(0.06))
                            .frame(height: 0.5)
                    }
                }

                if uncertainCount > 0 {
                    Button(action: onReviewCategories) {
                        Label(
                            "Review \(uncertainCount) uncertain categor\(uncertainCount > 1 ? "ies" : "y")",
                            systemImage: "tag.slash"
                        )
                        .font(.system(size: 11, weight: .semibold))
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SecondaryMoneyLensButtonStyle())
                    .tint(.orange)
                }

                Button(action: onSave) {
                    Label("Save order", systemImage: "tray.and.arrow.down.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(SecondaryMoneyLensButtonStyle())
                .padding(.top, 2)
            }
        }
    }
}

// MARK: - CategoryReviewSheet

struct CategoryReviewSheet: View {
    @Binding var items: [LineItem]
    var onDone: ([LineItem]) -> Void

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("These items weren't recognised. Pick a category — your choice is remembered for next time.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                ForEach($items) { $item in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(item.name)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(MoneyLensTheme.text)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(SpendCategory.allCases) { cat in
                                    Button(cat.title) {
                                        item.category = cat
                                        item.categoryConfidence = .high
                                    }
                                    .font(.system(size: 11, weight: .semibold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(
                                        item.category == cat
                                            ? MoneyLensTheme.teal
                                            : Color.white.opacity(0.08)
                                    )
                                    .foregroundStyle(
                                        item.category == cat
                                            ? MoneyLensTheme.background
                                            : MoneyLensTheme.text
                                    )
                                    .clipShape(Capsule())
                                }
                            }
                            .padding(.horizontal, 1)
                        }
                    }
                    .padding(.vertical, 4)
                    .listRowBackground(Color.white.opacity(0.04))
                }
            }
            .scrollContentBackground(.hidden)
            .background(MoneyLensTheme.background)
            .navigationTitle("Review categories")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { onDone(items) }
                        .fontWeight(.bold)
                        .tint(MoneyLensTheme.teal)
                }
            }
        }
    }
}

// MARK: - Button styles

struct PrimaryMoneyLensButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .padding(.horizontal, 12)
            .frame(minHeight: 46)
            .foregroundStyle(MoneyLensTheme.background)
            .background(MoneyLensTheme.teal.opacity(enabled ? (configuration.isPressed ? 0.82 : 1) : 0.35))
            .clipShape(RoundedRectangle(cornerRadius: 11))
    }
}

struct SecondaryMoneyLensButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .padding(.horizontal, 12)
            .frame(minHeight: 46)
            .foregroundStyle(MoneyLensTheme.text)
            .background(Color.white.opacity(configuration.isPressed ? 0.14 : 0.08))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

// MARK: - Sample texts

private enum ImportSamples {
    static let blinkitText = """
    Blinkit Order
    14 Jun 2026
    Amul Taaza Milk 1L x2 Rs 72
    Eggs 12 pack Rs 115
    Greek Yogurt x2 Rs 95
    Dishwash Gel Rs 169
    Paid with Google Pay
    Order Total Rs 618
    """
}
