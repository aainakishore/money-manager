import SwiftUI

struct DedupeReviewView: View {
    @EnvironmentObject private var store: SpendingStore

    var body: some View {
        MoneyLensScreen {
            VStack(alignment: .leading, spacing: 10) {
                Text("Review potential duplicate transactions and decide whether to keep both or merge.")
                    .font(.system(size: 11))
                    .foregroundStyle(MoneyLensTheme.mutedText)

                let matches = store.dedupeQueue()
                if matches.isEmpty {
                    MoneyLensCard {
                        Text("No dedupe candidates pending.")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(MoneyLensTheme.text)
                    }
                } else {
                    ForEach(matches) { match in
                        DedupeMatchCard(match: match)
                    }
                }
            }
        }
        .navigationTitle("Dedupe Queue")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct DedupeMatchCard: View {
    @EnvironmentObject private var store: SpendingStore
    var match: DedupeMatch

    private var candidate: SpendTransaction? { store.transaction(for: match.candidateID) }
    private var existing: SpendTransaction? { store.transaction(for: match.existingID) }

    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text("Confidence \(Int(match.score * 100))%")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(match.score >= 0.8 ? MoneyLensTheme.red : MoneyLensTheme.orange)
                    Spacer()
                    Text(match.reasons.joined(separator: ", "))
                        .font(.system(size: 9))
                        .foregroundStyle(MoneyLensTheme.mutedText)
                        .lineLimit(2)
                }

                if let existing {
                    DedupeTransactionLine(label: "Existing", tx: existing)
                }
                if let candidate {
                    DedupeTransactionLine(label: "Candidate", tx: candidate)
                }

                HStack(spacing: 8) {
                    Button("Keep both") {
                        store.keepBoth(for: match)
                    }
                    .buttonStyle(SecondaryMoneyLensButtonStyle())

                    Button("Merge") {
                        store.mergeDedupe(match)
                    }
                    .buttonStyle(PrimaryMoneyLensButtonStyle())
                }
            }
        }
    }
}

private struct DedupeTransactionLine: View {
    var label: String
    var tx: SpendTransaction

    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(MoneyLensTheme.mutedText)
                .frame(width: 66, alignment: .leading)
            Text("\(tx.merchant) · \(AppFormatters.currency(tx.amount)) · \(AppFormatters.shortDate.string(from: tx.date))")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(MoneyLensTheme.text)
                .lineLimit(1)
            Spacer()
        }
    }
}

