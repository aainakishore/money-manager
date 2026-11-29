import Charts
import SwiftUI

struct InsightsView: View {
    @EnvironmentObject private var store: SpendingStore
    @EnvironmentObject private var lockManager: AppLockManager
    @State private var monthlyCut: Double = 200
    @State private var includeGrowth = false
    @State private var selectedMerchant: String = "Swiggy"
    @State private var selectedTrendMerchant: String = "Blinkit"
    @State private var selectedBudgetCategory: SpendCategory = .foodDelivery
    @State private var goalMerchant: String = "Swiggy"
    @State private var goalCut: Double = 200

    private var projection: SavingsProjection {
        store.analyzer.savingsProjection(monthlyReduction: Decimal(monthlyCut), annualRate: 8)
    }

    private var merchants: [String] {
        let names = store.merchantBreakdown.map(\.merchant)
        return names.isEmpty ? ["Swiggy"] : names
    }

    var body: some View {
        NavigationStack {
            MoneyLensScreen {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Insights")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(MoneyLensTheme.text)

                    ProductHistoryCard(histories: store.analyzer.productHistories(for: store.transactions))
                    IndiaSubcategoryCard(rows: store.analyzer.subcategoryBreakdown(for: store.transactions, containing: store.selectedMonth))

                    if !store.unusualSpendAlerts.isEmpty {
                        ForEach(store.unusualSpendAlerts) { alert in
                            UnusualSpendAlertCard(alert: alert)
                        }
                    }

                    BudgetGuardrailsCard(
                        statuses: store.budgetStatuses,
                        selectedCategory: $selectedBudgetCategory,
                        budgetAmount: Binding(
                            get: { store.categoryBudgets[selectedBudgetCategory]?.doubleValue ?? 0 },
                            set: { store.setBudget(for: selectedBudgetCategory, amount: Decimal($0)) }
                        )
                    )

                    MonthOverMonthCard(deltas: store.monthOverMonthDeltas)

                    WhatIfCalculatorCard(
                        monthlyCut: $monthlyCut,
                        includeGrowth: $includeGrowth,
                        selectedMerchant: $selectedMerchant,
                        merchants: merchants,
                        projection: projection
                    )

                    GoalBucketCard(
                        merchants: merchants,
                        selectedMerchant: $goalMerchant,
                        targetCut: $goalCut,
                        progress: store.goalProgress(
                            merchant: goalMerchant,
                            targetMonthlyReduction: Decimal(goalCut)
                        )
                    )

                    SubscriptionAuditCard(recurring: store.recurringCharges)

                    DedupeQueueCard(matches: store.dedupeQueue())

                    NetWorthSummaryCard()
                    CashflowForecastCard(
                        forecast30: store.cashflowForecast(windowDays: 30),
                        forecast90: store.cashflowForecast(windowDays: 90)
                    )

                    ActionQueueCard(actions: store.weeklyActionQueue)
                    MonthlyJournalCard(journal: store.monthlyJournal)
                    FraudAlertsCard(alerts: store.fraudAlerts)
                    QuickLinksCard()

                    MerchantTrendChartCard(
                        merchant: selectedTrendMerchant,
                        merchants: merchants,
                        points: store.merchantMonthlySeries(merchant: selectedTrendMerchant, monthsBack: 6),
                        onSelectMerchant: { selectedTrendMerchant = $0 }
                    )

                    SecuritySettingsCard(lockManager: lockManager)

                    // Product purchase history above replaces generic hardcoded price alerts.

                    SourcePlanCard()
                }
            }
            .navigationTitle("Insights")
            .onAppear {
                if !merchants.contains(selectedMerchant), let first = merchants.first {
                    selectedMerchant = first
                }
                if !merchants.contains(selectedTrendMerchant), let first = merchants.first {
                    selectedTrendMerchant = first
                }
                if !merchants.contains(goalMerchant), let first = merchants.first {
                    goalMerchant = first
                }
            }
        }
    }
}

