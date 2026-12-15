import Combine
import Foundation

/// Lightweight app-wide state used for deep-link navigation and import handoff.
final class AppState: ObservableObject {
    @Published var pendingImportText: String?
    @Published var activeTab: Int = 0
    enum ImportAction: Equatable { case manual, chooseFile }
    @Published var pendingImportAction: ImportAction?

    // The Face ID gate rebuilds the screen. Keep the active draft in memory only.
    @Published var importDraft: SpendTransaction? {
        didSet {
            if importDraft?.id != oldValue?.id {
                importDateConfirmed = false
                if var amount = importDraft?.amount, amount != 0 {
                    importAmountText = NSDecimalString(&amount, Locale.current)
                } else {
                    importAmountText = ""
                }
            }
        }
    }
    @Published var importDateConfirmed = false
    @Published var importAmountText = ""
    @Published var importReceiptText = ""
    @Published var importFromURL = false
    @Published var isReadingImport = false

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

