import Combine
import Foundation

/// Lightweight app-wide state used for deep-link navigation and import handoff.
final class AppState: ObservableObject {
    @Published var pendingImportText: String?
    @Published var activeTab: Int = 0
    enum ImportAction: Equatable { case manual, chooseFile }
    @Published var pendingImportAction: ImportAction?

    func requestImport(_ action: ImportAction) {
        pendingImportAction = action
        activeTab = 2
    }

    func triggerImport(text: String) {
        pendingImportText = text
        activeTab = 2
    }

    func clearPending() {
        pendingImportText = nil
    }
}

