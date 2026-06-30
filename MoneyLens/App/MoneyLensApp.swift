import SwiftUI
import UIKit

@main
struct MoneyLensApp: App {
    @StateObject private var store = SpendingStore()
    @StateObject private var appState = AppState()

    init() {
        UITabBar.appearance().isTranslucent = false
        UITabBar.appearance().barTintColor = UIColor(MoneyLensTheme.background)
        UITabBar.appearance().backgroundColor = UIColor(MoneyLensTheme.background)
        UINavigationBar.appearance().largeTitleTextAttributes = [.foregroundColor: UIColor(MoneyLensTheme.text)]
        UINavigationBar.appearance().titleTextAttributes = [.foregroundColor: UIColor(MoneyLensTheme.text)]
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(appState)
                .preferredColorScheme(.dark)
                .tint(MoneyLensTheme.teal)
                .onOpenURL { url in
                    handleIncomingURL(url)
                }
        }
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
