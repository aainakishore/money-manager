import Foundation

/// Generates weekly top-3 highest-impact action items for the user.
public struct ActionQueueService {
    public init() {}

    public func generate(
        transactions: [SpendTransaction],
        analyzer: SpendingAnalyzer,
        recurringCharges: [RecurringChargeInsight],
        anomalies: [SpendAnomaly],
        budgetStatuses: [CategoryBudgetStatus],
        liabilities: [LiabilityAccount]
    ) -> [AIActionItem] {
        var actions: [AIActionItem] = []

        for status in budgetStatuses where status.isPaceHigh {
            actions.append(AIActionItem(
                title: "Slow down on \(status.category.title)",
                rationale: "Spend is running ahead of month pace (\(Int(status.usedRatio * 100))% vs \(Int(status.elapsedMonthRatio * 100))%).",
                impactValue: max(0, status.spentSoFar - status.monthlyBudget),
                category: status.category.title
            ))
        }

        for anomaly in anomalies.prefix(2) {
            actions.append(AIActionItem(
                title: "Investigate \(anomaly.category.title) spike",
                rationale: "Weekly spend is \(String(format: "%.1fx", anomaly.multiple.doubleValue)) baseline of \(AppFormatters.currency(anomaly.baselineWeeklySpend)).",
                impactValue: anomaly.currentWeekSpend - anomaly.baselineWeeklySpend,
                category: anomaly.category.title
            ))
        }

        if let topRecurring = recurringCharges.first {
            actions.append(AIActionItem(
                title: "Review \(topRecurring.merchant) subscription",
                rationale: "Recurring every ~\(topRecurring.cadenceDays) days at \(AppFormatters.currency(topRecurring.averageAmount)). Cancel if unused.",
                impactValue: topRecurring.averageAmount * 12,
                category: "Subscriptions"
            ))
        }

        if let topLiability = liabilities.max(by: { $0.monthlyInterestBurden < $1.monthlyInterestBurden }),
           topLiability.monthlyInterestBurden > 0 {
            actions.append(AIActionItem(
                title: "Reduce interest burden on \(topLiability.name)",
                rationale: "Outstanding \(AppFormatters.currency(topLiability.outstanding)) at \(topLiability.annualInterestRate)% → ~\(AppFormatters.currency(topLiability.monthlyInterestBurden))/mo in interest.",
                impactValue: topLiability.monthlyInterestBurden * 12,
                category: "Liabilities"
            ))
        }

        return actions
            .sorted { lhs, rhs in
                NSDecimalNumber(decimal: lhs.impactValue).doubleValue >
                    NSDecimalNumber(decimal: rhs.impactValue).doubleValue
            }
            .prefix(3)
            .map { $0 }
    }
}

/// Generates plain-English monthly journal narrative.
public struct MonthlyJournalGenerator {
    public init() {}

    public func generate(
        for transactions: [SpendTransaction],
        analyzer: SpendingAnalyzer,
        date: Date = Date()
    ) -> MonthlyJournal {
        let total = analyzer.monthlyTotal(for: transactions, containing: date)
        let deltas = analyzer.monthOverMonthCategoryDeltas(for: transactions, containing: date)

        var wins: [String] = []
        var concerns: [String] = []

        for delta in deltas.prefix(5) {
            let line = "\(delta.category.title) \(delta.deltaAmount >= 0 ? "+" : "")\(AppFormatters.currency(delta.deltaAmount))"
            if delta.deltaAmount < 0 {
                wins.append(line)
            } else {
                concerns.append(line)
            }
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "LLLL yyyy"

        return MonthlyJournal(
            monthLabel: formatter.string(from: date),
            summary: "You spent \(AppFormatters.currency(total)) this month.",
            wins: wins,
            concerns: concerns
        )
    }
}

/// Detects fraud-like anomalies: late-night spikes, unusual merchant patterns.
public struct FraudAnomalyDetector {
    public init() {}

    public func detect(transactions: [SpendTransaction]) -> [AnomalyAlert] {
        let calendar = Calendar.current
        var alerts: [AnomalyAlert] = []

        let merchantHistory = Dictionary(grouping: transactions, by: \.merchant)
        for tx in transactions {
            let hour = calendar.component(.hour, from: tx.date)
            if hour >= 0 && hour < 5 && tx.amount > 500 {
                alerts.append(AnomalyAlert(
                    merchant: tx.merchant,
                    amount: tx.amount,
                    date: tx.date,
                    reason: "Late-night transaction (\(hour):00) of \(AppFormatters.currency(tx.amount))",
                    riskScore: 0.7
                ))
            }

            let history = merchantHistory[tx.merchant] ?? []
            if history.count == 1 && tx.amount > 5_000 {
                alerts.append(AnomalyAlert(
                    merchant: tx.merchant,
                    amount: tx.amount,
                    date: tx.date,
                    reason: "First-time merchant with high amount.",
                    riskScore: 0.6
                ))
            }

            let avg = history.reduce(Decimal.zero) { $0 + $1.amount } / Decimal(max(history.count, 1))
            if history.count >= 3, tx.amount > avg * 5 {
                alerts.append(AnomalyAlert(
                    merchant: tx.merchant,
                    amount: tx.amount,
                    date: tx.date,
                    reason: "Charge is 5x typical \(tx.merchant) amount.",
                    riskScore: 0.75
                ))
            }
        }

        return alerts
            .sorted { $0.riskScore > $1.riskScore }
            .prefix(8)
            .map { $0 }
    }
}

/// Suggests best card/wallet for paying a given merchant.
public struct CashbackOptimizer {
    public init() {}

    public func suggest(for merchant: String) -> String? {
        let lower = merchant.lowercased()
        if lower.contains("swiggy") || lower.contains("zomato") {
            return "Swiggy/Zomato: HDFC Swiggy card or Amazon Pay ICICI usually best (5-10% back)."
        }
        if lower.contains("amazon") {
            return "Amazon: Amazon Pay ICICI card for 5% back on Prime."
        }
        if lower.contains("blinkit") || lower.contains("zepto") || lower.contains("bigbasket") {
            return "Grocery: Tata Neu Infinity / Axis Magnus for 1.5-2% reward points."
        }
        if lower.contains("uber") || lower.contains("ola") || lower.contains("rapido") {
            return "Cabs: HDFC Millennia for 5% via SmartBuy."
        }
        if lower.contains("netflix") || lower.contains("spotify") || lower.contains("prime") {
            return "OTT/subscriptions: Axis Magnus or HDFC Millennia for 5% via online shopping bonus."
        }
        return nil
    }
}