private struct ActionQueueCard: View {
    var actions: [AIActionItem]

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 6) {
                MoneyLensSectionLabel(title: "AI action queue")
                if actions.isEmpty {
                    Text("No urgent actions this week. Keep going!")
                        .font(.system(size: 11))
                        .foregroundStyle(MoneyLensTheme.mutedText)
                } else {
                    ForEach(actions) { action in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(action.title)
                                .font(.system(size: 12, weight: .semibold))
                            Text(action.rationale)
                                .font(.system(size: 10))
                                .foregroundStyle(MoneyLensTheme.mutedText)
                            Text("Estimated impact: \(AppFormatters.currency(action.impactValue))")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(MoneyLensTheme.teal)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
    }
}

private struct MonthlyJournalCard: View {
    var journal: MonthlyJournal

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 6) {
                MoneyLensSectionLabel(title: "Monthly journal · \(journal.monthLabel)")
                Text(journal.summary)
                    .font(.system(size: 12, weight: .semibold))

                if !journal.wins.isEmpty {
                    Text("Wins")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(MoneyLensTheme.teal)
                    ForEach(journal.wins, id: \.self) { win in
                        Text("• \(win)")
                            .font(.system(size: 10))
                            .foregroundStyle(MoneyLensTheme.mutedText)
                    }
                }

                if !journal.concerns.isEmpty {
                    Text("Watch areas")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(MoneyLensTheme.orange)
                    ForEach(journal.concerns, id: \.self) { concern in
                        Text("• \(concern)")
                            .font(.system(size: 10))
                            .foregroundStyle(MoneyLensTheme.mutedText)
                    }
                }
            }
        }
    }
}

private struct FraudAlertsCard: View {
    var alerts: [AnomalyAlert]

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 6) {
                MoneyLensSectionLabel(title: "Fraud anomaly radar")
                if alerts.isEmpty {
                    Text("No suspicious patterns detected.")
                        .font(.system(size: 11))
                        .foregroundStyle(MoneyLensTheme.mutedText)
                } else {
                    ForEach(alerts) { alert in
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(alert.merchant)
                                    .font(.system(size: 12, weight: .semibold))
                                Spacer()
                                Text(AppFormatters.currency(alert.amount))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(MoneyLensTheme.red)
                            }
                            Text(alert.reason)
                                .font(.system(size: 10))
                                .foregroundStyle(MoneyLensTheme.mutedText)
                            Text(AppFormatters.shortDate.string(from: alert.date))
                                .font(.system(size: 9))
                                .foregroundStyle(MoneyLensTheme.mutedText)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
    }
}

private struct QuickLinksCard: View {
    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 6) {
                MoneyLensSectionLabel(title: "Tools")
                NavigationLink {
                    SourcesView()
                } label: {
                    HStack {
                        Label("Sources, sync & backups", systemImage: "arrow.triangle.2.circlepath")
                            .font(.system(size: 12, weight: .semibold))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10))
                    }
                    .foregroundStyle(MoneyLensTheme.teal)
                }

                NavigationLink {
                    PortfolioView()
                } label: {
                    HStack {
                        Label("Portfolio + tax preview", systemImage: "chart.pie.fill")
                            .font(.system(size: 12, weight: .semibold))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10))
                    }
                    .foregroundStyle(MoneyLensTheme.teal)
                }

                NavigationLink {
                    BillsCockpitView()
                } label: {
                    HStack {
                        Label("Bills cockpit", systemImage: "calendar.badge.exclamationmark")
                            .font(.system(size: 12, weight: .semibold))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10))
                    }
                    .foregroundStyle(MoneyLensTheme.teal)
                }

                NavigationLink {
                    SecurityCenterView()
                } label: {
                    HStack {
                        Label("Security center", systemImage: "shield.lefthalf.filled")
                            .font(.system(size: 12, weight: .semibold))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10))
                    }
                    .foregroundStyle(MoneyLensTheme.teal)
                }
            }
        }
    }
}

private struct NetWorthSummaryCard: View {
    @EnvironmentObject private var store: SpendingStore

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 8) {
                MoneyLensSectionLabel(title: "Net worth")

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Current")
                            .font(.system(size: 10))
                            .foregroundStyle(MoneyLensTheme.mutedText)
                        Text(AppFormatters.currency(store.currentNetWorth))
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(store.currentNetWorth >= 0 ? MoneyLensTheme.teal : MoneyLensTheme.red)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Assets \(AppFormatters.currency(store.totalAssets))")
                            .font(.system(size: 10))
                            .foregroundStyle(MoneyLensTheme.mutedText)
                        Text("Liabilities \(AppFormatters.currency(store.totalLiabilities))")
                            .font(.system(size: 10))
                            .foregroundStyle(MoneyLensTheme.mutedText)
                    }
                }

                NavigationLink {
                    NetWorthManagerView()
                } label: {
                    HStack {
                        Text("Manage accounts and liabilities")
                            .font(.system(size: 11, weight: .semibold))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(MoneyLensTheme.teal)
                }
            }
        }
    }
}

