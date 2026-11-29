import SwiftUI
import UIKit

@main
struct MoneyLensApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = SpendingStore()
    @StateObject private var appState = AppState()
    @StateObject private var lockManager = AppLockManager()

    init() {
        UITabBar.appearance().isTranslucent = false
        UITabBar.appearance().barTintColor = UIColor(MoneyLensTheme.background)
        UITabBar.appearance().backgroundColor = UIColor(MoneyLensTheme.background)
        UINavigationBar.appearance().largeTitleTextAttributes = [.foregroundColor: UIColor(MoneyLensTheme.text)]
        UINavigationBar.appearance().titleTextAttributes = [.foregroundColor: UIColor(MoneyLensTheme.text)]
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                if lockManager.isLocked {
                    AppLockOverlay()
                        .environmentObject(lockManager)
                } else {
                    ContentView()
                        .environmentObject(store)
                        .environmentObject(appState)
                        .environmentObject(lockManager)
                }
            }
            .preferredColorScheme(.dark)
            .tint(MoneyLensTheme.teal)
            .onOpenURL { url in handleIncomingURL(url) }
            .task {
                await lockManager.unlock()
            }
            .onChange(of: scenePhase) { _, phase in
                switch phase {
                case .active:
                    if lockManager.isLocked {
                        Task { await lockManager.unlock() }
                    }
                case .background:
                    lockManager.lockIfNeeded()
                case .inactive:
                    #if !targetEnvironment(macCatalyst)
                    lockManager.lockIfNeeded()
                    #endif
                @unknown default:
                    break
                }
            }
        }
        #if targetEnvironment(macCatalyst)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New expense") { appState.requestImport(.manual) }
                    .keyboardShortcut("n", modifiers: .command)
                    .disabled(lockManager.isLocked)
                Button("Open receipt…") { appState.requestImport(.chooseFile) }
                    .keyboardShortcut("o", modifiers: .command)
                    .disabled(lockManager.isLocked)
            }
            CommandMenu("MoneyLens") {
                Button("Dashboard") { appState.activeTab = 0 }.keyboardShortcut("1", modifiers: .command).disabled(lockManager.isLocked)
                Button("Expenses") { appState.activeTab = 1 }.keyboardShortcut("2", modifiers: .command).disabled(lockManager.isLocked)
                Button("Import") { appState.activeTab = 2 }.keyboardShortcut("3", modifiers: .command).disabled(lockManager.isLocked)
                Button("Insights") { appState.activeTab = 3 }.keyboardShortcut("4", modifiers: .command).disabled(lockManager.isLocked)
                Button("Sync & backups") { appState.activeTab = 7 }.keyboardShortcut("5", modifiers: .command).disabled(lockManager.isLocked)
                Divider()
                Button("Lock MoneyLens") { lockManager.lockNow() }.keyboardShortcut("l", modifiers: [.command, .shift]).disabled(lockManager.isLocked)
            }
        }
        #endif
    }

    private func handleIncomingURL(_ url: URL) {
        guard url.scheme?.lowercased() == "moneylens",
              url.host?.lowercased() == "import",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let queryItems = components.queryItems,
              let text = queryItems.first(where: { $0.name == "text" })?.value,
              !text.isEmpty else { return }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            appState.triggerImport(text: text)
        }
    }
}
