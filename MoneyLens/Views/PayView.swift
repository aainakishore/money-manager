import PhotosUI
import SwiftUI
#if !targetEnvironment(macCatalyst)
import AVFoundation
import VisionKit
#endif

struct PayView: View {
    var startWithCamera = false
    @EnvironmentObject private var store: SpendingStore
    @Environment(\.openURL) private var openURL

    @State private var upiLink = ""
    @AppStorage("preferred_upi_app") private var selectedApp: UPILinkService.TargetApp = .gpay
    @State private var status = ""
    @State private var showCamera = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var parsed: UPIParsedLink?
    @State private var previewedInput = ""
    @State private var amountText = ""
    @State private var openingPayment = false
    @State private var discardID: UUID?
    @State private var didStartScanner = false

    private let service = UPILinkService()

    var body: some View {
        NavigationStack {
            MoneyLensScreen {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Pay via UPI")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(MoneyLensTheme.text)

                    pendingQueueCard

                    MoneyLensCard {
                        VStack(alignment: .leading, spacing: 8) {
                            #if !targetEnvironment(macCatalyst)
                            Button {
                                Task { await openCamera() }
                            } label: {
                                Label("Scan payment QR", systemImage: "qrcode.viewfinder")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(PrimaryMoneyLensButtonStyle())
                            #endif
                            Text("Who are you paying?").font(.headline)
                            TextField("Recipient’s UPI ID or payment link", text: $upiLink)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .moneyLensField()
                            Text("Enter the recipient’s ID (for example, shop@bank), or scan their QR. Your UPI app already knows your own ID.")
                                .font(.footnote).foregroundStyle(.secondary)
                            DisclosureGroup("What’s a UPI link?") {
                                Text("It opens your UPI app with the recipient and, if provided, an amount already filled in. A UPI QR usually contains the same payment details.")
                                    .font(.footnote).foregroundStyle(.secondary)
                            }

                            Picker("Preferred app", selection: $selectedApp) {
                                ForEach(UPILinkService.TargetApp.allCases) { app in
                                    Text(app.title).tag(app)
                                }
                            }
                            .pickerStyle(.segmented)

                            VStack(alignment: .leading, spacing: 8) {
                                Button("Preview") {
                                    preview(upiLink)
                                }
                                .buttonStyle(SecondaryMoneyLensButtonStyle())

                                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                                    Label("Choose QR photo", systemImage: "photo")
                                }
                                .buttonStyle(SecondaryMoneyLensButtonStyle())
                            }
                        }
                    }

                    if let parsed {
                        MoneyLensCard {
                            VStack(alignment: .leading, spacing: 6) {
                                MoneyLensSectionLabel(title: "Payment preview")
                                PreviewLine(title: "Payee", value: parsed.payeeName ?? parsed.payeeAddress)
                                PreviewLine(title: "UPI ID", value: parsed.payeeAddress)
                                if let amount = parsed.amount {
                                    PreviewLine(title: "Amount", value: AppFormatters.currency(amount))
                                } else {
                                    TextField("Amount in ₹", text: $amountText)
                                        .keyboardType(.decimalPad)
                                        .moneyLensField()
                                }
                                PreviewLine(title: "Note", value: parsed.note ?? "-")

                                #if targetEnvironment(macCatalyst)
                                Text("Launch UPI payments on your phone. Mac supports QR preview and recorded payment review.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                #else
                                Button {
                                    payAndRecord(parsed)
                                } label: {
                                    Label("Continue to \(selectedApp.title)", systemImage: "arrow.up.forward.app.fill")
                                        .font(.system(size: 12, weight: .semibold))
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(PrimaryMoneyLensButtonStyle())
                                .disabled(openingPayment || (parsed.amount == nil && UPILinkService.paymentAmount(amountText) == nil))
                                .padding(.top, 2)
                                #endif
                            }
                        }
                    }

                    Text(status)
                        .font(.system(size: 11))
                        .foregroundStyle(MoneyLensTheme.mutedText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .navigationTitle("Pay")
            .confirmationDialog("Discard this unpaid entry?", isPresented: Binding(
                get: { discardID != nil }, set: { if !$0 { discardID = nil } }
            )) {
                Button("Discard entry", role: .destructive) {
                    if let id = discardID, !store.deleteReviewedExpense(id: id) {
                        status = store.transactionWriteError ?? "Could not discard the entry."
                    }
                    discardID = nil
                }
            }
            .onChange(of: upiLink) { _, value in
                if value != previewedInput { parsed = nil }
            }
            #if !targetEnvironment(macCatalyst)
            .task {
                guard startWithCamera, !didStartScanner else { return }
                didStartScanner = true
                await openCamera()
            }
            .sheet(isPresented: $showCamera) {
                NavigationStack {
                    UPICameraScanner { result in
                        showCamera = false
                        if let result {
                            upiLink = result
                            preview(result)
                        } else {
                            status = "Could not start the camera. Check camera access or choose a QR photo."
                        }
                    }
                    .navigationTitle("Scan UPI QR")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showCamera = false } } }
                }
            }
            #endif
            .onChange(of: selectedPhoto) { _, value in
                guard let value else { return }
                Task { await parseQR(from: value) }
            }
        }
    }

    private func preview(_ input: String) {
        amountText = ""
        previewedInput = input
        parsed = service.paymentLink(from: input).flatMap(service.parse(upiLink:))
        status = parsed == nil ? "Enter a valid recipient UPI ID or scan a UPI payment QR." : ""
    }

    #if !targetEnvironment(macCatalyst)
    @MainActor
    private func openCamera() async {
        if DataScannerViewController.isSupported,
           await AVCaptureDevice.requestAccess(for: .video),
           DataScannerViewController.isAvailable {
            showCamera = true
        } else {
            status = "Camera scanning is unavailable. Check camera access in Settings or choose a QR photo."
        }
    }
    #endif

    private func payAndRecord(_ parsed: UPIParsedLink) {
        #if !targetEnvironment(macCatalyst)
        guard !openingPayment,
              let amount = parsed.amount ?? UPILinkService.paymentAmount(amountText),
              let link = service.paymentLink(from: upiLink),
              let url = service.buildOpenURL(from: link, amount: amount, targetApp: selectedApp) else {
            status = "Could not prepare this payment. Check the amount or use the QR in your UPI app."
            return
        }

        let target = selectedApp
        let merchant = parsed.payeeName ?? parsed.payeeAddress
        var transaction = SpendTransaction(date: Date(), merchant: merchant, sourceApp: target.title,
            paymentApp: target.title, amount: amount, category: inferredCategory(for: merchant),
            source: .upiDeepLink, items: [])
        transaction.upiPending = true
        let transactionID = transaction.id
        guard store.saveReviewedExpense(transaction) else {
            status = store.transactionWriteError ?? "Could not save the payment before opening your UPI app."
            return
        }

        openingPayment = true
        openURL(url) { accepted in
            openingPayment = false
            if accepted {
                self.parsed = nil
                upiLink = ""
                amountText = ""
                status = "Saved as pending. When you come back, tap Mark paid if it succeeded."
            } else if store.deleteReviewedExpense(id: transactionID) {
                status = "Could not open \(target.title). Select another compatible payment app and try again."
            } else {
                status = "The payment app did not open. The saved entry is still pending and can be discarded."
            }
        }
        #endif
    }

    @MainActor
    private func parseQR(from photo: PhotosPickerItem) async {
        do {
            guard let data = try await photo.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let link = service.extractUPILink(from: image) else {
                status = "No UPI QR found in selected image."
                return
            }
            upiLink = link
            preview(link)
        } catch {
            status = "QR read failed: \(error.localizedDescription)"
        }
    }

    private func inferredCategory(for merchant: String) -> SpendCategory {
        let lower = merchant.lowercased()
        if ["swiggy", "zomato"].contains(where: { lower.contains($0) }) { return .foodDelivery }
        if ["blinkit", "zepto", "bigbasket"].contains(where: { lower.contains($0) }) { return .groceries }
        if ["uber", "ola", "rapido"].contains(where: { lower.contains($0) }) { return .transport }
        if ["netflix", "spotify", "prime"].contains(where: { lower.contains($0) }) { return .subscriptions }
        return .other
    }

    @ViewBuilder private var pendingQueueCard: some View {
        let queue = store.paymentQueue(includeConfirmed: false)
        if !queue.isEmpty {
            MoneyLensCard {
                VStack(alignment: .leading, spacing: 10) {
                    MoneyLensSectionLabel(title: "Payments to confirm")
                    Text("Once your UPI app shows success, mark the payment paid here.")
                        .font(.footnote).foregroundStyle(.secondary)
                    ForEach(queue) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            Text("\(item.transaction.merchant) · \(AppFormatters.currency(item.transaction.amount))")
                                .font(.subheadline.weight(.semibold))
                            HStack {
                                Button("Mark paid") {
                                    if !store.markPendingConfirmed(item.id) {
                                        status = store.transactionWriteError ?? "Could not confirm the payment."
                                    }
                                }.buttonStyle(PrimaryMoneyLensButtonStyle())
                                Button("Discard") { discardID = item.id }
                                    .buttonStyle(SecondaryMoneyLensButtonStyle())
                            }
                            .disabled(openingPayment)
                        }
                    }
                }
            }
        }
    }
}

