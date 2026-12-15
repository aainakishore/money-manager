import SwiftUI
import UIKit

@main
struct MoneyLensApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = SpendingStore()
    @StateObject private var appState = AppState()
    @StateObject private var lockManager = AppLockManager()

    init() {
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
                #if DEBUG && targetEnvironment(simulator)
                if ProcessInfo.processInfo.arguments.contains("--moneylens-ci-storage-smoke") {
                    runStorageSmoke()
                }
                #endif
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
                Button("New transaction") { appState.requestImport(.manual) }
                    .keyboardShortcut("n", modifiers: .command)
                    .disabled(lockManager.isLocked)
                Button("Open receipt…") { appState.requestImport(.chooseFile) }
                    .keyboardShortcut("o", modifiers: .command)
                    .disabled(lockManager.isLocked)
            }
            CommandMenu("MoneyLens") {
                Button("Dashboard") { appState.activeTab = 0 }.keyboardShortcut("1", modifiers: .command).disabled(lockManager.isLocked)
                Button("History") { appState.activeTab = 1 }.keyboardShortcut("2", modifiers: .command).disabled(lockManager.isLocked)
                Button("Import") { appState.activeTab = 2 }.keyboardShortcut("3", modifiers: .command).disabled(lockManager.isLocked)
                Button("Insights") { appState.activeTab = 3 }.keyboardShortcut("4", modifiers: .command).disabled(lockManager.isLocked)
                Button("Sync & backups") { appState.activeTab = 7 }.keyboardShortcut("5", modifiers: .command).disabled(lockManager.isLocked)
                Divider()
                Button("Lock MoneyLens") { lockManager.lockNow() }.keyboardShortcut("l", modifiers: [.command, .shift]).disabled(lockManager.isLocked)
            }
        }
        #endif
    }

    #if DEBUG && targetEnvironment(simulator)
    /// Runs only in a debug simulator explicitly launched by CI. Never runs on physical devices.
    @MainActor
    private func runStorageSmoke() {
        let marker = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ci-storage-smoke.txt")
        guard !FileManager.default.fileExists(atPath: marker.path) else { return }
        func finish(_ result: String) { try? Data(result.utf8).write(to: marker, options: .atomic) }
        guard store.transactions.isEmpty else { finish("FAIL: expected fresh simulator store"); return }
        let tx = SpendTransaction(date: Date(), merchant: "CI test merchant", sourceApp: "Manual", amount: 500,
                                  category: .shopping, source: .manual, items: [], subcategory: "Gifts & novelty")
        guard store.saveReviewedExpense(tx) else { finish("FAIL save: " + (store.transactionWriteError ?? "unknown")); return }
        let credit = SpendTransaction(date: Date(), merchant: "CI test refund", sourceApp: "Manual", amount: 100,
                                      category: .other, source: .manual, items: [], creditKind: .refund)
        guard store.saveReviewedExpense(credit) else { finish("FAIL credit save"); return }
        let reloaded = SpendingStore()
        guard let saved = reloaded.transaction(for: tx.id), saved.amount == 500,
              saved.items.isEmpty, saved.subcategory == "Gifts & novelty" else { finish("FAIL reload"); return }
        guard reloaded.transaction(for: credit.id)?.creditKind == .refund,
              reloaded.expenseTransactions.map(\.id) == [tx.id] else { finish("FAIL credit reload or spending exclusion"); return }
        guard reloaded.deleteReviewedExpense(id: tx.id) else { finish("FAIL delete: " + (reloaded.transactionWriteError ?? "unknown")); return }
        guard reloaded.deleteReviewedExpense(id: credit.id) else { finish("FAIL credit delete"); return }
        guard SpendingStore().transactions.isEmpty else { finish("FAIL deletion reload"); return }
        finish("PASS")
    }
    #endif

    private func handleIncomingURL(_ url: URL) {
        guard url.scheme?.lowercased() == "moneylens" else { return }
        switch url.host?.lowercased() {
        case "new-transaction":
            appState.requestImport(.manual)
            return
        case "history":
            appState.activeTab = 1
            return
        case "import": break
        default: return
        }
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let queryItems = components.queryItems,
              let text = queryItems.first(where: { $0.name == "text" })?.value,
              !text.isEmpty else { return }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            appState.triggerImport(text: text)
        }
    }
}
