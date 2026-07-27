import Foundation

/// Offline spending coach: deterministic answers over local transaction data.
struct AICoachService {
    func answer(
        _ question: String,
        transactions: [SpendTransaction],
        analyzer: SpendingAnalyzer,
        now: Date = Date()
    ) -> String {
        let lower = question.lowercased()

        if lower.contains("why") && (lower.contains("may") || lower.contains("month")) {
            return explainMonthSpend(transactions: transactions, analyzer: analyzer, now: now)
        }

        if lower.contains("weekly") && lower.contains("food") {
            return weeklyFoodAverage(transactions: transactions, analyzer: analyzer, now: now)
        }

        if lower.contains("on track") || lower.contains("budget") {
            return onTrackSummary(transactions: transactions, analyzer: analyzer, now: now)
        }

        if lower.contains("subscription") || lower.contains("recurring") {
            return recurringSummary(transactions: transactions, analyzer: analyzer)
        }

        let monthTotal = analyzer.monthlyTotal(for: transactions, containing: now)
        let topMerchant = analyzer
            .merchantBreakdown(for: transactions, containing: now)
            .first?.merchant ?? "Unknown"

        return "This month you spent \(AppFormatters.currency(monthTotal)). Top merchant: \(topMerchant). Ask: 'weekly average on food', 'am I on track this month', or 'why did May cost so much'."
    }

    private func explainMonthSpend(transactions: [SpendTransaction], analyzer: SpendingAnalyzer, now: Date) -> String {
        guard let previous = analyzer.calendar.date(byAdding: .month, value: -1, to: now) else {
            return "I could not compare previous month yet."
        }

        let currentTotal = analyzer.monthlyTotal(for: transactions, containing: now)
        let previousTotal = analyzer.monthlyTotal(for: transactions, containing: previous)
        let deltas = analyzer.monthOverMonthCategoryDeltas(for: transactions, containing: now)
        let topDelta = deltas.first

        let diff = currentTotal - previousTotal
        let direction = diff >= 0 ? "higher" : "lower"
        if let topDelta {
            return "This month is \(AppFormatters.currency(diff.magnitude)) \(direction) vs last month. Biggest change: \(topDelta.category.title) (\(AppFormatters.currency(topDelta.deltaAmount)))."
        }
        return "This month is \(AppFormatters.currency(diff.magnitude)) \(direction) vs last month."
    }

    private func weeklyFoodAverage(transactions: [SpendTransaction], analyzer: SpendingAnalyzer, now: Date) -> String {
        let foodTx = transactions.filter { $0.category == .foodDelivery }
        guard !foodTx.isEmpty else { return "No food transactions found yet." }

        guard let eightWeeksAgo = analyzer.calendar.date(byAdding: .day, value: -56, to: now) else {
            return "Could not compute weekly average right now."
        }
        let recent = foodTx.filter { $0.date >= eightWeeksAgo }
        guard !recent.isEmpty else { return "No food spend in the last 8 weeks." }

        let total = recent.reduce(Decimal.zero) { $0 + $1.amount }
        let avgWeekly = total / 8
        return "Your 8-week average on food is \(AppFormatters.currency(avgWeekly)) per week."
    }

    private func onTrackSummary(transactions: [SpendTransaction], analyzer: SpendingAnalyzer, now: Date) -> String {
        let currentTotal = analyzer.monthlyTotal(for: transactions, containing: now)
        guard let previous = analyzer.calendar.date(byAdding: .month, value: -1, to: now) else {
            return "Current month spend is \(AppFormatters.currency(currentTotal))."
        }
        let previousTotal = analyzer.monthlyTotal(for: transactions, containing: previous)

        if previousTotal == 0 {
            return "Current month spend is \(AppFormatters.currency(currentTotal)). I need one more full month to assess pace."
        }

        let ratio = (currentTotal / previousTotal) * 100
        let ratioText = String(format: "%.0f", ratio.doubleValue)
        return "You are at \(ratioText)% of last month's spend. Current: \(AppFormatters.currency(currentTotal)), previous: \(AppFormatters.currency(previousTotal))."
    }

    private func recurringSummary(transactions: [SpendTransaction], analyzer: SpendingAnalyzer) -> String {
        let recurring = analyzer.recurringCharges(for: transactions)
        guard !recurring.isEmpty else {
            return "I do not see clear recurring charges yet."
        }
        let top = recurring.prefix(3).map { "\($0.merchant) (~\(AppFormatters.currency($0.averageAmount)))" }
        return "Likely recurring charges: \(top.joined(separator: ", "))."
    }
}