#if !targetEnvironment(macCatalyst)
private struct UPICameraScanner: UIViewControllerRepresentable {
    var onResult: (String?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onResult: onResult) }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.qr])])
        scanner.delegate = context.coordinator
        do { try scanner.startScanning() }
        catch {
            let coordinator = context.coordinator
            Task { @MainActor in coordinator.finish(nil, scanner: scanner) }
        }
        return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {}

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        scanner.stopScanning()
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        private var onResult: ((String?) -> Void)?

        init(onResult: @escaping (String?) -> Void) { self.onResult = onResult }

        func dataScanner(_ scanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            for item in addedItems {
                if case let .barcode(barcode) = item, let code = barcode.payloadStringValue {
                    finish(code, scanner: scanner)
                    return
                }
            }
        }

        func dataScanner(_ scanner: DataScannerViewController, becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {
            finish(nil, scanner: scanner)
        }

        func finish(_ result: String?, scanner: DataScannerViewController) {
            guard let callback = onResult else { return }
            onResult = nil
            scanner.stopScanning()
            callback(result)
        }
    }
}
#endif

private struct PreviewLine: View {
    var title: String
    var value: String

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(MoneyLensTheme.mutedText)
            Spacer()
            Text(value)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(MoneyLensTheme.text)
                .lineLimit(1)
        }
    }
}

