import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        TabView(selection: $appState.activeTab) {
            DashboardView()
                .tabItem {
                    Label("Dashboard", systemImage: "chart.pie.fill")
                }
                .tag(0)

            TransactionsView()
                .tabItem {
                    Label("Orders", systemImage: "list.bullet.rectangle.fill")
                }
                .tag(1)

            ImportView()
                .tabItem {
                    Label("Import", systemImage: "square.and.arrow.down.fill")
                }
                .tag(2)

            InsightsView()
                .tabItem {
                    Label("Insights", systemImage: "lightbulb.fill")
                }

                .tag(3)

            MarketPulseView()
                .tabItem {
                    Label("Markets", systemImage: "chart.line.uptrend.xyaxis")
                }
                .tag(4)
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(SpendingStore())
        .environmentObject(AppState())
}
