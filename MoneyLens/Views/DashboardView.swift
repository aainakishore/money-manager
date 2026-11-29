import SwiftUI
import Charts

struct DashboardView: View {
    @EnvironmentObject private var store: SpendingStore
    @State private var month = Date()
    private var monthRows: [SpendTransaction] {
        store.transactions.filter { store.analyzer.calendar.isDate($0.date, equalTo: month, toGranularity: .month) }
    }
    private var total: Decimal { store.analyzer.monthlyTotal(for: store.transactions, containing: month) }
    private var categories: [CategorySpend] { store.analyzer.categoryBreakdown(for: store.transactions, containing: month) }
    private var merchants: [MerchantSpend] { store.analyzer.merchantBreakdown(for: store.transactions, containing: month) }

    var body: some View {
        NavigationStack {
            MoneyLensScreen {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Button { shiftMonth(-1) } label: { Image(systemName: "chevron.left") }.accessibilityLabel("Previous month")
                        Text(month.formatted(.dateTime.month(.wide).year())).font(.title3.weight(.semibold))
                        Button { shiftMonth(1) } label: { Image(systemName: "chevron.right") }.accessibilityLabel("Next month")
                        Spacer()
                        Button("This month") { month = Date() }
                    }
                    MonthHeader(total: total, rows: monthRows)
                    #if targetEnvironment(macCatalyst)
                    HStack(alignment: .top, spacing: 18) {
                        MoneyLensCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Spending by category").font(.headline)
                                if categories.isEmpty { Text("No expenses this month.").foregroundStyle(.secondary) }
                                else {
                                    Chart(Array(categories.prefix(10))) { row in
                                        BarMark(x: .value("Amount (INR)", row.amount.doubleValue), y: .value("Category", row.category.title))
                                            .foregroundStyle(MoneyLensTheme.teal)
                                    }.frame(height: CGFloat(max(160, min(10, categories.count) * 28)))
                                    Text("Top 10 categories").font(.caption).foregroundStyle(.secondary)
                                }
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxWidth: .infinity)
                        MerchantBars(merchants: Array(merchants.prefix(10))).frame(maxWidth: .infinity)
                    }
                    RecentOrders(transactions: Array(monthRows.prefix(12)))
                    #else
                    CategoryDonutCard(categories: Array(categories.prefix(4)), total: total)
                    MerchantBars(merchants: Array(merchants.prefix(4)))
                    RecentOrders(transactions: Array(monthRows.prefix(3)))
                    #endif
                }
            }
            .navigationTitle("MoneyLens")
        }
    }

    private func shiftMonth(_ offset: Int) {
        if let next = store.analyzer.calendar.date(byAdding: .month, value: offset, to: month) { month = next }
    }
}

private struct MonthHeader: View {
    var total: Decimal
    var rows: [SpendTransaction]