private struct CashflowForecastCard: View {
    var forecast30: CashflowForecast
    var forecast90: CashflowForecast

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 8) {
                MoneyLensSectionLabel(title: "Cashflow forecast")

                ForecastRow(forecast: forecast30, label: "Next 30 days")
                ForecastRow(forecast: forecast90, label: "Next 90 days")
            }
        }
    }
}

private struct ForecastRow: View {
    var forecast: CashflowForecast
    var label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(label)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(MoneyLensTheme.text)
                Spacer()
                Text(AppFormatters.currency(forecast.totalProjected))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(MoneyLensTheme.orange)
            }
            Text("Recurring \(AppFormatters.currency(forecast.expectedRecurringOutflow)) · EMI \(AppFormatters.currency(forecast.emiOutflow)) · Discretionary \(AppFormatters.currency(forecast.expectedOutflow))")
                .font(.system(size: 9))
                .foregroundStyle(MoneyLensTheme.mutedText)
        }
    }
}

private struct SubscriptionAuditCard: View {
    @EnvironmentObject private var store: SpendingStore
    var recurring: [RecurringChargeInsight]

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 8) {
                MoneyLensSectionLabel(title: "Subscription audit")

                if recurring.isEmpty {
                    Text("No strong recurring patterns detected yet.")
                        .font(.system(size: 11))
                        .foregroundStyle(MoneyLensTheme.mutedText)
                } else {
                    ForEach(recurring.prefix(5)) { charge in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(charge.merchant)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(MoneyLensTheme.text)
                                Spacer()
                                Text(AppFormatters.currency(charge.averageAmount))
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(MoneyLensTheme.orange)
                            }

                            Text("Every ~\(charge.cadenceDays) days. Next around \(AppFormatters.shortDate.string(from: charge.predictedNextDate)).")
                                .font(.system(size: 10))
                                .foregroundStyle(MoneyLensTheme.mutedText)

                            HStack(spacing: 6) {
                                Button("Keep") { store.setSubscriptionAction(for: charge.merchant, action: "keep") }
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(store.subscriptionAction(for: charge.merchant) == "keep" ? MoneyLensTheme.teal : MoneyLensTheme.text)

                                Button("Remind") { store.setSubscriptionAction(for: charge.merchant, action: "remind") }
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(store.subscriptionAction(for: charge.merchant) == "remind" ? MoneyLensTheme.orange : MoneyLensTheme.text)

                                Button("Cancel guide") { store.setSubscriptionAction(for: charge.merchant, action: "cancel") }
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(store.subscriptionAction(for: charge.merchant) == "cancel" ? MoneyLensTheme.red : MoneyLensTheme.text)

                                Button("Ignore") { store.setSubscriptionAction(for: charge.merchant, action: "ignore") }
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(store.subscriptionAction(for: charge.merchant) == "ignore" ? .gray : MoneyLensTheme.text)
                            }

                            if let action = store.subscriptionAction(for: charge.merchant) {
                                Text("Action: \(action.capitalized)")
                                    .font(.system(size: 10))
                                    .foregroundStyle(MoneyLensTheme.mutedText)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
    }
}

private struct DedupeQueueCard: View {
    var matches: [DedupeMatch]

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 8) {
                MoneyLensSectionLabel(title: "Smart dedupe queue")
                Text(matches.isEmpty
                     ? "No high-confidence overlap candidates right now."
                     : "\(matches.count) potential overlaps detected for manual review.")
                    .font(.system(size: 11))
                    .foregroundStyle(MoneyLensTheme.mutedText)

                NavigationLink {
                    DedupeReviewView()
                } label: {
                    HStack {
                        Text("Review dedupe candidates")
                            .font(.system(size: 11, weight: .semibold))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(MoneyLensTheme.teal)
                }
            }
        }
    }
}

