import AppIntents
import Foundation

struct LogSpendIntent: AppIntent {
    static var title: LocalizedStringResource = "Log Spend"
    static var description = IntentDescription("Quickly log a transaction with Siri, e.g. log Rs 200 at Zepto.")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Amount")
    var amount: Double

    @Parameter(title: "Merchant")
    var merchant: String

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let normalizedMerchant = merchant.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeAmount = max(0, amount)

        guard !normalizedMerchant.isEmpty, safeAmount > 0 else {
            return .result(dialog: "Please provide a valid amount and merchant.")
        }

        let category = inferCategory(from: normalizedMerchant)
        let transaction = SpendTransaction(
            date: Date(),
            merchant: normalizedMerchant,
            sourceApp: "Siri",
            paymentApp: nil,
            amount: Decimal(safeAmount),
            category: category,
            source: .manual,
            items: [LineItem(name: "Voice log", quantity: 1, unitPrice: Decimal(safeAmount), category: category)],
            confidence: 1.0
        )

        SpendingStore().add(transaction)

        return .result(dialog: "Logged \(AppFormatters.currency(Decimal(safeAmount))) at \(normalizedMerchant).")
    }

    private func inferCategory(from merchant: String) -> SpendCategory {
        let lower = merchant.lowercased()
        if ["swiggy", "zomato"].contains(where: { lower.contains($0) }) { return .foodDelivery }
        if ["blinkit", "zepto", "bigbasket"].contains(where: { lower.contains($0) }) { return .groceries }
        if ["uber", "ola", "rapido"].contains(where: { lower.contains($0) }) { return .transport }
        if ["netflix", "spotify", "prime"].contains(where: { lower.contains($0) }) { return .subscriptions }
        return .other
    }
}

struct MoneyLensAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogSpendIntent(),
            phrases: [
                "Log Rs \(.applicationName)",
                "Log spend in \(.applicationName)",
                "Log amount at \(.applicationName)"
            ],
            shortTitle: "Log Spend",
            systemImageName: "waveform.and.mic"
        )
    }
}

