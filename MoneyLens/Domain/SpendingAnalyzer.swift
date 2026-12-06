import Foundation

public struct SpendingAnalyzer {
    public var calendar: Calendar

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    public func monthlyTotal(
        for transactions: [SpendTransaction],
        containing date: Date = Date()
    ) -> Decimal {
        transactions
            .filter { calendar.isDate($0.date, equalTo: date, toGranularity: .month) }
            .reduce(Decimal.zero) { $0 + $1.amount }
    }

    public func categoryBreakdown(
        for transactions: [SpendTransaction],
        containing date: Date = Date()
    ) -> [CategorySpend] {
        let monthTransactions = transactions.filter {
            calendar.isDate($0.date, equalTo: date, toGranularity: .month)
        }

        let itemTotals = monthTransactions.reduce(into: [SpendCategory: Decimal]()) { result, transaction in
            let items = transaction.items.filter { $0.total > 0 }
            let subtotal = items.reduce(Decimal.zero) { $0 + $1.total }
            if subtotal > transaction.amount || items.isEmpty {
                result[transaction.category, default: .zero] += transaction.amount
            } else {
                for item in items {
                    result[item.category, default: .zero] += item.total
                }
                if transaction.amount > subtotal {
                    result[transaction.category, default: .zero] += transaction.amount - subtotal
                }
            }
        }

        return itemTotals
            .map(CategorySpend.init(category:amount:))
            .sorted { $0.amount > $1.amount }
    }

    public func subcategoryBreakdown(for transactions: [SpendTransaction], containing date: Date = Date()) -> [SubcategorySpend] {
        var totals: [String: SubcategorySpend] = [:]
        func add(_ category: SpendCategory, _ sub: String?, _ amount: Decimal) {
            let label = sub ?? "Unspecified"
            let key = category.rawValue + "|" + label
            if totals[key] == nil { totals[key] = SubcategorySpend(category: category, subcategory: label, amount: 0) }
            totals[key]?.amount += amount
        }
        for transaction in transactions where calendar.isDate(transaction.date, equalTo: date, toGranularity: .month) {
            let items = transaction.items.filter { $0.total > 0 }
            let subtotal = items.reduce(Decimal.zero) { $0 + $1.total }
            if items.isEmpty || subtotal > transaction.amount {
                add(transaction.category, transaction.subcategory, transaction.amount)
            } else {
                for item in items { add(item.category, item.subcategory, item.total) }
                if transaction.amount > subtotal { add(transaction.category, transaction.subcategory, transaction.amount - subtotal) }
            }
        }
        return totals.values.sorted { $0.amount > $1.amount }
    }

    public func merchantBreakdown(
        for transactions: [SpendTransaction],
        containing date: Date = Date()
    ) -> [MerchantSpend] {
        let monthTransactions = transactions.filter {
            calendar.isDate($0.date, equalTo: date, toGranularity: .month)
        }

        return monthTransactions
            .reduce(into: [String: Decimal]()) { result, transaction in
                result[transaction.merchant, default: .zero] += transaction.amount
            }
            .map(MerchantSpend.init(merchant:amount:))
            .sorted { $0.amount > $1.amount }
    }

