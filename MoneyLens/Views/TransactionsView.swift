import SwiftUI
import UIKit

struct TransactionsView: View {
    @EnvironmentObject private var store: SpendingStore
    @State private var search = ""
    @State private var category: SpendCategory?
    @State private var period = "All time"
    @State private var sort = "Newest"
    #if targetEnvironment(macCatalyst)
    @State private var selectedExpense: SpendTransaction?
    @FocusState private var searchFocused: Bool
    #endif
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
                            TextField("Merchant, item, category, invoice...", text: $search).textFieldStyle(.roundedBorder)
                            #if targetEnvironment(macCatalyst)
                                .focused($searchFocused)
                            #endif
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
                            Text("\(filtered.count) expenses · \(AppFormatters.currency(filtered.reduce(Decimal.zero) { $0 + $1.amount }))").font(.caption)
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
                                                Text("\(transaction.items.count) items").font(.caption).foregroundStyle(.secondary)
                                            }
                                        }.frame(maxWidth: .infinity, alignment: .leading)
                                        Text(AppFormatters.shortDate.string(from: transaction.date)).frame(width: 105, alignment: .leading)
                                        Text(transaction.subcategory ?? transaction.category.title).lineLimit(2).frame(width: 160, alignment: .leading)
                                        Text(AppFormatters.currency(transaction.amount)).monospacedDigit().frame(width: 100, alignment: .trailing)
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
                            if filtered.isEmpty { Text("No matching expenses").foregroundStyle(.secondary) }
                        }
                    }
                }
            }
            .navigationTitle("Expenses")
            #if targetEnvironment(macCatalyst)
            .toolbar {
                Button { searchFocused = true } label: { Label("Find expenses", systemImage: "magnifyingglass") }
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
}

struct TransactionRow: View {
    var transaction: SpendTransaction
    var showsDivider = true
    @EnvironmentObject private var store: SpendingStore

    var body: some View {
        HStack(spacing: 9) {
            MerchantIconView(merchant: transaction.merchant, category: transaction.category, size: 36)

            VStack(alignment: .leading, spacing: 3) {
                Text(transaction.merchant)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(MoneyLensTheme.text)
                    .lineLimit(1)

                Text(rowSubtitle)
                    .font(.system(size: 10))
                    .foregroundStyle(MoneyLensTheme.mutedText)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Text(AppFormatters.currency(transaction.amount))
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(MoneyLensTheme.text)
                .lineLimit(1)
        }
        .padding(.vertical, 7)
        .overlay(alignment: .bottom) {
            if showsDivider {
                Rectangle()
                    .fill(Color.white.opacity(0.06))
                    .frame(height: 0.5)
                    .padding(.leading, 42)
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
