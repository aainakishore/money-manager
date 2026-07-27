import Combine
import Foundation

/// Lightweight app-wide state used for deep-link navigation and import handoff.
final class AppState: ObservableObject {
    @Published var pendingImportText: String?
    @Published var activeTab: Int = 0

    func triggerImport(text: String) {
        pendingImportText = text
        activeTab = 2
    }

    func clearPending() {
        pendingImportText = nil
    }
}