private struct BudgetGuardrailsCard: View {
    var statuses: [CategoryBudgetStatus]
    @Binding var selectedCategory: SpendCategory
    @Binding var budgetAmount: Double

    private var selectedStatus: CategoryBudgetStatus? {
        statuses.first { $0.category == selectedCategory }
    }

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 8) {
                MoneyLensSectionLabel(title: "Budget guardrails")

                HStack {
                    Menu(selectedCategory.title) {
                        ForEach(SpendCategory.allCases) { category in
                            Button(category.title) { selectedCategory = category }
                        }
                    }
                    .font(.system(size: 11, weight: .semibold))

                    Spacer()
                    Text("Budget: \(AppFormatters.currency(Decimal(budgetAmount)))")
                        .font(.system(size: 11, weight: .semibold))
                }

                Slider(value: $budgetAmount, in: 500 ... 30_000, step: 100)
                    .tint(MoneyLensTheme.teal)

                if let status = selectedStatus {
                    let used = Int(status.usedRatio * 100)
                    let elapsed = Int(status.elapsedMonthRatio * 100)
                    Text("Used \(used)% by day pace \(elapsed)%")
                        .font(.system(size: 11))
                        .foregroundStyle(status.isPaceHigh ? MoneyLensTheme.red : MoneyLensTheme.teal)
                    if status.isPaceHigh {
                        Text("Pace alert: spending is running ahead of month progress.")
                            .font(.system(size: 10))
                            .foregroundStyle(MoneyLensTheme.orange)
                    }
                }
            }
        }
    }
}

private struct GoalBucketCard: View {
    var merchants: [String]
    @Binding var selectedMerchant: String
    @Binding var targetCut: Double
    var progress: GoalBucketProgress

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 8) {
                MoneyLensSectionLabel(title: "Goal bucket")

                HStack {
                    Menu(selectedMerchant) {
                        ForEach(merchants, id: \.self) { merchant in
                            Button(merchant) { selectedMerchant = merchant }
                        }
                    }
                    .font(.system(size: 11, weight: .semibold))

                    Spacer()
                    Text("Cut \(AppFormatters.currency(Decimal(targetCut))) / month")
                        .font(.system(size: 11, weight: .semibold))
                }

                Slider(value: $targetCut, in: 50 ... 5_000, step: 50)
                    .tint(MoneyLensTheme.teal)

                HStack(spacing: 10) {
                    ProgressRing(progress: progress.progressRatio)
                        .frame(width: 52, height: 52)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Achieved: \(AppFormatters.currency(progress.achievedReduction))")
                            .font(.system(size: 11, weight: .semibold))
                        Text("Current: \(AppFormatters.currency(progress.currentMonthSpend)) vs Prev: \(AppFormatters.currency(progress.previousMonthSpend))")
                            .font(.system(size: 10))
                            .foregroundStyle(MoneyLensTheme.mutedText)
                    }
                }
            }
        }
    }
}

private struct ProgressRing: View {
    var progress: Double
    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.12), lineWidth: 7)
            Circle()
                .trim(from: 0, to: min(1, max(0, progress)))
                .stroke(MoneyLensTheme.teal, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int(min(1, max(0, progress)) * 100))%")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(MoneyLensTheme.text)
        }
    }
}

private struct MerchantTrendChartCard: View {
    @EnvironmentObject private var store: SpendingStore
    var merchant: String
    var merchants: [String]
    var points: [MerchantMonthlyPoint]
    var onSelectMerchant: (String) -> Void

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 8) {
                MoneyLensSectionLabel(title: "Merchant price history (6 months)")

                Menu(merchant) {
                    ForEach(merchants, id: \.self) { value in
                        Button(value) { onSelectMerchant(value) }
                    }
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(MoneyLensTheme.text)

                if points.allSatisfy({ $0.amount == 0 }) {
                    Text("No trend data for \(merchant) in the last 6 months.")
                        .font(.system(size: 11))
                        .foregroundStyle(MoneyLensTheme.mutedText)
                } else {
                    Chart(points) { point in
                        LineMark(
                            x: .value("Month", point.monthStart),
                            y: .value("Spend", point.amount.doubleValue)
                        )
                        .foregroundStyle(MoneyLensTheme.teal)

                        PointMark(
                            x: .value("Month", point.monthStart),
                            y: .value("Spend", point.amount.doubleValue)
                        )
                        .foregroundStyle(MoneyLensTheme.teal)
                    }
                    .frame(height: 150)
                    .chartXAxis {
                        AxisMarks(values: .stride(by: .month)) { _ in
                            AxisGridLine(stroke: .init(lineWidth: 0.3))
                            AxisValueLabel(format: .dateTime.month(.abbreviated))
                                .font(.system(size: 9))
                        }
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading) { value in
                            AxisGridLine(stroke: .init(lineWidth: 0.3))
                            AxisValueLabel {
                                if let amount = value.as(Double.self) {
                                    Text(AppFormatters.currency(Decimal(amount)))
                                        .font(.system(size: 9))
                                }
                            }
                        }
                    }
                }

                NavigationLink {
                    MerchantInsightDetailView(merchant: merchant)
                } label: {
                    HStack {
                        Text("Open merchant drilldown")
                            .font(.system(size: 11, weight: .semibold))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(MoneyLensTheme.teal)
                    .padding(.top, 2)
                }
            }
        }
    }
}

