import SwiftUI

/// Family sharing is not configured in the default, locally signed application.
struct FamilyModeView: View {
    var body: some View {
        MoneyLensScreen {
            MoneyLensCard {
                VStack(alignment: .leading, spacing: 12) {
                    Label("Family sharing unavailable", systemImage: "person.3")
                        .font(.headline)
                    Text("This build does not enable CloudKit family sharing. No family summaries are uploaded.")
                        .font(.subheadline)
                        .foregroundStyle(MoneyLensTheme.mutedText)
                    Text("Your expenses, receipt imports and encrypted iPhone–Mac file sync work independently of this feature. Use Sources, sync & backups for file transfer.")
                        .font(.subheadline)
                        .foregroundStyle(MoneyLensTheme.mutedText)
                }
            }
        }
        .navigationTitle("Family Mode")
        .navigationBarTitleDisplayMode(.inline)
    }
}
