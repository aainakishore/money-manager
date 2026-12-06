import SwiftUI
import UniformTypeIdentifiers

struct SourcesView: View {
    @EnvironmentObject private var store: SpendingStore

    @State private var casText = ""
    @State private var casHoldings: [CASHolding] = []
    @State private var casStatus = "Paste CAS text, then tap Parse CAS."
    @State private var exportJSONURL: URL?
    @State private var exportCSVURL: URL?
    @State private var backupURL: URL?
    @State private var backupPassphrase = ""
    @State private var backupStatus = ""
    @State private var showRestorePicker = false
    @State private var pendingRestoreData: Data?
    @State private var pendingRestorePreview: BackupPreview?
    @State private var showRestorePreview = false
    @State private var allowLegacyBackup = false
    @State private var confirmReplace = false
    @State private var pendingRestorePassphrase = ""
    @State private var pendingLegacyAllowed = false
    @State private var showSyncPicker = false
    @State private var showSyncPreview = false
    @State private var syncURL: URL?
    @State private var pendingSync: SyncLedger?
    @State private var conflictDescriptions: [String] = []
    @State private var syncPassword = ""
    @State private var syncStatus = ""

    private let casParser = CASPortfolioParser()

    private let sources: [SourcePermission] = [
        SourcePermission(name: "Receipt email", symbol: "envelope.fill", status: "Ready for Gmail/IMAP connector", enabled: true),
        SourcePermission(name: "Share sheet imports", symbol: "square.and.arrow.down.fill", status: "Best path for Amazon, Swiggy, Blinkit", enabled: true),
        SourcePermission(name: "Screenshot OCR", symbol: "text.viewfinder", status: "Use Vision to parse order screenshots", enabled: true),
        SourcePermission(name: "Bank/payment feeds", symbol: "building.columns.fill", status: "Needs provider API or aggregator", enabled: false),
        SourcePermission(name: "Live app access", symbol: "lock.shield.fill", status: "Not allowed by iOS sandbox", enabled: false)
    ]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(sources) { source in
                        HStack(spacing: 12) {
                            Image(systemName: source.symbol)
                                .frame(width: 36, height: 36)
                                .background(source.enabled ? Color.teal.opacity(0.16) : Color.gray.opacity(0.14))
                                .foregroundStyle(source.enabled ? .teal : .secondary)
                                .clipShape(RoundedRectangle(cornerRadius: 8))

                            VStack(alignment: .leading, spacing: 4) {
                                Text(source.name)
                                    .font(.headline)
                                Text(source.status)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Image(systemName: source.enabled ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .foregroundStyle(source.enabled ? .green : .orange)
                        }
                        .padding(.vertical, 6)
                    }
                } header: {
                    Text("Data sources")
                } footer: {
                    Text("MoneyLens should ask for narrow permissions and explain exactly what each source contributes. Direct access to private data inside another installed app is not available on iOS.")
                }

                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Account Aggregator (AA)", systemImage: "building.columns.fill")
                            .font(.headline)
                        Text("RBI-approved open banking path for HDFC, SBI, ICICI, Axis and other FIPs.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("Status: Pre-integration. FIU onboarding with Sahamati and partner setup required before live consent-based pull.")
                            .font(.caption)
                            .foregroundStyle(.orange)
                        Link("Sahamati onboarding reference", destination: URL(string: "https://sahamati.org.in")!)
                            .font(.caption)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Bank integrations")
                }

                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Siri Shortcut", systemImage: "waveform.and.mic")
                            .font(.headline)
                        Text("Example: \"Hey Siri, log 200 at Zepto\" using App Intents.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)

                    VStack(alignment: .leading, spacing: 6) {
                        Label("Home screen widget", systemImage: "square.grid.2x2.fill")
                            .font(.headline)
                        Text("WidgetKit implementation requires adding a Widget Extension target in Xcode. Data model support is ready in app.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Automation")
                }

                Section {
                    TextEditor(text: $casText)
                        .font(.system(size: 12, design: .monospaced))
                        .frame(minHeight: 110)

                    Button("Parse CAS") {
                        casHoldings = casParser.parse(casText)
                        casStatus = casHoldings.isEmpty
                            ? "No holdings recognised. Try copying a detailed CAS table row format."
                            : "Parsed \(casHoldings.count) holdings."
                    }

                    Text(casStatus)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    ForEach(casHoldings.prefix(8)) { holding in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(holding.schemeName)
                                .font(.subheadline.weight(.semibold))
                            Text("Folio: \(holding.folio)  Units: \(holding.units)  Value: \(AppFormatters.currency(holding.value))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 3)
                    }
                } header: {
                    Text("CAS portfolio import")
                } footer: {
                    Text("Parser currently supports pasted text rows from CAMS/KFintech CAS statements. PDF direct parsing can be added next.")
                }

                Section {
                    Button("Generate JSON export") {
                        do {
                            let data = try store.exportJSONData()
                            exportJSONURL = try writeTempFile(name: "moneylens_export.json", data: data)
                        } catch {
                            backupStatus = "JSON export failed: \(error.localizedDescription)"
                        }
                    }

                    if let exportJSONURL {
                        ShareLink(item: exportJSONURL) {
                            Label("Share JSON", systemImage: "square.and.arrow.up")
                        }
                    }

                    Button("Generate CSV export") {
                        let data = store.exportCSVData()
                        do {
                            exportCSVURL = try writeTempFile(name: "moneylens_export.csv", data: data)
                        } catch {
                            backupStatus = "CSV export failed: \(error.localizedDescription)"
                        }
                    }

                    if let exportCSVURL {
                        ShareLink(item: exportCSVURL) {
                            Label("Share CSV", systemImage: "square.and.arrow.up")
                        }
                    }
                } header: {
                    Text("Export pack")
                }

                Section {
                    SecureField("Passphrase", text: $backupPassphrase)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    Button("Create encrypted backup") {
                        backupURL = nil
                        do {
                            let data = try store.encryptedBackupData(passphrase: backupPassphrase)
                            if let iCloudURL = try writeICloudBackupIfAvailable(data: data) {
                                backupURL = iCloudURL
                                backupStatus = "Encrypted backup saved to iCloud container."
                            } else {
                                backupURL = try writeTempFile(name: "moneylens_backup_\(UUID().uuidString).enc", data: data)
                                backupStatus = "iCloud unavailable. Backup generated locally for sharing."
                            }
                        } catch {
                            backupStatus = "Backup failed: \(error.localizedDescription)"
                        }
                    }

                    if let backupURL {
                        ShareLink(item: backupURL) {
                            Label("Share encrypted backup", systemImage: "lock.doc")
                        }
                    }

                    Toggle("Allow legacy backup import (insecure)", isOn: $allowLegacyBackup)
                    Button("Restore encrypted backup") {
                        showRestorePicker = true
                    }

                    if !backupStatus.isEmpty {
                        Text(backupStatus)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Transaction backup")
                } footer: {
                    Text("AES-256-GCM encrypted transaction backups. Use at least 12 characters and store your passphrase safely. Budgets, portfolio and settings are not included. Legacy backups are unauthenticated: import only trusted files, then create a new backup.")
                }
                Section("iPhone ↔ Mac file sync") {
                    SecureField("Shared sync passphrase", text: $syncPassword).textInputAutocapitalization(.never).autocorrectionDisabled()
                    Button("Create encrypted sync file") {
                        syncURL = nil
                        do {
                            let data = try store.exportSyncData(passphrase: syncPassword)
                            syncURL = try writeTempFile(name: "moneylens_sync_\(UUID().uuidString).enc", data: data)
                            syncStatus = "File ready. Share to Files or AirDrop to your Mac."
                        } catch { syncStatus = error.localizedDescription }
                    }
                    if let syncURL { ShareLink(item: syncURL) { Label("Share sync file", systemImage: "arrow.up.doc") } }
                    Button("Import sync file") { showSyncPicker = true }
                    Text("Manual two-way file exchange. Deletions travel with records. Concurrent edits require your decision. This does not sync budgets, portfolios or icons.").font(.caption)
                    if !syncStatus.isEmpty { Text(syncStatus).font(.caption) }
                    if let error = store.transactionWriteError { Text(error).foregroundStyle(.orange).font(.caption) }
                }
            }
            .navigationTitle("Sources")
            .sheet(isPresented: $showSyncPreview) {
                NavigationStack {
                    List {
                        if let incoming = pendingSync {
                            Section("Incoming file") {
                                Text("\(incoming.transactions.count) active transactions")
                                Text("\(incoming.records.filter { $0.transaction == nil }.count) deletion markers")
                                Text("\(conflictDescriptions.count) conflicts")
                            }
                            if !conflictDescriptions.isEmpty {
                                Section("Concurrent changes") {
                                    ForEach(conflictDescriptions, id: \.self) { Text($0).font(.caption) }
                                    Text("Choose one side for all conflicts. Nonconflicting updates are always merged.").font(.caption)
                                    Button("Keep this device for conflicts") { applySyncFile(.keepLocal) }
                                    Button("Use file for conflicts", role: .destructive) { applySyncFile(.keepIncoming) }
                                }
                            } else {
                                Button("Merge sync file") { applySyncFile(.reject) }
                            }
                        }
                    }.navigationTitle("Review synchronization")
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { pendingSync = nil; showSyncPreview = false } } }
                }
            }
            .fileImporter(isPresented: $showSyncPicker, allowedContentTypes: [.data, UTType(filenameExtension: "enc") ?? .data]) { result in
                do {
                    let url = try result.get()
                    let accessing = url.startAccessingSecurityScopedResource()
                    defer { if accessing { url.stopAccessingSecurityScopedResource() } }
                    let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                    guard size <= PortableBackup.maximumBytes else { throw PortableBackup.Failure.oversized }
                    let incoming = try store.readSyncData(Data(contentsOf: url), passphrase: syncPassword)
                    conflictDescriptions = try store.syncConflictDescriptions(incoming)
                    pendingSync = incoming
                    showSyncPreview = true
                } catch { syncStatus = error.localizedDescription }
            }
            .sheet(isPresented: $showRestorePreview) {
                restorePreviewSheet
            }
            .fileImporter(
                isPresented: $showRestorePicker,
                allowedContentTypes: [
                    .data,
                    UTType(filenameExtension: "enc") ?? .data,
                    .json
                ]
            ) { result in
                switch result {
                case .success(let url):
                    do {
                        let didAccess = url.startAccessingSecurityScopedResource()
                        defer {
                            if didAccess { url.stopAccessingSecurityScopedResource() }
                        }
                        let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                        guard size <= PortableBackup.maximumBytes else { throw PortableBackup.Failure.oversized }
                        let data = try Data(contentsOf: url)
                        let preview = try store.previewEncryptedBackupData(data, passphrase: backupPassphrase, allowLegacy: allowLegacyBackup)
                        pendingRestorePassphrase = backupPassphrase
                        pendingLegacyAllowed = allowLegacyBackup
                        pendingRestoreData = data
                        pendingRestorePreview = preview
                        showRestorePreview = true
                    } catch {
                        backupStatus = "Restore failed: \(error.localizedDescription)"
                    }
                case .failure(let error):
                    backupStatus = "Restore cancelled: \(error.localizedDescription)"
                }
            }
        }
    }

    private var restorePreviewSheet: some View {
        NavigationStack {
            List {
                Section("Backup preview") {
                    if let preview = pendingRestorePreview {
                        Label("Transactions: \(preview.transactionCount)", systemImage: "tray.full")
                        Text("New IDs: \(preview.newCount) · Existing IDs: \(preview.existingIDCount)")
                        Text("Merge keeps your current record for each matching transaction ID. Similar purchases with different IDs are preserved.")
                            .font(.caption)
                        if preview.isLegacy {
                            Text("Legacy format: authenticity cannot be verified. Restore only if you trust the file.")
                                .font(.caption).foregroundStyle(.orange)
                        }

                        if let start = preview.dateRangeStart, let end = preview.dateRangeEnd {
                            Label(
                                "Range: \(AppFormatters.shortDate.string(from: start)) to \(AppFormatters.shortDate.string(from: end))",
                                systemImage: "calendar"
                            )
                        }

                        if !preview.topSources.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Top sources")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                ForEach(preview.topSources, id: \.self) { source in
                                    Text("- \(source)")
                                        .font(.caption)
                                }
                            }
                        }
                    } else {
                        Text("No preview data available.")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Apply restore") {
                    Button("Merge with existing data") {
                        applyRestore(merge: true)
                    }
                    .foregroundStyle(MoneyLensTheme.teal)

                    Button("Replace current transactions", role: .destructive) {
                        confirmReplace = true
                    }
                    .foregroundStyle(MoneyLensTheme.red)
                }
            }
            .navigationTitle("Confirm Restore")
            .confirmationDialog("Replace every current transaction?", isPresented: $confirmReplace, titleVisibility: .visible) {
                Button("Replace all transactions", role: .destructive) { applyRestore(merge: false) }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes current transactions that are absent from the backup. Export a separate backup first.")
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        pendingRestoreData = nil
                        pendingRestorePreview = nil
                        pendingRestorePassphrase = ""
                        pendingLegacyAllowed = false
                        showRestorePreview = false
                    }
                }
            }
        }
    }

    private func applyRestore(merge: Bool) {
        guard let data = pendingRestoreData else {
            backupStatus = "Restore failed: missing backup payload."
            showRestorePreview = false
            return
        }

        do {
            try store.restoreFromEncryptedBackupData(data, passphrase: pendingRestorePassphrase, merge: merge, allowLegacy: pendingLegacyAllowed)
            backupStatus = merge
                ? "Backup restored and merged successfully."
                : "Backup restored and replaced current transactions."
        } catch {
            backupStatus = "Restore failed: \(error.localizedDescription)"
        }

        pendingRestoreData = nil
        pendingRestorePreview = nil
        pendingRestorePassphrase = ""
        pendingLegacyAllowed = false
        showRestorePreview = false
    }

    private func applySyncFile(_ policy: SyncConflictPolicy) {
        guard let incoming = pendingSync else { return }
        do {
            // If the local state changed while previewing, require a fresh preview.
            guard try store.syncConflictDescriptions(incoming) == conflictDescriptions else {
                conflictDescriptions = try store.syncConflictDescriptions(incoming)
                syncStatus = "Local changes detected. Review the updated conflicts."
                return
            }
            try store.applySync(incoming, policy: policy)
            syncStatus = "Merged successfully. Export an updated file to send changes back."
            pendingSync = nil
            showSyncPreview = false
        } catch { syncStatus = error.localizedDescription; pendingSync = nil; showSyncPreview = false }
    }

    private func writeTempFile(name: String, data: Data) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try data.write(to: url, options: .atomic)
        return url
    }

    private func writeICloudBackupIfAvailable(data: Data) throws -> URL? {
        guard let ubiquity = FileManager.default.url(forUbiquityContainerIdentifier: nil) else {
            return nil
        }
        let docs = ubiquity.appendingPathComponent("Documents", isDirectory: true)
        try FileManager.default.createDirectory(at: docs, withIntermediateDirectories: true)
        let url = docs.appendingPathComponent("moneylens_backup_\(UUID().uuidString).enc")
        try data.write(to: url, options: .atomic)
        return url
    }
}

private struct SourcePermission: Identifiable {
    var id: String { name }
    var name: String
    var symbol: String
    var status: String
    var enabled: Bool
}
