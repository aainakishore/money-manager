import SwiftUI

struct BillsCockpitView: View {
    @EnvironmentObject private var store: SpendingStore
    @State private var showAdd = false

    var body: some View {
        MoneyLensScreen {
            VStack(alignment: .leading, spacing: 10) {
                MoneyLensCard {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Bills cockpit")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(MoneyLensTheme.text)
                            Text("Track upcoming and overdue bills.")
                                .font(.system(size: 10))
                                .foregroundStyle(MoneyLensTheme.mutedText)
                        }
                        Spacer()
                        Button {
                            showAdd = true
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(MoneyLensTheme.teal)
                        }
                    }
                }

                let bills = store.upcomingBills
                if bills.isEmpty {
                    MoneyLensCard {
                        Text("No bills tracked yet.")
                            .font(.system(size: 11))
                            .foregroundStyle(MoneyLensTheme.mutedText)
                    }
                } else {
                    ForEach(bills) { bill in
                        MoneyLensCard {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(bill.name)
                                        .font(.system(size: 12, weight: .semibold))
                                    Spacer()
                                    Text(AppFormatters.currency(bill.amount))
                                        .font(.system(size: 12, weight: .semibold))
                                }
                                Text(billStatusText(bill))
                                    .font(.system(size: 10))
                                    .foregroundStyle(bill.isOverdue ? MoneyLensTheme.red : MoneyLensTheme.mutedText)

                                HStack(spacing: 8) {
                                    Button("Mark paid") { store.markBillPaid(id: bill.id) }
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(MoneyLensTheme.teal)
                                    Spacer()
                                    Button(role: .destructive) {
                                        store.removeBill(id: bill.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .foregroundStyle(MoneyLensTheme.red)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Bills")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAdd) {
            BillEditorSheet()
        }
    }

    private func billStatusText(_ bill: BillReminder) -> String {
        if bill.isOverdue {
            return "Overdue · was due \(AppFormatters.shortDate.string(from: bill.dueDate))"
        }
        return "Due in \(bill.daysUntilDue) days (\(AppFormatters.shortDate.string(from: bill.dueDate)))"
    }
}

private struct BillEditorSheet: View {
    @EnvironmentObject private var store: SpendingStore
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var amount: Double = 1000
    @State private var dueDate: Date = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
    @State private var recurringDays: Double = 30

    var body: some View {
        NavigationStack {
            Form {
                Section("Bill details") {
                    TextField("Name", text: $name)
                    DatePicker("Due date", selection: $dueDate, displayedComponents: .date)
                    HStack {
                        Text("Amount")
                        Spacer()
                        Text(AppFormatters.currency(Decimal(amount)))
                    }
                    Slider(value: $amount, in: 100 ... 100_000, step: 50)

                    HStack {
                        Text("Repeats every (days)")
                        Spacer()
                        Text("\(Int(recurringDays))")
                    }
                    Slider(value: $recurringDays, in: 7 ... 365, step: 1)
                }
            }
            .navigationTitle("Add Bill")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.addOrUpdate(bill: BillReminder(
                            name: name.isEmpty ? "Bill" : name,
                            amount: Decimal(amount),
                            dueDate: dueDate,
                            recurringDays: Int(recurringDays)
                        ))
                        dismiss()
                    }
                }
            }
        }
    }
}