struct MerchantInsightDetailView: View {
    @EnvironmentObject private var store: SpendingStore
    var merchant: String

    private var avgOrder: Decimal { store.averageOrderValue(merchant: merchant) }
    private var repeatedItems: [MerchantItemFrequency] { store.mostRepeatedItems(merchant: merchant) }
    private var heatmapCells: [ItemInflationCell] { store.itemInflationHeatmap(merchant: merchant, monthsBack: 6) }

    var body: some View {
        MoneyLensScreen {
            VStack(alignment: .leading, spacing: 10) {
                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(merchant)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(MoneyLensTheme.text)
                        Text("Avg order: \(AppFormatters.currency(avgOrder))")
                            .font(.system(size: 11))
                            .foregroundStyle(MoneyLensTheme.mutedText)
                    }
                }

                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 6) {
                        MoneyLensSectionLabel(title: "Most repeated items")
                        ForEach(repeatedItems.prefix(6)) { item in
                            HStack {
                                Text(item.itemName)
                                    .font(.system(size: 11, weight: .semibold))
                                    .lineLimit(1)
                                Spacer()
                                Text("\(item.orderCount)x")
                                    .font(.system(size: 10))
                                    .foregroundStyle(MoneyLensTheme.mutedText)
                                Text(AppFormatters.currency(item.latestUnitPrice))
                                    .font(.system(size: 10, weight: .semibold))
                            }
                        }
                    }
                }

                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 6) {
                        MoneyLensSectionLabel(title: "Inflation heatmap")
                        if heatmapCells.isEmpty {
                            Text("Not enough item history yet.")
                                .font(.system(size: 11))
                                .foregroundStyle(MoneyLensTheme.mutedText)
                        } else {
                            let items = Array(Set(heatmapCells.map(\.itemName))).sorted()
                            let months = Array(Set(heatmapCells.map(\.monthStart))).sorted()

                            ForEach(items, id: \.self) { item in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item)
                                        .font(.system(size: 10, weight: .semibold))
                                    HStack(spacing: 4) {
                                        ForEach(months, id: \.timeIntervalSince1970) { month in
                                            let value = heatmapCells.first(where: { $0.itemName == item && $0.monthStart == month })?.avgUnitPrice ?? 0
                                            Rectangle()
                                                .fill(heatColor(for: value))
                                                .frame(width: 18, height: 14)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 2)
                                                        .stroke(Color.white.opacity(0.1), lineWidth: 0.3)
                                                )
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(merchant)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func heatColor(for value: Decimal) -> Color {
        let v = value.doubleValue
        if v <= 0 { return Color.gray.opacity(0.2) }
        if v < 50 { return MoneyLensTheme.teal.opacity(0.35) }
        if v < 120 { return MoneyLensTheme.orange.opacity(0.55) }
        return MoneyLensTheme.red.opacity(0.6)
    }
}

private struct SecuritySettingsCard: View {
    @ObservedObject var lockManager: AppLockManager

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 8) {
                MoneyLensSectionLabel(title: "Security")

                Toggle("Require device authentication on app open", isOn: enabledBinding)
                    .font(.system(size: 11))
                    .tint(MoneyLensTheme.teal)

                Text(lockManager.isEnabled
                     ? "MoneyLens will lock when app goes to background."
                     : "Lock is off. Anyone with device access can open MoneyLens.")
                    .font(.system(size: 11))
                    .foregroundStyle(MoneyLensTheme.mutedText)
            }
        }
    }

    private var enabledBinding: Binding<Bool> {
        Binding(
            get: { lockManager.isEnabled },
            set: { newValue in
                lockManager.isEnabled = newValue
                if !newValue {
                    Task { await lockManager.unlock() }
                }
            }
        )
    }
}

