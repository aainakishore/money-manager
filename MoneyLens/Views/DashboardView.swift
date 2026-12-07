import SwiftUI
import Charts

struct DashboardView: View {
    @EnvironmentObject private var store: SpendingStore
    @State private var month = Date()
    private var monthRows: [SpendTransaction] {
        store.expenseTransactions.filter { store.analyzer.calendar.isDate($0.date, equalTo: month, toGranularity: .month) }
    }
    private var total: Decimal { store.analyzer.monthlyTotal(for: store.expenseTransactions, containing: month) }
    private var categories: [CategorySpend] { store.analyzer.categoryBreakdown(for: store.expenseTransactions, containing: month) }
    private var merchants: [MerchantSpend] { store.analyzer.merchantBreakdown(for: store.expenseTransactions, containing: month) }

    var body: some View {
        NavigationStack {
            MoneyLensScreen {
                VStack(alignment: .leading, spacing: 16) {
                    #if !targetEnvironment(macCatalyst)
                    if !store.paymentQueue(includeConfirmed: false).isEmpty {
                        NavigationLink {
                            PayView()
                        } label: {
                            Label("Review pending UPI payments", systemImage: "clock")
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(SecondaryMoneyLensButtonStyle())
                    }
                    #endif
                    HStack(spacing: 8) {
                        Button { shiftMonth(-1) } label: {
                            Image(systemName: "chevron.left").frame(width: 44, height: 44)
                        }.accessibilityLabel("Previous month")
                        Button { month = Date() } label: {
                            Text(month.formatted(.dateTime.month(.wide).year()))
                                .font(.headline).foregroundStyle(MoneyLensTheme.text)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }.accessibilityHint("Return to the current month")
                        Button { shiftMonth(1) } label: {
                            Image(systemName: "chevron.right").frame(width: 44, height: 44)
                        }.accessibilityLabel("Next month")
                    }
                    .buttonStyle(.plain)
                    .background(MoneyLensTheme.elevated, in: RoundedRectangle(cornerRadius: 12))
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
            .toolbar {
                #if !targetEnvironment(macCatalyst)
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        PayView(startWithCamera: true)
                    } label: {
                        Label("Scan and pay", systemImage: "qrcode.viewfinder")
                    }
                }
                #endif
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink {
                        FamilyModeView()
                    } label: {
                        Label("Household plan", systemImage: "person.2")
                    }
                }
            }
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
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 16) {
                Text("Recorded spending").font(.subheadline).foregroundStyle(MoneyLensTheme.mutedText)
                Text(AppFormatters.currency(total))
                    .font(.system(.largeTitle, design: .default, weight: .semibold))
                    .monospacedDigit().foregroundStyle(MoneyLensTheme.text)
                    .lineLimit(1).minimumScaleFactor(0.65)
                Divider()
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 12) {
                        MetricTile(value: "\(rows.count)", title: "Expenses")
                        MetricTile(value: "\(Set(rows.map(\.merchant)).count)", title: "Merchants")
                        MetricTile(value: rows.isEmpty ? "—" : "\(itemizedPercent)%", title: "With items")
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        MetricTile(value: "\(rows.count)", title: "Expenses")
                        MetricTile(value: "\(Set(rows.map(\.merchant)).count)", title: "Merchants")
                        MetricTile(value: rows.isEmpty ? "—" : "\(itemizedPercent)%", title: "With items")
                    }
                }
            }
        }
    }
}

private struct MetricTile: View {
    var value: String
    var title: String
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(value).font(.title3.weight(.semibold)).monospacedDigit()
            Text(title).font(.caption).foregroundStyle(MoneyLensTheme.mutedText)
        }
        .fixedSize(horizontal: true, vertical: false)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct CategoryDonutCard: View {
    var categories: [CategorySpend]
    var total: Decimal

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 14) {
                MoneyLensSectionLabel(title: "Spending by category")
                if categories.isEmpty {
                    Text("No recorded spending this month.").font(.subheadline).foregroundStyle(MoneyLensTheme.mutedText)
                } else {
                    ForEach(categories) { row in
                        VStack(alignment: .leading, spacing: 7) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(row.category.title).font(.subheadline)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Text(AppFormatters.currency(row.amount))
                                    .font(.subheadline.weight(.semibold)).monospacedDigit()
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                            GeometryReader { proxy in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(MoneyLensTheme.border)
                                    Capsule().fill(MoneyLensTheme.teal)
                                        .frame(width: proxy.size.width * CGFloat(total > 0 ? max(0, min(1, row.amount.doubleValue / total.doubleValue)) : 0))
                                }
                            }.frame(height: 5)
                        }
                    }
                    if total > categories.reduce(Decimal.zero, { $0 + $1.amount }) {
                        Text("Showing top categories").font(.caption).foregroundStyle(MoneyLensTheme.mutedText)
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
                                .font(.subheadline)
                                .foregroundStyle(MoneyLensTheme.text.opacity(0.76))
                            Spacer()
                            Text(AppFormatters.currency(merchant.amount))
                                .font(.subheadline.weight(.semibold)).monospacedDigit()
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
                        .frame(height: 5)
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