    public func productHistories(for transactions: [SpendTransaction]) -> [ProductHistory] {
        let pattern = try? NSRegularExpression(pattern: #"(?i)\s*(\d+(?:\.\d+)?)\s*(kg|g|gm|grams?|ml|l|litres?|pcs?|pieces?|pack)\s*$"#)
        var groups: [String: ProductHistory] = [:]
        for transaction in transactions where transaction.currencyCode == "INR" {
            for item in transaction.items where item.quantity > 0 && item.unitPrice > 0 {
                let raw = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !raw.isEmpty, !raw.lowercased().hasPrefix("payment to"), transaction.source != .paymentNotification, transaction.source != .upiDeepLink, transaction.source != .bankFeed else { continue }
                var name = raw
                var unit = "recorded pack (size unconfirmed)"
                var size: Decimal = 1
                if let match = pattern?.firstMatch(in: raw, range: NSRange(raw.startIndex..., in: raw)),
                   let qtyRange = Range(match.range(at: 1), in: raw),
                   let unitRange = Range(match.range(at: 2), in: raw),
                   let whole = Range(match.range, in: raw),
                   let amount = Decimal(string: String(raw[qtyRange]), locale: Locale(identifier: "en_US_POSIX")), amount > 0 {
                    size = amount
                    name = raw[..<whole.lowerBound].trimmingCharacters(in: .whitespaces)
                    switch raw[unitRange].lowercased() {
                    case "g", "gm", "gram", "grams": unit = "kg"; size /= 1000
                    case "kg": unit = "kg"
                    case "ml": unit = "L"; size /= 1000
                    case "l", "litre", "litres": unit = "L"
                    case "pack": unit = "pack"
                    default: unit = "pc"
                    }
                }
                if let alias = item.productAlias?.trimmingCharacters(in: .whitespacesAndNewlines), !alias.isEmpty { name = alias }
                let normalized = name.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
                guard !normalized.isEmpty else { continue }
                let key = "\(normalized)|\(unit)"
                let purchase = ProductPurchase(id: item.id, transactionID: transaction.id, merchant: transaction.merchant, date: transaction.date, price: item.unitPrice / size)
                if groups[key] == nil {
                    groups[key] = ProductHistory(id: key, name: name, unit: unit, purchases: [])
                }
                groups[key]?.purchases.append(purchase)
            }
        }
        return groups.values.compactMap { history in
            guard Set(history.purchases.map(\.transactionID)).count >= 2 else { return nil }
            var copy = history
            copy.purchases.sort {
                if $0.date == $1.date { return $0.id.uuidString < $1.id.uuidString }
                return $0.date < $1.date
            }
            return copy
        }.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// Kept for existing callers that explicitly want price increases.
    public func priceIncreaseInsights(
        for transactions: [SpendTransaction],
        minimumPercentageIncrease: Decimal = 10
    ) -> [PriceChangeInsight] {
        productHistories(for: transactions).compactMap { history in
            guard let latest = history.purchases.last,
                  let previous = history.purchases.reversed().first(where: { $0.transactionID != latest.transactionID }),
                  previous.price > 0 else { return nil }
            let pct = (latest.price - previous.price) / previous.price * 100
            guard pct >= minimumPercentageIncrease else { return nil }
            return PriceChangeInsight(itemName: history.name, merchant: latest.merchant, previousPrice: previous.price, latestPrice: latest.price, percentageChange: pct, latestDate: latest.date)
        }.sorted { $0.percentageChange > $1.percentageChange }
    }

    public func monthOverMonthCategoryDeltas(
        for transactions: [SpendTransaction],
        containing date: Date = Date()
    ) -> [MonthOverMonthCategoryDelta] {
        guard let previousMonth = calendar.date(byAdding: .month, value: -1, to: date) else { return [] }

        let currentTotals = categoryTotals(for: transactions, containing: date)
        let previousTotals = categoryTotals(for: transactions, containing: previousMonth)
        let allCategories = Set(currentTotals.keys).union(previousTotals.keys)

        return allCategories
            .map {
                MonthOverMonthCategoryDelta(
                    category: $0,
                    currentMonthAmount: currentTotals[$0, default: .zero],
                    previousMonthAmount: previousTotals[$0, default: .zero]
                )
            }
            .sorted { abs(decimalToDouble($0.deltaAmount)) > abs(decimalToDouble($1.deltaAmount)) }
    }

    public func unusualWeeklySpendAlerts(
        for transactions: [SpendTransaction],
        containing date: Date = Date(),
        thresholdMultiple: Decimal = 3
    ) -> [SpendAnomaly] {
        guard let currentWeek = weekInterval(containing: date) else { return [] }

        var weeklyByCategory: [SpendCategory: [Date: Decimal]] = [:]
        for transaction in transactions {
            guard let weekStart = weekInterval(containing: transaction.date)?.start else { continue }
            weeklyByCategory[transaction.category, default: [:]][weekStart, default: .zero] += transaction.amount
        }

        return weeklyByCategory.compactMap { category, weeklyMap in
            let currentWeekSpend = weeklyMap[currentWeek.start, default: .zero]
            let historical = weeklyMap
                .filter { $0.key < currentWeek.start }
                .map(\.value)
                .sorted { $0 < $1 }

            guard !historical.isEmpty else { return nil }
            let baseline = historical[historical.count / 2] // median
            guard baseline > .zero,
                  currentWeekSpend >= baseline * thresholdMultiple else {
                return nil
            }

            return SpendAnomaly(
                category: category,
                baselineWeeklySpend: baseline,
                currentWeekSpend: currentWeekSpend
            )
        }
        .sorted { $0.multiple > $1.multiple }
    }

    public func savingsProjection(
        monthlyReduction: Decimal,
        annualRate: Decimal = 8
    ) -> SavingsProjection {
        let annualSavings = monthlyReduction * 12
        let growth = annualSavings * (annualRate / 100)
        return SavingsProjection(
            monthlyReduction: monthlyReduction,
            annualSavings: annualSavings,
            annualSavingsWithCompounding: annualSavings + growth
        )
    }

    public func recurringCharges(
        for transactions: [SpendTransaction],
        cadenceRangeDays: ClosedRange<Int> = 20 ... 40
    ) -> [RecurringChargeInsight] {
        let grouped = Dictionary(grouping: transactions) { $0.merchant }

        return grouped.compactMap { merchant, items in
            let ordered = items.sorted { $0.date < $1.date }
            guard ordered.count >= 3 else { return nil }

            let dayDiffs: [Int] = zip(ordered, ordered.dropFirst()).compactMap { lhs, rhs in
                let days = calendar.dateComponents([.day], from: lhs.date, to: rhs.date).day ?? 0
                return days > 0 ? days : nil
            }
            guard dayDiffs.count >= 2 else { return nil }

            let sortedDiffs = dayDiffs.sorted()
            let median = sortedDiffs[sortedDiffs.count / 2]
            guard cadenceRangeDays.contains(median) else { return nil }

            let avgAmount = ordered.reduce(Decimal.zero) { $0 + $1.amount } / Decimal(ordered.count)
            guard let lastDate = ordered.last?.date,
                  let nextDate = calendar.date(byAdding: .day, value: median, to: lastDate) else {
                return nil
            }

            return RecurringChargeInsight(
                merchant: merchant,
                averageAmount: avgAmount,
                cadenceDays: median,
                lastChargeDate: lastDate,
                predictedNextDate: nextDate
            )
        }
        .sorted { $0.averageAmount > $1.averageAmount }
    }

    public func merchantMonthlySeries(
        for transactions: [SpendTransaction],
        merchant: String,
        monthsBack: Int = 6,
        endingAt date: Date = Date()
    ) -> [MerchantMonthlyPoint] {
        guard monthsBack > 0 else { return [] }

        let merchantTx = transactions.filter { $0.merchant.caseInsensitiveCompare(merchant) == .orderedSame }
        return (0 ..< monthsBack).compactMap { offset in
            guard let monthDate = calendar.date(byAdding: .month, value: -(monthsBack - 1 - offset), to: date),
                  let start = calendar.date(from: calendar.dateComponents([.year, .month], from: monthDate)) else {
                return nil
            }

            let amount = merchantTx
                .filter { calendar.isDate($0.date, equalTo: start, toGranularity: .month) }
                .reduce(Decimal.zero) { $0 + $1.amount }

            return MerchantMonthlyPoint(merchant: merchant, monthStart: start, amount: amount)
        }
    }

    public func budgetStatuses(
        for transactions: [SpendTransaction],
        budgets: [SpendCategory: Decimal],
        containing date: Date = Date()
    ) -> [CategoryBudgetStatus] {
        let spentByCategory = categoryBreakdown(for: transactions, containing: date)
            .reduce(into: [SpendCategory: Decimal]()) { $0[$1.category] = $1.amount }

        let elapsed = monthElapsedRatio(for: date)

        return budgets.map { category, budget in
            CategoryBudgetStatus(
                category: category,
                monthlyBudget: budget,
                spentSoFar: spentByCategory[category, default: .zero],
                elapsedMonthRatio: elapsed
            )
        }
        .sorted { $0.usedRatio > $1.usedRatio }
    }

    public func goalProgress(
        for transactions: [SpendTransaction],
        merchant: String,
        targetMonthlyReduction: Decimal,
        containing date: Date = Date()
    ) -> GoalBucketProgress {
        let current = transactions
            .filter { $0.merchant.caseInsensitiveCompare(merchant) == .orderedSame }
            .filter { calendar.isDate($0.date, equalTo: date, toGranularity: .month) }
            .reduce(Decimal.zero) { $0 + $1.amount }

        let previousDate = calendar.date(byAdding: .month, value: -1, to: date) ?? date
        let previous = transactions
            .filter { $0.merchant.caseInsensitiveCompare(merchant) == .orderedSame }
            .filter { calendar.isDate($0.date, equalTo: previousDate, toGranularity: .month) }
            .reduce(Decimal.zero) { $0 + $1.amount }

        return GoalBucketProgress(
            merchant: merchant,
            targetMonthlyReduction: targetMonthlyReduction,
            currentMonthSpend: current,
            previousMonthSpend: previous
        )
    }

    public func averageOrderValue(
        for transactions: [SpendTransaction],
        merchant: String
    ) -> Decimal {
        let merchantTx = transactions.filter { $0.merchant.caseInsensitiveCompare(merchant) == .orderedSame }
        guard !merchantTx.isEmpty else { return 0 }
        return merchantTx.reduce(Decimal.zero) { $0 + $1.amount } / Decimal(merchantTx.count)
    }

    public func mostRepeatedItems(
        for transactions: [SpendTransaction],
        merchant: String,
        limit: Int = 6
    ) -> [MerchantItemFrequency] {
        let merchantItems = transactions
            .filter { $0.merchant.caseInsensitiveCompare(merchant) == .orderedSame }
            .flatMap { tx in tx.items.map { ($0.normalizedName, $0.name, $0.unitPrice, tx.date) } }

        let grouped = Dictionary(grouping: merchantItems) { $0.0 }
        return grouped.compactMap { _, values in
            guard let latest = values.max(by: { $0.3 < $1.3 }) else { return nil }
            return MerchantItemFrequency(
                itemName: latest.1,
                orderCount: values.count,
                latestUnitPrice: latest.2
            )
        }
        .sorted { $0.orderCount > $1.orderCount }
        .prefix(limit)
        .map { $0 }
    }

    public func itemInflationHeatmap(
        for transactions: [SpendTransaction],
        merchant: String,
        monthsBack: Int = 6,
        endingAt date: Date = Date()
    ) -> [ItemInflationCell] {
        let merchantTx = transactions.filter { $0.merchant.caseInsensitiveCompare(merchant) == .orderedSame }
        guard monthsBack > 0 else { return [] }

        var monthStarts: [Date] = []
        for offset in 0 ..< monthsBack {
            if let monthDate = calendar.date(byAdding: .month, value: -(monthsBack - 1 - offset), to: date),
               let start = calendar.date(from: calendar.dateComponents([.year, .month], from: monthDate)) {
                monthStarts.append(start)
            }
        }

        let topItemKeys = Dictionary(grouping: merchantTx.flatMap(\.items), by: \.normalizedName)
            .sorted { $0.value.count > $1.value.count }
            .prefix(4)
            .map { $0.key }

        var cells: [ItemInflationCell] = []
        for itemKey in topItemKeys {
            let display = topItemKeys.first == itemKey
                ? (topItemKeys.first.flatMap { _ in topItemDisplayName(key: itemKey, transactions: merchantTx) } ?? itemKey)
                : (topItemDisplayName(key: itemKey, transactions: merchantTx) ?? itemKey)

            for start in monthStarts {
                let monthItems = merchantTx
                    .filter { calendar.isDate($0.date, equalTo: start, toGranularity: .month) }
                    .flatMap(\.items)
                    .filter { $0.normalizedName == itemKey }
                let avg: Decimal
                if monthItems.isEmpty {
                    avg = 0
                } else {
                    avg = monthItems.reduce(Decimal.zero) { $0 + $1.unitPrice } / Decimal(monthItems.count)
                }
                cells.append(ItemInflationCell(itemName: display, monthStart: start, avgUnitPrice: avg))
            }
        }
        return cells
    }

    public func netWorthTimeline(
        snapshots: [NetWorthSnapshot],
        assets: [AssetAccount],
        liabilities: [LiabilityAccount],
        endingAt date: Date = Date()
    ) -> [NetWorthSnapshot] {
        var combined = snapshots

        let assetsTotal = assets.reduce(Decimal.zero) { $0 + $1.balance }
        let liabilitiesTotal = liabilities.reduce(Decimal.zero) { $0 + $1.outstanding }

        if !assets.isEmpty || !liabilities.isEmpty {
            combined.append(
                NetWorthSnapshot(
                    date: date,
                    assetsTotal: assetsTotal,
                    liabilitiesTotal: liabilitiesTotal
                )
            )
        }

        return combined.sorted { $0.date < $1.date }
    }

    public func cashflowForecast(
        for transactions: [SpendTransaction],
        liabilities: [LiabilityAccount],
        windowDays: Int,
        endingAt date: Date = Date()
    ) -> CashflowForecast {
        guard windowDays > 0 else {
            return CashflowForecast(windowDays: 0, expectedOutflow: 0, expectedRecurringOutflow: 0, emiOutflow: 0)
        }

        let last90Window = calendar.date(byAdding: .day, value: -90, to: date) ?? date
        let recent = transactions.filter { $0.date >= last90Window && $0.date <= date }

        let totalRecent = recent.reduce(Decimal.zero) { $0 + $1.amount }
        let avgDailyOutflow = totalRecent / Decimal(90)
        let expectedOutflow = avgDailyOutflow * Decimal(windowDays)

        let recurring = recurringCharges(for: transactions)
        let recurringMonthly = recurring.reduce(Decimal.zero) { $0 + $1.averageAmount }
        let recurringOutflow = recurringMonthly * Decimal(windowDays) / Decimal(30)

        let monthsInWindow = Double(windowDays) / 30.0
        let emiMonthly = liabilities.reduce(Decimal.zero) { $0 + $1.emiAmount }
        let emiOutflow = emiMonthly * Decimal(monthsInWindow)

        return CashflowForecast(
            windowDays: windowDays,
            expectedOutflow: max(0, expectedOutflow - recurringOutflow),
            expectedRecurringOutflow: recurringOutflow,
            emiOutflow: emiOutflow
        )
    }

    private func categoryTotals(for transactions: [SpendTransaction], containing date: Date) -> [SpendCategory: Decimal] {
        categoryBreakdown(for: transactions, containing: date)
            .reduce(into: [SpendCategory: Decimal]()) { $0[$1.category] = $1.amount }
    }

    private func weekInterval(containing date: Date) -> DateInterval? {
        calendar.dateInterval(of: .weekOfYear, for: date)
    }

    private func monthElapsedRatio(for date: Date) -> Double {
        guard let day = calendar.dateComponents([.day], from: date).day,
              let range = calendar.range(of: .day, in: .month, for: date),
              !range.isEmpty else {
            return 0.5
        }
        return min(1.0, Double(day) / Double(range.count))
    }

    private func topItemDisplayName(key: String, transactions: [SpendTransaction]) -> String? {
        transactions
            .flatMap(\.items)
            .filter { $0.normalizedName == key }
            .sorted { $0.name.count > $1.name.count }
            .first?
            .name
    }

    private func decimalToDouble(_ value: Decimal) -> Double {
        NSDecimalNumber(decimal: value).doubleValue
    }
}

private struct ItemPriceEvent {
    var normalizedName: String
    var displayName: String
    var merchant: String
    var unitPrice: Decimal
    var date: Date
}


/// Shared query rules used by the expense browser. Filtering never mutates records.
public enum ExpenseQuery {
    public static func merchantKey(_ value: String) -> String {
        value.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    public static func matches(_ tx: SpendTransaction, search: String = "", category: SpendCategory? = nil, start: Date? = nil, endExclusive: Date? = nil) -> Bool {
        if let start, tx.date < start { return false }
        if let endExclusive, tx.date >= endExclusive { return false }
        if let category, tx.category != category && !tx.items.contains(where: { $0.category == category }) { return false }
        let terms = search.lowercased().split(whereSeparator: \.isWhitespace)
        let text = ([tx.merchant, tx.category.title, tx.creditKind?.rawValue ?? "", tx.isCredit ? "credit" : "debit expense", tx.subcategory ?? "", tx.receipt?.invoiceNumber ?? ""] + tx.items.flatMap { [$0.name, $0.productAlias ?? "", $0.category.title, $0.subcategory ?? ""] }).joined(separator: " ").lowercased()
        return terms.allSatisfy { text.contains($0) }
    }
}