private struct UnusualSpendAlertCard: View {
    var alert: SpendAnomaly

    private var multipleText: String {
        String(format: "%.1fx", alert.multiple.doubleValue)
    }

    var body: some View {
        InsightCard(
            symbol: "exclamationmark.triangle.fill",
            tint: MoneyLensTheme.orange,
            title: "Unusual spend: \(alert.category.title)",
            message: "This week is \(multipleText) your usual. \(AppFormatters.currency(alert.currentWeekSpend)) vs baseline \(AppFormatters.currency(alert.baselineWeeklySpend))."
        )
    }
}

private struct MonthOverMonthCard: View {
    var deltas: [MonthOverMonthCategoryDelta]

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 8) {
                MoneyLensSectionLabel(title: "This month vs last month")

                if deltas.isEmpty {
                    Text("Need at least two months of transactions for comparison.")
                        .font(.system(size: 11))
                        .foregroundStyle(MoneyLensTheme.mutedText)
                } else {
                    ForEach(deltas.prefix(6)) { delta in
                        HStack(spacing: 6) {
                            Image(systemName: delta.category.symbolName)
                                .font(.system(size: 12, weight: .semibold))
                                .frame(width: 14)
                                .foregroundStyle(delta.category.tint)
                            Text(delta.category.title)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(MoneyLensTheme.text)

                            Spacer(minLength: 8)

                            Text("\(AppFormatters.currency(delta.currentMonthAmount))")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(MoneyLensTheme.text)

                            Text(deltaTag(delta))
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(delta.deltaAmount >= 0 ? MoneyLensTheme.red : MoneyLensTheme.teal)
                        }
                    }
                }
            }
        }
    }

    private func deltaTag(_ delta: MonthOverMonthCategoryDelta) -> String {
        let sign = delta.deltaAmount >= 0 ? "+" : ""
        if let percent = delta.deltaPercent {
            return "\(sign)\(AppFormatters.percent(percent))"
        }
        return "\(sign)\(AppFormatters.currency(delta.deltaAmount))"
    }
}

private struct WhatIfCalculatorCard: View {
    @Binding var monthlyCut: Double
    @Binding var includeGrowth: Bool
    @Binding var selectedMerchant: String
    var merchants: [String]
    var projection: SavingsProjection

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 8) {
                MoneyLensSectionLabel(title: "What-if savings calculator")

                HStack {
                    Text("Cut")
                        .font(.system(size: 11))
                        .foregroundStyle(MoneyLensTheme.mutedText)
                    Text(AppFormatters.currency(Decimal(monthlyCut)))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(MoneyLensTheme.teal)
                    Text("/ month on")
                        .font(.system(size: 11))
                        .foregroundStyle(MoneyLensTheme.mutedText)

                    Menu(selectedMerchant) {
                        ForEach(merchants, id: \.self) { merchant in
                            Button(merchant) { selectedMerchant = merchant }
                        }
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(MoneyLensTheme.text)

                    Spacer()
                }

                Slider(value: $monthlyCut, in: 50 ... 2_000, step: 50)
                    .tint(MoneyLensTheme.teal)

                Toggle("Include simple 8% annual growth", isOn: $includeGrowth)
                    .font(.system(size: 11))
                    .tint(MoneyLensTheme.teal)

                let yearly = includeGrowth ? projection.annualSavingsWithCompounding : projection.annualSavings
                Text("Projected 1-year savings: \(AppFormatters.currency(yearly))")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(MoneyLensTheme.text)
            }
        }
    }
}

