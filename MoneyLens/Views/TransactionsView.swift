import SwiftUI
import UIKit

struct TransactionsView: View {
    @EnvironmentObject private var store: SpendingStore
    @State private var search = ""
    @State private var category: SpendCategory?
    @State private var period = "All time"
    @State private var sort = "Newest"
    @State private var showFilters = false
    @EnvironmentObject private var appState: AppState
    #if targetEnvironment(macCatalyst)
    @State private var selectedExpense: SpendTransaction?
    @FocusState private var searchFocused: Bool
    #endif
    private func total(credit: Bool) -> Decimal {
        filtered.reduce(.zero) { total, transaction in
            if credit { return total + (transaction.isCredit ? transaction.amount : 0) }
            return total + (store.isAwaitingUPIConfirmation(transaction) ? 0 : transaction.bankDebit)
        }
    }

    private var filtered: [SpendTransaction] {
        let calendar = Calendar.current
        let now = Date()
        let start: Date? = period == "This month" ? calendar.dateInterval(of: .month, for: now)?.start : period == "Last 30 days" ? calendar.date(byAdding: .day, value: -29, to: calendar.startOfDay(for: now)) : nil
        let end: Date? = period == "All time" ? nil : calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
        let rows = store.transactions.filter { ExpenseQuery.matches($0, search: search, category: category, start: start, endExclusive: end) }
        return rows.sorted {
            switch sort {
            case "Oldest": return $0.date < $1.date
            case "Highest amount": return $0.amount > $1.amount
            case "Lowest amount": return $0.amount < $1.amount
            default: return $0.date > $1.date
            }
        }
    }
    var body: some View {
        NavigationStack {
            MoneyLensScreen {
                VStack(alignment: .leading, spacing: 10) {
                    MoneyLensCard {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 10) {
                                Image(systemName: "magnifyingglass").foregroundStyle(MoneyLensTheme.mutedText)
                                TextField("Search transactions", text: $search)
                                #if targetEnvironment(macCatalyst)
                                    .focused($searchFocused)
                                #endif
                                if !search.isEmpty {
                                    Button { search = "" } label: { Image(systemName: "xmark.circle.fill").frame(width: 44, height: 44) }
                                        .accessibilityLabel("Clear search")
                                }
                            }.padding(.horizontal, 12).frame(minHeight: 48)
                                .background(MoneyLensTheme.background, in: RoundedRectangle(cornerRadius: 10))
                            DisclosureGroup("Filters & sorting", isExpanded: $showFilters) {
                            VStack(alignment: .leading, spacing: 10) {
                            Picker("Category", selection: $category) {
                                Text("All categories").tag(nil as SpendCategory?)
                                ForEach(SpendCategory.allCases) { group in Text(group.title).tag(Optional(group)) }
                            }
                            Picker("Period", selection: $period) {
                                ForEach(["All time", "This month", "Last 30 days"], id: \.self) { Text($0).tag($0) }
                            }
                            Picker("Sort", selection: $sort) {
                                ForEach(["Newest", "Oldest", "Highest amount", "Lowest amount"], id: \.self) { Text($0).tag($0) }
                            }
                            Button("Clear filters") { search = ""; category = nil; period = "All time"; sort = "Newest" }
                            }.padding(.top, 8)
                            }
                            .font(.subheadline)
                            Divider()
                            HStack(spacing: 16) {
                                historyTotal("Debits", amount: total(credit: false))
                                historyTotal("Credits", amount: total(credit: true))
                            }
                        }
                    }
                    MoneyLensCard {
                        LazyVStack(spacing: 0) {
                            #if targetEnvironment(macCatalyst)
                            HStack(spacing: 12) {
                                Text("Merchant").frame(maxWidth: .infinity, alignment: .leading)
                                Text("Date").frame(width: 105, alignment: .leading)
                                Text("Category").frame(width: 160, alignment: .leading)
                                Text("Amount").frame(width: 100, alignment: .trailing)
                            }.font(.caption.weight(.semibold)).foregroundStyle(.secondary).padding(.vertical, 10)
                            Divider()
                            ForEach(filtered) { transaction in
                                Button { selectedExpense = transaction } label: {
                                    HStack(spacing: 12) {
                                        HStack(spacing: 8) {
                                            MerchantIconView(merchant: transaction.merchant, category: transaction.category)
                                            VStack(alignment: .leading) {
                                                Text(transaction.merchant).font(.subheadline.weight(.medium)).lineLimit(1)
                                                Text(transaction.isCredit ? "Credit" : transaction.isLiteTopUp ? "Lite top-up" : transaction.liteFundingID != nil ? "Paid from Lite" : "\(transaction.items.count) items").font(.caption).foregroundStyle(.secondary)
                                            }
                                        }.frame(maxWidth: .infinity, alignment: .leading)
                                        Text(AppFormatters.shortDate.string(from: transaction.date)).frame(width: 105, alignment: .leading)
                                        Text(transaction.creditKind?.rawValue ?? transaction.subcategory ?? transaction.category.title).lineLimit(2).frame(width: 160, alignment: .leading)
                                        Text(historyAmount(transaction)).monospacedDigit().frame(width: 100, alignment: .trailing)
                                    }.font(.subheadline).padding(.vertical, 8).contentShape(Rectangle())
                                }.buttonStyle(.plain)
                                Divider()
                            }
                            #else
                            ForEach(filtered) { transaction in
                                NavigationLink {
                                    TransactionDetailView(transaction: transaction)
                                } label: {
                                    TransactionRow(transaction: transaction, showsDivider: transaction.id != filtered.last?.id)
                                }.buttonStyle(.plain)
                            }
                            #endif
                            if filtered.isEmpty { Text("No matching transactions").foregroundStyle(.secondary) }
                        }
                    }
                }
            }
            .navigationTitle("History")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { appState.requestImport(.manual) } label: { Image(systemName: "plus") }
                        .accessibilityLabel("New transaction")
                }
            }
            #if targetEnvironment(macCatalyst)
            .toolbar {
                Button { searchFocused = true } label: { Label("Find transactions", systemImage: "magnifyingglass") }
                    .keyboardShortcut("f", modifiers: .command)
            }
            .sheet(item: $selectedExpense) { transaction in
                NavigationStack {
                    TransactionDetailView(transaction: transaction)
                        .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { selectedExpense = nil } } }
                }.frame(minWidth: 620, minHeight: 520)
            }
            #endif
        }
    }

    private func historyTotal(_ title: String, amount: Decimal) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(MoneyLensTheme.mutedText)
            Text(AppFormatters.currency(amount)).font(.headline).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private func historyAmount(_ transaction: SpendTransaction) -> String {
    let prefix = transaction.isCredit ? "+" : transaction.bankDebit > 0 ? "−" : ""
    return prefix + AppFormatters.currency(transaction.amount)
}

