import SwiftUI

struct FamilyModeView: View {
    @State private var plan = HouseholdPlan()
    @State private var status = ""
    @State private var loadFailed = false
    @State private var loaded = false
    private var url: URL { URL.documentsDirectory.appending(path: "household-plan.enc") }

    var body: some View {
        Form {
            Section("Monthly take-home income") {
                personFields($plan.first, label: "Partner A")
                personFields($plan.second, label: "Partner B")
            }
            Section("Shared monthly budget") {
                ForEach($plan.costs) { $cost in
                    VStack(alignment: .leading) {
                        TextField("Expense or savings goal", text: $cost.name)
                        money("Monthly ₹", amount: $cost.amount)
                        if cost.amount > 0 {
                            Text("\(AppFormatters.currency(cost.amount * 12)) per year").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }.onDelete { plan.costs.remove(atOffsets: $0) }
                Button("Add expense or savings goal") { plan.costs.append(HouseholdCost(name: "")) }
                LabeledContent("Monthly total", value: AppFormatters.currency(plan.total))
            }
            Section("Contributions") {
                Toggle("Choose our own split", isOn: $plan.custom)
                if plan.custom {
                    Stepper("\(plan.first.name)’s share: \(plan.firstPercent)%", value: $plan.firstPercent, in: 0...100)
                } else {
                    Text("Split the shared budget in proportion to take-home income.").font(.footnote)
                }
                if plan.valid, let first = plan.firstShare {
                    contribution(plan.first, share: first)
                    contribution(plan.second, share: plan.total - first)
                    Text("If one person pays the whole budget up front, the other reimburses their own share.").font(.footnote)
                } else {
                    Text("Enter nonnegative amounts and an income, or agree on a custom split.")
                }
            }
            Section("Time in a typical week") {
                timeFields($plan.first)
                timeFields($plan.second)
            }
            Section("Household responsibilities") {
                ForEach($plan.duties) { $duty in
                    VStack(alignment: .leading) {
                        TextField("Responsibility", text: $duty.name)
                        Picker("Planning and follow-up", selection: $duty.owner) {
                            Text("Discuss together").tag(0)
                            Text(plan.first.name).tag(1)
                            Text(plan.second.name).tag(2)
                            Text("Shared").tag(3)
                        }
                    }
                }.onDelete { plan.duties.remove(atOffsets: $0) }
                Button("Add responsibility") { plan.duties.append(HouseholdDuty(name: "")) }
                TextField("Support, outsourcing or rotation", text: $plan.responsibilities, axis: .vertical)
            }
            Section("Next check-in") {
                TextField("Life stage or upcoming change", text: $plan.lifeStage)
                TextField("What would help each of us right now?", text: $plan.agreement, axis: .vertical)
                DatePicker("Revisit together", selection: $plan.review, displayedComponents: .date)
                Text("Consider care, rest, personal savings and career changes. Either person can ask to revisit the split.").font(.footnote)
            }
            Section {
                Button("Save household plan") { save() }.disabled(loadFailed || !plan.valid)
                if !status.isEmpty { Text(status).font(.footnote) }
            } footer: { Text("This plan is stored on this device. Saving it does not create transactions or transfer money.") }
        }
        .navigationTitle("Household plan")
        .onAppear {
            guard !loaded else { return }
            loaded = true
            guard FileManager.default.fileExists(atPath: url.path) else { return }
            do {
                plan = try JSONDecoder().decode(HouseholdPlan.self, from: SecureStorageService.decryptIfNeeded(Data(contentsOf: url)))
            } catch { loadFailed = true; status = "Could not open the saved household plan. Your file is preserved." }
        }
        .onChange(of: plan) { _, _ in if !loadFailed { status = "" } }
    }

    private func money(_ title: String, amount: Binding<Decimal>) -> some View {
        LabeledContent(title) {
            TextField(title, value: amount, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
        }
    }

    private func personFields(_ person: Binding<HouseholdPerson>, label: String) -> some View {
        VStack(alignment: .leading) {
            TextField(label, text: person.name)
            money("Take-home ₹", amount: person.income)
        }
    }

    private func contribution(_ person: HouseholdPerson, share: Decimal) -> some View {
        VStack(alignment: .leading) {
            LabeledContent(person.name, value: AppFormatters.currency(share))
            Text("After contribution: \(AppFormatters.currency(person.income - share))").font(.footnote)
            if share > person.income { Text("This share exceeds take-home income. Revisit the budget or split together.").font(.footnote) }
        }
    }

    private func timeFields(_ person: Binding<HouseholdPerson>) -> some View {
        let p = person.wrappedValue
        let free = 168 - p.sleep - p.work - p.care - p.study
        return DisclosureGroup(p.name) {
            Stepper("Sleep: \(p.sleep) h", value: person.sleep, in: 0...168)
            Stepper("Work and commute: \(p.work) h", value: person.work, in: 0...168)
            Stepper("Home and care: \(p.care) h", value: person.care, in: 0...168)
            Stepper("Protected learning: \(p.study) h", value: person.study, in: 0...168)
            Text(free >= 0 ? "Unallocated time: \(free) h/week" : "These estimates exceed a week by \(-free) hours.")
        }
    }

    private func save() {
        do {
            try SecureStorageService.encrypt(JSONEncoder().encode(plan)).write(to: url, options: .atomic)
            status = "Household plan saved."
        } catch { status = "Could not save. Your edits are still here." }
    }
}
