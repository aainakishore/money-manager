import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        #if targetEnvironment(macCatalyst)
        desktop
        #else
        mobileTabs
        #endif
    }

    @ViewBuilder private var mobileTabs: some View {
        if #available(iOS 26, *) {
            // The floating tab bar draws over the scroll view and manages its own insets.
            tabContent
                .background(MoneyLensTheme.background.ignoresSafeArea())
        } else {
            tabContent
                .toolbarBackground(MoneyLensTheme.background, for: .tabBar)
                .toolbarBackground(.visible, for: .tabBar)
        }
    }

    private var tabContent: some View {
        TabView(selection: $appState.activeTab) {
            DashboardView()
                .tabItem {
                    Label("Home", systemImage: "chart.pie")
                }
                .tag(0)

            TransactionsView()
                .tabItem {
                    Label("History", systemImage: "list.bullet.rectangle")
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

            mobileMore
                .tabItem { Label("More", systemImage: "ellipsis.circle") }
                .tag(4)
        }
    }

    private var mobileMore: some View {
        NavigationStack {
            MoneyLensScreen {
                VStack(alignment: .leading, spacing: 16) {
                    MoneyLensCard {
                        VStack(alignment: .leading, spacing: 0) {
                            MoneyLensSectionLabel(title: "Money tools").padding(.bottom, 8)
                            moreLink("Market Pulse", "chart.line.uptrend.xyaxis") { MarketPulseView() }
                            Divider()
                            moreLink("Spending coach", "message") { CoachView() }
                            Divider()
                            moreLink("Pay someone by UPI", "qrcode") { PayView() }
                            Divider()
                            moreLink("Portfolio", "briefcase") { PortfolioView() }
                            Divider()
                            moreLink("Bills", "calendar") { BillsCockpitView() }
                        }
                    }
                    MoneyLensCard {
                        VStack(alignment: .leading, spacing: 0) {
                            MoneyLensSectionLabel(title: "Device & data").padding(.bottom, 8)
                            moreLink("Sources, sync & backups", "arrow.triangle.2.circlepath") { SourcesView() }
                            Divider()
                            moreLink("Security", "shield") { SecurityCenterView() }
                        }
                    }
                }
            }.navigationTitle("More")
        }
    }

    private func moreLink<Destination: View>(_ title: String, _ symbol: String, @ViewBuilder destination: () -> Destination) -> some View {
        NavigationLink {
            destination()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: symbol).frame(width: 26).foregroundStyle(MoneyLensTheme.teal)
                Text(title).font(.body).foregroundStyle(MoneyLensTheme.text)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(MoneyLensTheme.mutedText)
            }.frame(minHeight: 50).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }

    #if targetEnvironment(macCatalyst)
    private struct Destination: Identifiable {
        var id: Int
        var title: String
        var icon: String
    }

    private let primaryDestinations = [
        Destination(id: 0, title: "Dashboard", icon: "chart.pie"),
        Destination(id: 1, title: "History", icon: "list.bullet.rectangle"),
        Destination(id: 2, title: "Import receipts", icon: "square.and.arrow.down"),
        Destination(id: 3, title: "Insights", icon: "chart.bar.xaxis")
    ]
    private let financeDestinations = [
        Destination(id: 4, title: "Markets", icon: "chart.line.uptrend.xyaxis"),
        Destination(id: 5, title: "Coach", icon: "message"),
        Destination(id: 6, title: "Payment review", icon: "qrcode"),
        Destination(id: 8, title: "Portfolio", icon: "briefcase"),
        Destination(id: 9, title: "Bills", icon: "calendar")
    ]
    private let deviceDestinations = [
        Destination(id: 7, title: "Sync & backups", icon: "arrow.triangle.2.circlepath"),
        Destination(id: 10, title: "Security", icon: "shield")
    ]

    private var desktop: some View {
        HStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("MoneyLens").font(.title2.weight(.semibold))
                    Button {
                        appState.requestImport(.manual)
                    } label: {
                        Label("New transaction", systemImage: "plus").frame(maxWidth: .infinity, alignment: .leading)
                    }.buttonStyle(.borderedProminent)
                    sidebarSection("EXPENSES", primaryDestinations)
                    sidebarSection("FINANCE", financeDestinations)
                    sidebarSection("DEVICE", deviceDestinations)
                    Text("Local workspace").font(.caption).foregroundStyle(.secondary)
                }.padding(16)
            }
            .frame(width: 218)
            .background(MoneyLensTheme.elevated)
            Divider()
            ZStack {
                if appState.activeTab != 2 {
                    desktopDestination
                }
                // Retain a receipt draft while the user checks another desktop screen.
                ImportView()
                    .opacity(appState.activeTab == 2 ? 1 : 0)
                    .allowsHitTesting(appState.activeTab == 2)
                    .accessibilityHidden(appState.activeTab != 2)
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 920, minHeight: 620)
        .background(MoneyLensTheme.background)
    }

    private func sidebarSection(_ title: String, _ destinations: [Destination]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption2.weight(.semibold)).foregroundStyle(.secondary).padding(.bottom, 4)
            ForEach(destinations) { destination in
                Button {
                    appState.activeTab = destination.id
                } label: {
                    Label(destination.title, systemImage: destination.icon)
                        .font(.system(size: 13, weight: appState.activeTab == destination.id ? .semibold : .regular))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                        .background(appState.activeTab == destination.id ? MoneyLensTheme.teal.opacity(0.16) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(appState.activeTab == destination.id ? .isSelected : [])
            }
        }
    }

    @ViewBuilder private var desktopDestination: some View {
        switch appState.activeTab {
        case 1: TransactionsView()
         case 3: InsightsView()
        case 4: MarketPulseView()
        case 5: CoachView()
        case 6: PayView()
        case 7: SourcesView()
        case 8: PortfolioView()
        case 9: NavigationStack { BillsCockpitView() }
        case 10: NavigationStack { SecurityCenterView() }
        default: DashboardView()
        }
    }
    #endif
}

#Preview {
    ContentView()
        .environmentObject(SpendingStore())
        .environmentObject(AppState())
}
