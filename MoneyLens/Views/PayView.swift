import PhotosUI
import SwiftUI

struct PayView: View {
    @EnvironmentObject private var store: SpendingStore
    @Environment(\.openURL) private var openURL

    @State private var upiLink = ""
    @State private var selectedApp: UPILinkService.TargetApp = .anyUPI
    @State private var status = "Paste UPI link or scan a QR image, then tap Pay and record."
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var parsed: UPIParsedLink?
    @State private var showOnlyPending = true
    @State private var sortByRisk = true

    private let service = UPILinkService()

    var body: some View {
        NavigationStack {
            MoneyLensScreen {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Pay via UPI")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(MoneyLensTheme.text)

                    MoneyLensCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("UPI link")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(MoneyLensTheme.mutedText)

                            TextEditor(text: $upiLink)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(MoneyLensTheme.text)
                                .scrollContentBackground(.hidden)
                                .frame(minHeight: 95)
                                .padding(8)
                                .background(Color.white.opacity(0.04))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 10))

                            Picker("Preferred app", selection: $selectedApp) {
                                ForEach(UPILinkService.TargetApp.allCases) { app in
                                    Text(app.title).tag(app)
                                }
                            }
                            .pickerStyle(.segmented)

                            HStack(spacing: 8) {
                                Button("Preview") {
                                    parsed = service.parse(upiLink: upiLink)
                                    status = parsed == nil
                                        ? "Could not parse UPI link."
                                        : "UPI link parsed successfully."
                                }
                                .buttonStyle(SecondaryMoneyLensButtonStyle())

                                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                                    Label("Scan QR image", systemImage: "qrcode.viewfinder")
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
                                PreviewLine(title: "Amount", value: parsed.amount.map(AppFormatters.currency) ?? "Not set")
                                PreviewLine(title: "Note", value: parsed.note ?? "-")

                                #if targetEnvironment(macCatalyst)
                                Text("Launch UPI payments on your phone. Mac supports QR preview and recorded payment review.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                #else
                                Button {
                                    payAndRecord(parsed)
                                } label: {
                                    Label("Pay and record", systemImage: "arrow.up.forward.app.fill")
                                        .font(.system(size: 12, weight: .semibold))
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(PrimaryMoneyLensButtonStyle())
                                .padding(.top, 2)
                                #endif
                            }
                        }
                    }

                    pendingQueueCard

                    Text(status)
                        .font(.system(size: 11))
                        .foregroundStyle(MoneyLensTheme.mutedText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .navigationTitle("Pay")
            .onChange(of: selectedPhoto) { _, value in
                guard let value else { return }
                Task { await parseQR(from: value) }
            }
        }
    }

    private func payAndRecord(_ parsed: UPIParsedLink) {
        #if targetEnvironment(macCatalyst)
        status = "UPI payment handoff is available on iPhone only."
        return
        #else
        guard let url = service.buildOpenURL(from: upiLink, targetApp: selectedApp) else {
            status = "Could not build payment URL."
            return
        }

        let amount = parsed.amount ?? 0
        let merchant = parsed.payeeName ?? parsed.payeeAddress

        openURL(url) { accepted in
            if accepted {
                let tx = SpendTransaction(
                    date: Date(),
                    merchant: merchant,
                    sourceApp: selectedApp.title,
                    paymentApp: selectedApp.title,
                    amount: amount,
                    category: inferredCategory(for: merchant),
                    source: .upiDeepLink,
                    items: [LineItem(name: parsed.note ?? "UPI payment", quantity: 1, unitPrice: amount, category: inferredCategory(for: merchant))],
                    confidence: 0.80
                )

                if store.isDuplicate(tx) {
                    status = "Payment opened, but similar transaction exists. Review before adding manually."
                } else {
                    store.add(tx)
                    store.registerPendingPayment(
                        transactionID: tx.id,
                        upiRef: parsed.transactionRef,
                        payeeAddress: parsed.payeeAddress
                    )
                    status = "Payment opened in \(selectedApp.title) and recorded in MoneyLens."
                }
            } else {
                status = "Could not open \(selectedApp.title). Try 'Any UPI app'."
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
            parsed = service.parse(upiLink: link)
            status = "QR parsed. Review and proceed to pay."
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

    private var pendingQueueCard: some View {
        let queue = store.paymentQueue(includeConfirmed: !showOnlyPending, sortByRisk: sortByRisk)
        return MoneyLensCard {
            VStack(alignment: .leading, spacing: 6) {
                MoneyLensSectionLabel(title: "Pending payment confirmations")

                Toggle("Only pending/review", isOn: $showOnlyPending)
                    .font(.system(size: 10))
                    .tint(MoneyLensTheme.teal)

                Toggle("Sort by risk", isOn: $sortByRisk)
                    .font(.system(size: 10))
                    .tint(MoneyLensTheme.teal)

                if queue.isEmpty {
                    Text("No pending UPI payments.")
                        .font(.system(size: 11))
                        .foregroundStyle(MoneyLensTheme.mutedText)
                } else {
                    ForEach(queue.prefix(6)) { item in
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text("\(item.transaction.merchant) · \(AppFormatters.currency(item.transaction.amount))")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(MoneyLensTheme.text)
                                Text(item.meta.state.rawValue.capitalized)
                                    .font(.system(size: 10))
                                    .foregroundStyle(statusColor(item.meta.state))

                                Text("Risk \(Int(item.riskScore * 100))")
                                    .font(.system(size: 9))
                                    .foregroundStyle(MoneyLensTheme.mutedText)
                            }
                            Spacer()

                            if item.meta.state != .confirmed {
                                Button("Confirm") { store.markPendingConfirmed(item.transaction.id) }
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(MoneyLensTheme.teal)
                                Button("Review") { store.markPendingNeedsReview(item.transaction.id) }
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(MoneyLensTheme.orange)
                            }
                        }
                    }
                }
            }
        }
    }

    private func statusColor(_ state: PaymentConfirmationState) -> Color {
        switch state {
        case .pending: return MoneyLensTheme.orange
        case .confirmed: return MoneyLensTheme.teal
        case .needsReview: return MoneyLensTheme.red
        }
    }
}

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