private struct PriceInsightCard: View {
    var insight: PriceChangeInsight

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 12, weight: .bold))
                        Text("Price increased - \(insight.merchant)")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(MoneyLensTheme.red)

                    Spacer()

                    Text("+\(AppFormatters.percent(insight.percentageChange))")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(MoneyLensTheme.red)
                }

                Text(insight.itemName)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(MoneyLensTheme.text)

                Text("\(AppFormatters.currency(insight.previousPrice)) to \(AppFormatters.currency(insight.latestPrice))")
                    .font(.system(size: 11))
                    .foregroundStyle(MoneyLensTheme.mutedText)
            }
        }
    }
}

private struct InsightCard: View {
    var symbol: String
    var tint: Color
    var title: String
    var message: String

    var body: some View {
        MoneyLensCard {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(MoneyLensTheme.text)

                    Text(message)
                        .font(.system(size: 11))
                        .lineSpacing(2)
                        .foregroundStyle(MoneyLensTheme.mutedText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

private struct SourcePlanCard: View {
    private let rows = [
        SourcePlanRow(symbol: "doc.on.clipboard.fill", title: "Copy and paste", message: "Works now for order confirmations and receipt text."),
        SourcePlanRow(symbol: "square.and.arrow.up.fill", title: "Share extension", message: "Next target: one-tap import from another app's share sheet."),
        SourcePlanRow(symbol: "camera.viewfinder", title: "Screenshot OCR", message: "Works now through Photos and Apple's Vision text recognition.")
    ]

    var body: some View {
        MoneyLensCard(bottomSpacing: 10) {
            VStack(alignment: .leading, spacing: 9) {
                MoneyLensSectionLabel(title: "Share orders into the app")

                ForEach(rows) { row in
                    HStack(alignment: .top, spacing: 9) {
                        Image(systemName: row.symbol)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(MoneyLensTheme.teal)
                            .frame(width: 22)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(row.title)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(MoneyLensTheme.text)

                            Text(row.message)
                                .font(.system(size: 11))
                                .foregroundStyle(MoneyLensTheme.mutedText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
    }
}

private struct SourcePlanRow: Identifiable {
    var id: String { title }
    var symbol: String
    var title: String
    var message: String
}


private struct ProductHistoryCard: View {
    var histories: [ProductHistory]
    @State private var search = ""
    private var visible: [ProductHistory] {
        search.isEmpty ? histories : histories.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Product purchase history").font(.headline)
                TextField("Search products", text: $search).textFieldStyle(.roundedBorder)
                if visible.isEmpty {
                    Text("No comparable repeated purchases yet. Add the same product to two expenses, with matching or convertible pack sizes.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                ForEach(visible) { history in
                    DisclosureGroup {
                        ForEach(history.purchases.reversed()) { purchase in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(purchase.merchant)
                                    Text(AppFormatters.shortDate.string(from: purchase.date)).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(AppFormatters.currency(purchase.price))
                            }.padding(.vertical, 3)
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(history.name).fontWeight(.semibold)
                            if let cheapest = history.purchases.min(by: { $0.price < $1.price }) {
                                Text("Lowest recorded: \(cheapest.merchant) · \(AppFormatters.currency(cheapest.price)) / \(history.unit)")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Text("\(history.purchases.count) purchases · \(history.unit)").font(.caption).foregroundStyle(.secondary)
                            if let last = history.purchases.last,
                               let previous = history.purchases.reversed().first(where: { $0.transactionID != last.transactionID }) {
                                let change = (last.price - previous.price) / previous.price * 100
                                Text("\(AppFormatters.currency(previous.price)) → \(AppFormatters.currency(last.price)) · \(AppFormatters.percent(change))")
                                    .font(.caption).foregroundStyle(change > 0 ? Color.red : change < 0 ? Color.green : Color.secondary)
                            }
                        }
                    }
                }
            }
        }
    }
}


private struct IndiaSubcategoryCard: View {
    var rows: [SubcategorySpend]
    @State private var search = ""
    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("Subcategory spending · this month").font(.headline)
                TextField("Search category or subcategory", text: $search).textFieldStyle(.roundedBorder)
                ForEach(rows.filter { search.isEmpty || ($0.category.title + " " + $0.subcategory).localizedCaseInsensitiveContains(search) }) { row in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(row.subcategory).font(.subheadline)
                            Text(row.category.title).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(AppFormatters.currency(row.amount))
                    }
                }
                if rows.isEmpty { Text("No spending recorded this month.").font(.caption).foregroundStyle(.secondary) }
            }
        }
    }
}