struct TransactionRow: View {
    var transaction: SpendTransaction
    var showsDivider = true
    @EnvironmentObject private var store: SpendingStore

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            MerchantIconView(merchant: transaction.merchant, category: transaction.category, size: 42)
            VStack(alignment: .leading, spacing: 5) {
                Text(transaction.merchant)
                    .font(.body.weight(.medium))
                    .foregroundStyle(MoneyLensTheme.text)
                    .lineLimit(2)
                Text(store.isAwaitingUPIConfirmation(transaction) ? "UPI · Awaiting confirmation" :
                    transaction.creditKind?.rawValue ?? transaction.subcategory ?? transaction.category.title)
                    .font(.caption).foregroundStyle(MoneyLensTheme.mutedText)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(AppFormatters.shortDate.string(from: transaction.date)) · \(transaction.isCredit ? "Credit" : transaction.isLiteTopUp ? "Lite top-up" : transaction.liteFundingID != nil ? "Paid from Lite" : "\(transaction.items.count) items")")
                    .font(.caption2).foregroundStyle(MoneyLensTheme.mutedText)
            }.frame(maxWidth: .infinity, alignment: .leading)
            Text(historyAmount(transaction))
                .font(.subheadline.weight(.semibold)).monospacedDigit()
                .foregroundStyle(transaction.isCredit ? MoneyLensTheme.teal : MoneyLensTheme.text)
                .lineLimit(1).minimumScaleFactor(0.75)
                .layoutPriority(1)
        }
        .padding(.vertical, 12)
        .frame(minHeight: 64)
        .contentShape(Rectangle())
        .overlay(alignment: .bottom) {
            if showsDivider {
                Rectangle().fill(MoneyLensTheme.border).frame(height: 0.5).padding(.leading, 54)
            }
        }
    }

    private var rowSubtitle: String {
        "\(transaction.items.count) items · \(transaction.subcategory ?? transaction.category.title) · \(AppFormatters.shortDate.string(from: transaction.date))"
    }
}


struct MerchantIconView: View {
    var merchant: String
    var category: SpendCategory
    var size: CGFloat = 36
    @EnvironmentObject private var store: SpendingStore
    var body: some View {
        Group {
            if let data = store.merchantIcon(for: merchant), let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Image(systemName: category.symbolName)
                    .font(.system(size: size * 0.42, weight: .semibold))
                    .foregroundStyle(category.tint)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(category.tint.opacity(0.14))
            }
        }.frame(width: size, height: size).clipShape(RoundedRectangle(cornerRadius: size * 0.24))
            .accessibilityHidden(true)
    }
}
