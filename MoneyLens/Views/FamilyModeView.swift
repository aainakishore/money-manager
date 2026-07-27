import SwiftUI

struct FamilyModeView: View {
    @EnvironmentObject private var store: SpendingStore

    @AppStorage("family_household_id") private var householdID = ""
    @AppStorage("family_member_alias") private var memberAlias = ""

    @State private var summaries: [FamilyShareService.HouseholdSummary] = []
    @State private var status = ""

    var body: some View {
        MoneyLensScreen {
            VStack(alignment: .leading, spacing: 10) {
                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 6) {
                        MoneyLensSectionLabel(title: "Family setup")
                        TextField("Household ID", text: $householdID)
                            .font(.system(size: 12))
                            .textInputAutocapitalization(.never)
                        TextField("Your alias", text: $memberAlias)
                            .font(.system(size: 12))

                        HStack {
                            Button("Share my summary") {
                                Task { await share() }
                            }
                            .buttonStyle(PrimaryMoneyLensButtonStyle())

                            Button("Refresh") {
                                Task { await refresh() }
                            }
                            .buttonStyle(SecondaryMoneyLensButtonStyle())
                        }

                        if !status.isEmpty {
                            Text(status)
                                .font(.system(size: 10))
                                .foregroundStyle(MoneyLensTheme.mutedText)
                        }

                        Text("Only aggregates are shared (monthly total + top category). Item-level data never leaves device.")
                            .font(.system(size: 10))
                            .foregroundStyle(MoneyLensTheme.mutedText)
                    }
                }

                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 6) {
                        MoneyLensSectionLabel(title: "Household members")
                        if summaries.isEmpty {
                            Text("No summaries shared yet.")
                                .font(.system(size: 11))
                                .foregroundStyle(MoneyLensTheme.mutedText)
                        } else {
                            ForEach(summaries, id: \.memberAlias) { summary in
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(summary.memberAlias)
                                            .font(.system(size: 12, weight: .semibold))
                                        Spacer()
                                        Text(AppFormatters.currency(summary.monthlyTotal))
                                            .font(.system(size: 12, weight: .semibold))
                                    }
                                    Text("Top: \(summary.topCategory) · updated \(AppFormatters.shortDate.string(from: summary.updatedAt))")
                                        .font(.system(size: 10))
                                        .foregroundStyle(MoneyLensTheme.mutedText)
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Family Mode")
        .navigationBarTitleDisplayMode(.inline)
    }

    @MainActor
    private func share() async {
        guard !householdID.isEmpty, !memberAlias.isEmpty else {
            status = "Set household ID and alias first."
            return
        }
        let topCategory = store.categoryBreakdown.first?.category.title ?? "Other"
        let summary = FamilyShareService.HouseholdSummary(
            householdID: householdID,
            memberAlias: memberAlias,
            monthlyTotal: store.monthlyTotal,
            topCategory: topCategory
        )
        do {
            try await store.familyShareService.upload(summary: summary)
            status = "Shared latest summary."
            store.recordAudit(action: "Family share", details: "Uploaded aggregate to household \(householdID)")
        } catch {
            status = "Failed to share: \(error.localizedDescription)"
        }
    }

    @MainActor
    private func refresh() async {
        guard !householdID.isEmpty else {
            status = "Set household ID first."
            return
        }
        do {
            summaries = try await store.familyShareService.fetchSummaries(householdID: householdID)
            status = "Loaded \(summaries.count) member summaries."
        } catch {
            status = "Refresh failed: \(error.localizedDescription)"
        }
    }
}