    private var itemizedCount: Int { rows.filter { !$0.items.isEmpty }.count }
    private var itemizedPercent: Int { rows.isEmpty ? 0 : Int((Double(itemizedCount) / Double(rows.count) * 100).rounded()) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recorded spending").font(.subheadline).foregroundStyle(MoneyLensTheme.mutedText)
            Text(AppFormatters.currency(total)).font(.system(size: 34, weight: .bold, design: .rounded)).foregroundStyle(MoneyLensTheme.text)
            HStack(spacing: 10) {
                MetricTile(value: "\(rows.count)", title: "Expenses")
                MetricTile(value: "\(Set(rows.map(\.merchant)).count)", title: "Merchants")
                MetricTile(value: rows.isEmpty ? "—" : "\(itemizedPercent)%", title: "With items")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct MetricTile: View {
    var value: String
    var title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(MoneyLensTheme.text)
            Text(title)
                .font(.system(size: 9))
                .foregroundStyle(MoneyLensTheme.mutedText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(MoneyLensTheme.elevated)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(MoneyLensTheme.border.opacity(0.8), lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

private struct CategoryDonutCard: View {
    var categories: [CategorySpend]
    var total: Decimal

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 8) {
                MoneyLensSectionLabel(title: "By category")

                HStack(spacing: 10) {
                    DonutChart(categories: categories, total: total)
                        .frame(width: 110, height: 110)

                    VStack(spacing: 6) {
                        ForEach(categories) { categorySpend in
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(categorySpend.category.tint)
                                    .frame(width: 6, height: 6)

                                Text(categorySpend.category.title)
                                    .font(.system(size: 11))
                                    .foregroundStyle(MoneyLensTheme.text.opacity(0.72))
                                    .lineLimit(1)

                                Spacer(minLength: 8)

                                Text(AppFormatters.currency(categorySpend.amount))
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(MoneyLensTheme.text)
                            }
                        }
                    }
                }
            }
        }
    }
}

private struct DonutChart: View {
    var categories: [CategorySpend]
    var total: Decimal

    private var slices: [DonutSlice] {
        var start = 0.0
        return categories.map { category in
            let fraction = total > .zero ? category.amount.doubleValue / total.doubleValue : 0
            let slice = DonutSlice(
                category: category.category,
                amount: category.amount,
                start: start,
                end: start + fraction
            )
            start += fraction
            return slice
        }
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.07), lineWidth: 13)

            ForEach(slices) { slice in
                Circle()
                    .trim(from: slice.start, to: slice.end)
                    .stroke(
                        slice.category.tint,
                        style: StrokeStyle(lineWidth: 13, lineCap: .butt)
                    )
                    .rotationEffect(.degrees(-90))
            }

            VStack(spacing: 0) {
                Text(AppFormatters.currency(total))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(MoneyLensTheme.text)
                Text("Recorded total")
                    .font(.system(size: 8))
                    .foregroundStyle(MoneyLensTheme.mutedText)
            }
        }
    }
}

private struct DonutSlice: Identifiable {
    var id: SpendCategory { category }
    var category: SpendCategory
    var amount: Decimal
    var start: Double
    var end: Double
}

private struct MerchantBars: View {
    var merchants: [MerchantSpend]

    private var maxAmount: Decimal {
        merchants.map(\.amount).max() ?? 1
    }

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 8) {
                MoneyLensSectionLabel(title: "Top merchants")

                if merchants.isEmpty { Text("No merchant spending this month.").foregroundStyle(.secondary) }
                ForEach(merchants) { merchant in
                    VStack(spacing: 3) {
                        HStack {
                            Text(merchant.merchant)
                                .font(.system(size: 11))
                                .foregroundStyle(MoneyLensTheme.text.opacity(0.76))
                            Spacer()
                            Text(AppFormatters.currency(merchant.amount))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(MoneyLensTheme.text)
                        }

                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.white.opacity(0.08))
                                Capsule()
                                    .fill(color(for: merchant.merchant))
                                    .frame(width: proxy.size.width * widthRatio(for: merchant.amount))
                            }
                        }
                        .frame(height: 3)
                    }
                    .padding(.bottom, 4)
                }
            }
        }
    }

    private func widthRatio(for amount: Decimal) -> Double {
        guard maxAmount > .zero else { return 0 }
        return min(1, amount.doubleValue / maxAmount.doubleValue)
    }

    private func color(for merchant: String) -> Color {
        switch merchant.lowercased() {
        case "cred": MoneyLensTheme.red
        case "amazon": MoneyLensTheme.violet
        case "blinkit": MoneyLensTheme.teal
        case "swiggy": MoneyLensTheme.orange
        default: MoneyLensTheme.teal
        }
    }
}

private struct RecentOrders: View {
    var transactions: [SpendTransaction]

    var body: some View {
        MoneyLensCard(bottomSpacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                MoneyLensSectionLabel(title: "Recent orders")

                if transactions.isEmpty { Text("No expenses this month.").foregroundStyle(.secondary) }
                ForEach(transactions) { transaction in
                    TransactionRow(transaction: transaction, showsDivider: transaction.id != transactions.last?.id)
                }
            }
        }
    }
}
