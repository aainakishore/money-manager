import Foundation
import Combine

struct BackupPreview {
    var transactionCount: Int
    var dateRangeStart: Date?
    var dateRangeEnd: Date?
    var topSources: [String]
    var isLegacy: Bool
    var newCount: Int
    var existingIDCount: Int
}

/// Persistent spending store. Transactions are saved as JSON in the app's
/// Documents directory and survive app kills, updates, and long inactivity
/// periods. Data is only removed if the user deletes the app.
final class SpendingStore: ObservableObject {

    // MARK: - Published state

    private var isApplyingPersistedExpense = false
    private var transactionStorageBlocked = false
    private var syncLedger = SyncLedger()
    @Published private(set) var transactionWriteError: String?
    private struct Personalization: Codable {
        var merchantIcons: [String: Data] = [:]
        var customSubcategories: [String: [String]] = [:]
    }
    @Published private var personalization = Personalization()
    private var personalizationBlocked = false
    private static let personalizationURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("moneylens_personalization.json")

    func merchantIcon(for merchant: String) -> Data? {
        personalization.merchantIcons[ExpenseQuery.merchantKey(merchant)]
    }

    func saveMerchantIcon(_ data: Data?, for merchant: String) throws {
        let key = ExpenseQuery.merchantKey(merchant)
        guard !key.isEmpty, key.count <= 200 else { throw PersonalizationError.invalidName }
        var next = personalization
        if let data {
            guard !data.isEmpty, data.count <= 80_000 else { throw PersonalizationError.tooLarge }
            guard next.merchantIcons[key] != nil || next.merchantIcons.count < 100 else { throw PersonalizationError.limit }
            next.merchantIcons[key] = data
        } else {
            next.merchantIcons.removeValue(forKey: key)
        }
        try persistPersonalization(next)
    }

    func subcategories(for category: SpendCategory) -> [String] {
        category.subcategories + (personalization.customSubcategories[category.rawValue] ?? [])
    }

    func addCustomSubcategory(_ name: String, under category: SpendCategory) throws -> String {
        let clean = name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard !clean.isEmpty, clean.count <= 60 else { throw PersonalizationError.invalidName }
        if let existing = subcategories(for: category).first(where: { $0.caseInsensitiveCompare(clean) == .orderedSame }) { return existing }
        var next = personalization
        guard next.customSubcategories.values.reduce(0, { $0 + $1.count }) < 200 else { throw PersonalizationError.limit }
        next.customSubcategories[category.rawValue, default: []].append(clean)
        try persistPersonalization(next)
        return clean
    }

    private func persistPersonalization(_ next: Personalization) throws {
        guard !personalizationBlocked else { throw PersonalizationError.unreadable }
        let data = try JSONEncoder().encode(next)
        let encrypted = try SecureStorageService.encrypt(data)
        try encrypted.write(to: Self.personalizationURL, options: .atomic)
        personalization = next
    }

    private enum PersonalizationError: LocalizedError {
        case invalidName, tooLarge, limit, unreadable
        var errorDescription: String? {
            switch self {
            case .invalidName: return "Enter a valid name."
            case .tooLarge: return "The icon is too large."
            case .limit: return "Personalization storage limit reached."
            case .unreadable: return "Existing personalization could not be read and will not be overwritten."
            }
        }
    }
    @Published private(set) var transactions: [SpendTransaction] {
        didSet { if !isApplyingPersistedExpense { save() } }
    }

    @Published private(set) var categoryBudgets: [SpendCategory: Decimal] {
        didSet { saveBudgets() }
    }

    @Published private(set) var subscriptionActions: [String: String] {
        didSet { saveSubscriptionActions() }
    }

    @Published private(set) var ignoredDedupePairs: Set<String> {
        didSet { saveIgnoredDedupePairs() }
    }

    @Published private(set) var paymentConfirmations: [String: PendingPaymentMeta] {
        didSet { savePaymentConfirmations() }
    }

    @Published private(set) var assetAccounts: [AssetAccount] {
        didSet { saveAssetAccounts() }
    }

    @Published private(set) var liabilityAccounts: [LiabilityAccount] {
        didSet { saveLiabilityAccounts() }
    }

    @Published private(set) var netWorthSnapshots: [NetWorthSnapshot] {
        didSet { saveNetWorthSnapshots() }
    }

    @Published private(set) var holdings: [PortfolioHolding] {
        didSet { saveHoldings() }
    }

    @Published private(set) var billReminders: [BillReminder] {
        didSet { saveBillReminders() }
    }

    @Published private(set) var consentLedger: [ConsentRecord] {
        didSet { saveConsentLedger() }
    }

    @Published private(set) var auditEvents: [AuditEvent] {
        didSet { saveAuditEvents() }
    }

    @Published private(set) var corporateActions: [CorporateAction] {
        didSet { saveCorporateActions() }
    }

    let analyzer: SpendingAnalyzer
    let portfolioAnalyzer = PortfolioAnalyzer()
    let actionQueueService = ActionQueueService()
    let journalGenerator = MonthlyJournalGenerator()
    let fraudDetector = FraudAnomalyDetector()
    let cashbackOptimizer = CashbackOptimizer()
    let brokerRegistry = BrokerConnectorRegistry()
    let corporateActionsEngine = CorporateActionsEngine()
    let familyShareService = FamilyShareService()

    // MARK: - Persistence URL

    /// ~/Documents/moneylens_transactions.json
    /// Included in iCloud Backup automatically when the user has iCloud on.
    private static let dataURL: URL = {
        FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("moneylens_transactions.json")
    }()

    private static let budgetURL: URL = {
        FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("moneylens_budgets.json")
    }()

    private static let subscriptionActionsURL: URL = {
        FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("moneylens_subscription_actions.json")
    }()

    private static let ignoredDedupeURL: URL = {
        FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("moneylens_ignored_dedupe_pairs.json")
    }()

    private static let paymentConfirmationsURL: URL = {
        FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("moneylens_payment_confirmations.json")
    }()

    private static let assetAccountsURL: URL = {
        FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("moneylens_asset_accounts.json")
    }()

    private static let liabilityAccountsURL: URL = {
        FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("moneylens_liability_accounts.json")
    }()

    private static let netWorthSnapshotsURL: URL = {
        FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("moneylens_net_worth_snapshots.json")
    }()

    private static let holdingsURL: URL = {
        FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("moneylens_holdings.json")
    }()

    private static let billRemindersURL: URL = {
        FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("moneylens_bill_reminders.json")
    }()

    private static let consentLedgerURL: URL = {
        FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("moneylens_consent_ledger.json")
    }()

    private static let auditEventsURL: URL = {
        FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("moneylens_audit_events.json")
    }()

    private static let corporateActionsURL: URL = {
        FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("moneylens_corporate_actions.json")
    }()

    // MARK: - Init

    init(analyzer: SpendingAnalyzer = SpendingAnalyzer(calendar: SampleData.calendar)) {
        self.analyzer = analyzer
        // Load existing transactions; a new installation starts empty.
        let loaded = Self.loadFromDisk()
        let initialLedger = loaded ?? SyncLedger()
        self.syncLedger = initialLedger
        self.transactions = initialLedger.transactions
        // Never replace an existing unreadable encrypted file.
        transactionStorageBlocked = loaded == nil && FileManager.default.fileExists(atPath: Self.dataURL.path)

        let loadedBudgets = Self.loadBudgetsFromDisk()
        self.categoryBudgets = loadedBudgets ?? [
            .foodDelivery: 4000,
            .groceries: 9000,
            .shopping: 6000,
            .subscriptions: 1500
        ]

        self.subscriptionActions = Self.loadSubscriptionActionsFromDisk() ?? [:]
        self.ignoredDedupePairs = Self.loadIgnoredDedupePairsFromDisk() ?? []
        self.paymentConfirmations = Self.loadPaymentConfirmationsFromDisk() ?? [:]
        self.assetAccounts = Self.loadAssetAccountsFromDisk() ?? []
        self.liabilityAccounts = Self.loadLiabilityAccountsFromDisk() ?? []
        self.netWorthSnapshots = Self.loadNetWorthSnapshotsFromDisk() ?? []
        self.holdings = Self.loadHoldingsFromDisk() ?? []
        self.billReminders = Self.loadBillRemindersFromDisk() ?? []
        self.consentLedger = Self.loadConsentLedgerFromDisk() ?? []
        self.auditEvents = Self.loadAuditEventsFromDisk() ?? []
        self.corporateActions = Self.loadCorporateActionsFromDisk() ?? []
        let loadedPersonalization: Personalization? = Self.loadEncryptedJSON(from: Self.personalizationURL)
        self.personalization = loadedPersonalization ?? Personalization()
        personalizationBlocked = loadedPersonalization == nil && FileManager.default.fileExists(atPath: Self.personalizationURL.path)

        // All stored properties must be initialized before calling instance methods.
        // Only create defaults for a missing file; preserve unreadable existing data.
        if loadedBudgets == nil && !FileManager.default.fileExists(atPath: Self.budgetURL.path) {
            saveBudgets()
        }
    }

    // MARK: - Computed analytics

    /// Current calendar month for dashboard display
    var selectedMonth: Date { Date() }

    var expenseTransactions: [SpendTransaction] {
        transactions.filter { !$0.isCredit && !$0.isLiteTopUp && !isAwaitingUPIConfirmation($0) }
    }

    func isAwaitingUPIConfirmation(_ transaction: SpendTransaction) -> Bool {
        if let pending = transaction.upiPending { return pending }
        guard let meta = paymentConfirmations[transaction.id.uuidString] else { return false }
        return meta.state != .confirmed
    }

    var monthlyTotal: Decimal {
        analyzer.monthlyTotal(for: expenseTransactions, containing: selectedMonth)
    }

    var categoryBreakdown: [CategorySpend] {
        analyzer.categoryBreakdown(for: expenseTransactions, containing: selectedMonth)
    }

    var merchantBreakdown: [MerchantSpend] {
        analyzer.merchantBreakdown(for: expenseTransactions, containing: selectedMonth)
    }

    var priceInsights: [PriceChangeInsight] {
        analyzer.priceIncreaseInsights(for: expenseTransactions)
    }

    var monthOverMonthDeltas: [MonthOverMonthCategoryDelta] {
        analyzer.monthOverMonthCategoryDeltas(for: expenseTransactions, containing: selectedMonth)
    }

    var unusualSpendAlerts: [SpendAnomaly] {
        analyzer.unusualWeeklySpendAlerts(for: expenseTransactions, containing: Date())
    }

    var recurringCharges: [RecurringChargeInsight] {
        analyzer.recurringCharges(for: expenseTransactions)
    }

    var totalAssets: Decimal { assetAccounts.reduce(Decimal.zero) { $0 + $1.balance } }
    var totalLiabilities: Decimal { liabilityAccounts.reduce(Decimal.zero) { $0 + $1.outstanding } }
    var currentNetWorth: Decimal { totalAssets - totalLiabilities }

    func netWorthTimeline() -> [NetWorthSnapshot] {
        analyzer.netWorthTimeline(
            snapshots: netWorthSnapshots,
            assets: assetAccounts,
            liabilities: liabilityAccounts,
            endingAt: Date()
        )
    }

    func cashflowForecast(windowDays: Int) -> CashflowForecast {
        analyzer.cashflowForecast(
            for: expenseTransactions,
            liabilities: liabilityAccounts,
            windowDays: windowDays,
            endingAt: Date()
        )
    }

    func addOrUpdate(asset: AssetAccount) {
        if let index = assetAccounts.firstIndex(where: { $0.id == asset.id }) {
            assetAccounts[index] = asset
        } else {
            assetAccounts.append(asset)
        }
    }

    func removeAsset(id: UUID) {
        assetAccounts.removeAll { $0.id == id }
    }

    func addOrUpdate(liability: LiabilityAccount) {
        if let index = liabilityAccounts.firstIndex(where: { $0.id == liability.id }) {
            liabilityAccounts[index] = liability
        } else {
            liabilityAccounts.append(liability)
        }
    }

    func removeLiability(id: UUID) {
        liabilityAccounts.removeAll { $0.id == id }
    }

    func captureNetWorthSnapshot(date: Date = Date()) {
        netWorthSnapshots.append(
            NetWorthSnapshot(
                date: date,
                assetsTotal: totalAssets,
                liabilitiesTotal: totalLiabilities
            )
        )
    }

    // MARK: - Portfolio

    var portfolioMetrics: PortfolioMetrics {
        portfolioAnalyzer.metrics(for: holdings)
    }

    var portfolioTaxPreview: TaxPreview {
        portfolioAnalyzer.taxPreview(holdings: holdings)
    }

    func portfolioRebalanceAlerts(target: [HoldingKind: Double], bandPercent: Double = 5) -> [String] {
        portfolioAnalyzer.rebalanceAlerts(for: holdings, targetAllocation: target, bandPercent: bandPercent)
    }

    func addOrUpdate(holding: PortfolioHolding) {
        if let idx = holdings.firstIndex(where: { $0.id == holding.id }) {
            holdings[idx] = holding
        } else {
            holdings.append(holding)
        }
        recordAudit(action: "Holding updated", details: holding.name)
    }

    func removeHolding(id: UUID) {
        if let removed = holdings.first(where: { $0.id == id }) {
            recordAudit(action: "Holding removed", details: removed.name)
        }
        holdings.removeAll { $0.id == id }
    }

    func importCASHoldings(_ rows: [CASHolding]) {
        for row in rows {
            let holding = PortfolioHolding(
                name: row.schemeName,
                kind: .mutualFund,
                folio: row.folio,
                units: row.units,
                avgCost: row.nav,
                currentPrice: row.nav,
                purchaseDate: Date()
            )
            addOrUpdate(holding: holding)
        }
        recordAudit(action: "CAS import", details: "Imported \(rows.count) holdings")
    }

    // MARK: - Bills cockpit

    func addOrUpdate(bill: BillReminder) {
        if let idx = billReminders.firstIndex(where: { $0.id == bill.id }) {
            billReminders[idx] = bill
        } else {
            billReminders.append(bill)
        }
    }

    func removeBill(id: UUID) {
        billReminders.removeAll { $0.id == id }
    }

    func markBillPaid(id: UUID) {
        guard let idx = billReminders.firstIndex(where: { $0.id == id }) else { return }
        var bill = billReminders[idx]
        bill.lastPaidAt = Date()
        if let next = Calendar.current.date(byAdding: .day, value: bill.recurringDays, to: bill.dueDate) {
            bill.dueDate = next
        }
        billReminders[idx] = bill
    }

    var upcomingBills: [BillReminder] {
        billReminders.sorted { $0.dueDate < $1.dueDate }
    }

    // MARK: - AI action queue + journal + fraud + cashback

    var weeklyActionQueue: [AIActionItem] {
        actionQueueService.generate(
            transactions: expenseTransactions,
            analyzer: analyzer,
            recurringCharges: recurringCharges,
            anomalies: unusualSpendAlerts,
            budgetStatuses: budgetStatuses,
            liabilities: liabilityAccounts
        )
    }

    var monthlyJournal: MonthlyJournal {
        journalGenerator.generate(for: expenseTransactions, analyzer: analyzer)
    }

    var fraudAlerts: [AnomalyAlert] {
        fraudDetector.detect(transactions: expenseTransactions)
    }

    func cashbackHint(for merchant: String) -> String? {
        cashbackOptimizer.suggest(for: merchant)
    }

    // MARK: - Consent ledger

    func recordConsent(provider: String, scopes: [String]) {
        consentLedger.append(ConsentRecord(
            provider: provider,
            scopes: scopes,
            grantedAt: Date()
        ))
        recordAudit(action: "Consent granted", details: "\(provider): \(scopes.joined(separator: ", "))")
    }

    func revokeConsent(id: UUID) {
        guard let idx = consentLedger.firstIndex(where: { $0.id == id }) else { return }
        var record = consentLedger[idx]
        record.revokedAt = Date()
        consentLedger[idx] = record
        recordAudit(action: "Consent revoked", details: record.provider)
    }

    // MARK: - Audit log

    func recordAudit(action: String, details: String) {
        let event = AuditEvent(action: action, details: details)
        auditEvents.append(event)
        if auditEvents.count > 500 {
            auditEvents.removeFirst(auditEvents.count - 500)
        }
    }

    // MARK: - Broker connectors

    func importHoldingsFromBroker(provider: BrokerProvider) async {
        let connector = brokerRegistry.connector(for: provider)
        do {
            let dtos = try await connector.fetchHoldings()
            let newHoldings = dtos.map { dto in
                PortfolioHolding(
                    name: dto.name,
                    kind: dto.kind,
                    folio: dto.symbol,
                    units: dto.units,
                    avgCost: dto.avgCost,
                    currentPrice: dto.lastPrice,
                    purchaseDate: Calendar.current.date(byAdding: .day, value: -180, to: Date()) ?? Date(),
                    sector: dto.sector
                )
            }
            for holding in newHoldings {
                addOrUpdate(holding: holding)
            }
            recordConsent(provider: provider.title, scopes: provider.scopes)
            recordAudit(action: "Broker import", details: "\(provider.title) imported \(newHoldings.count) holdings")
        } catch {
            recordAudit(action: "Broker import failed", details: "\(provider.title): \(error.localizedDescription)")
        }
    }

    // MARK: - Corporate actions

    func addOrUpdate(corporateAction: CorporateAction) {
        if let idx = corporateActions.firstIndex(where: { $0.id == corporateAction.id }) {
            corporateActions[idx] = corporateAction
        } else {
            corporateActions.append(corporateAction)
        }
    }

    func removeCorporateAction(id: UUID) {
        corporateActions.removeAll { $0.id == id }
    }

    func applyAllCorporateActions() {
        for action in corporateActions {
            holdings = corporateActionsEngine.apply(action: action, to: holdings)
        }
        recordAudit(action: "Corporate actions applied", details: "Applied \(corporateActions.count) entries")
    }

    // MARK: - Device integrity

    var deviceIntegritySignals: [String] {
        DeviceIntegrityCheck.runHeuristics()
    }

    var budgetStatuses: [CategoryBudgetStatus] {
        analyzer.budgetStatuses(for: expenseTransactions, budgets: categoryBudgets, containing: selectedMonth)
    }

    func merchantMonthlySeries(merchant: String, monthsBack: Int = 6) -> [MerchantMonthlyPoint] {
        analyzer.merchantMonthlySeries(
            for: expenseTransactions,
            merchant: merchant,
            monthsBack: monthsBack,
            endingAt: selectedMonth
        )
    }

    func goalProgress(merchant: String, targetMonthlyReduction: Decimal) -> GoalBucketProgress {
        analyzer.goalProgress(
            for: expenseTransactions,
            merchant: merchant,
            targetMonthlyReduction: targetMonthlyReduction,
            containing: selectedMonth
        )
    }

    func averageOrderValue(merchant: String) -> Decimal {
        analyzer.averageOrderValue(for: expenseTransactions, merchant: merchant)
    }

    func mostRepeatedItems(merchant: String) -> [MerchantItemFrequency] {
        analyzer.mostRepeatedItems(for: expenseTransactions, merchant: merchant)
    }

    func itemInflationHeatmap(merchant: String, monthsBack: Int = 6) -> [ItemInflationCell] {
        analyzer.itemInflationHeatmap(for: expenseTransactions, merchant: merchant, monthsBack: monthsBack, endingAt: selectedMonth)
    }

    // MARK: - Mutations

    /// Write the whole next snapshot atomically before publishing changes.
    private func persistLedger(_ ledger: SyncLedger) throws {
        guard !transactionStorageBlocked else { throw TransactionStorageFailure.unreadableExistingFile }
        let encoded = try ledger.encoded()
        // Canonicalize ISO-8601 precision before publishing. The revision must identify
        // the same content in memory, on disk and in an exported file.
        let canonical = try SyncLedger.decode(encoded)
        try UPILiteLedger.validate(canonical.transactions)
        let encrypted = try SecureStorageService.encrypt(encoded)
        try encrypted.write(to: Self.dataURL, options: .atomic)
        syncLedger = canonical
        isApplyingPersistedExpense = true
        transactions = canonical.transactions
        isApplyingPersistedExpense = false
        transactionWriteError = nil
    }

    private enum TransactionStorageFailure: LocalizedError {
        case unreadableExistingFile
        var errorDescription: String? {
            "Existing transaction storage could not be opened. It has not been overwritten. Check the original signing identity and encryption key."
        }
    }

    private func persistReviewedExpenses(_ next: [SpendTransaction]) -> Bool {
        do { try persistLedger(syncLedger.updating(next)); return true }
        catch { transactionWriteError = error.localizedDescription; return false }
    }

    func exportSyncData(passphrase: String) throws -> Data {
        guard !transactionStorageBlocked else { throw PortableBackup.Failure.storage }
        // Persist migrated revision IDs before the first export.
        try persistLedger(syncLedger)
        return try PortableBackup.seal(syncLedger.encoded(), passphrase: passphrase)
    }

    func readSyncData(_ data: Data, passphrase: String) throws -> SyncLedger {
        try SyncLedger.decode(PortableBackup.open(data, passphrase: passphrase))
    }

    func syncConflictDescriptions(_ incoming: SyncLedger) throws -> [String] {
        let ids = try syncLedger.conflicts(with: incoming)
        return ids.map { id in
            let local = syncLedger.records.first { $0.id == id }?.transaction
            let remote = incoming.records.first { $0.id == id }?.transaction
            func label(_ tx: SpendTransaction?) -> String {
                guard let tx else { return "Deleted" }
                return "\(tx.merchant) · \(tx.amount) · \(tx.date.formatted(date: .abbreviated, time: .omitted))"
            }
            return "\(id.uuidString.prefix(8)): This device: \(label(local)) | File: \(label(remote))"
        }
    }

    func applySync(_ incoming: SyncLedger, policy: SyncConflictPolicy) throws {
        try persistLedger(syncLedger.merged(with: incoming, policy: policy))
    }

    func saveReviewedExpense(_ transaction: SpendTransaction, replacing: Bool = false) -> Bool {
        var next = transactions
        if replacing {
            guard let index = next.firstIndex(where: { $0.id == transaction.id }) else { transactionWriteError = "The expense no longer exists."; return false }
            next[index] = transaction
        } else {
            guard !next.contains(where: { $0.id == transaction.id }) else { transactionWriteError = "This transaction is already saved. Open History to check it."; return false }
            next.append(transaction)
        }
        next.sort { $0.date > $1.date }
        guard persistReviewedExpenses(next) else { return false }
        if !replacing && !transaction.isCredit && !transaction.isLiteTopUp && transaction.liteFundingID == nil && transaction.source != .upiDeepLink {
            reconcilePendingPayments(with: transaction)
        }
        return true
    }

    func deleteReviewedExpense(id: UUID) -> Bool {
        persistReviewedExpenses(transactions.filter { $0.id != id })
    }

    func add(_ transaction: SpendTransaction) {
        guard saveReviewedExpense(transaction) else { return }
        // saveReviewedExpense also reconciles pending payments.
    }

    func registerPendingPayment(transactionID: UUID, upiRef: String?, payeeAddress: String?) {
        paymentConfirmations[transactionID.uuidString] = PendingPaymentMeta(
            createdAt: Date(),
            upiRef: upiRef,
            payeeAddress: payeeAddress,
            state: .pending,
            matchedTransactionID: nil
        )
    }

    func paymentQueue(includeConfirmed: Bool = true, sortByRisk: Bool = false) -> [PendingPaymentQueueItem] {
        let queue: [PendingPaymentQueueItem] = transactions.compactMap { tx in
            let meta: PendingPaymentMeta
            if let pending = tx.upiPending {
                meta = PendingPaymentMeta(createdAt: tx.date, state: pending ? .pending : .confirmed)
            } else if let legacy = paymentConfirmations[tx.id.uuidString] {
                meta = legacy
            } else { return nil }
            if !includeConfirmed && meta.state == .confirmed {
                return nil
            }
            return PendingPaymentQueueItem(
                transaction: tx,
                meta: meta,
                riskScore: paymentRiskScore(meta: meta, transaction: tx)
            )
        }

        if sortByRisk {
            return queue.sorted { lhs, rhs in
                if lhs.riskScore == rhs.riskScore {
                    return lhs.meta.createdAt > rhs.meta.createdAt
                }
                return lhs.riskScore > rhs.riskScore
            }
        }
        return queue.sorted { $0.meta.createdAt > $1.meta.createdAt }
    }

    func markPendingNeedsReview(_ id: UUID) {
        guard var meta = paymentConfirmations[id.uuidString] else { return }
        meta.state = .needsReview
        paymentConfirmations[id.uuidString] = meta
    }

    @discardableResult
    func markPendingConfirmed(_ id: UUID) -> Bool {
        if var transaction = transaction(for: id), transaction.upiPending == true {
            transaction.upiPending = false
            return saveReviewedExpense(transaction, replacing: true)
        }
        guard var meta = paymentConfirmations[id.uuidString] else { return false }
        meta.state = .confirmed
        paymentConfirmations[id.uuidString] = meta
        return true
    }

    func setBudget(for category: SpendCategory, amount: Decimal) {
        categoryBudgets[category] = max(0, amount)
    }

    func setSubscriptionAction(for merchant: String, action: String) {
        subscriptionActions[merchant] = action
    }

    func subscriptionAction(for merchant: String) -> String? {
        subscriptionActions[merchant]
    }

    func delete(at offsets: IndexSet) {
        transactions.remove(atOffsets: offsets)
    }

    func delete(_ transaction: SpendTransaction) {
        transactions.removeAll { $0.id == transaction.id }
    }

    func updateCategory(id: UUID, category: SpendCategory) {
        if let index = transactions.firstIndex(where: { $0.id == id }) {
            if transactions[index].category != category { transactions[index].subcategory = nil }
            transactions[index].category = category
        }
    }

    func isDuplicate(_ candidate: SpendTransaction) -> Bool {
        bestDedupeMatch(for: candidate)?.score ?? 0 >= 0.75
    }

    func bestDedupeMatch(for candidate: SpendTransaction) -> DedupeMatch? {
        let scored: [DedupeMatch] = transactions.compactMap { existing in
            if existing.id == candidate.id { return nil }
            return dedupeScore(candidate: candidate, existing: existing)
        }

        return scored.max(by: { $0.score < $1.score })
    }

    func dedupeQueue(minScore: Double = 0.70) -> [DedupeMatch] {
        var queue: [DedupeMatch] = []
        for lhsIndex in transactions.indices {
            for rhsIndex in transactions.indices where rhsIndex > lhsIndex {
                let lhs = transactions[lhsIndex]
                let rhs = transactions[rhsIndex]
                guard let match = dedupeScore(candidate: rhs, existing: lhs),
                      match.score >= minScore else { continue }
                let key = dedupePairKey(lhs.id, rhs.id)
                if ignoredDedupePairs.contains(key) { continue }
                queue.append(match)
            }
        }
        return queue.sorted { $0.score > $1.score }
    }

    func keepBoth(for match: DedupeMatch) {
        ignoredDedupePairs.insert(dedupePairKey(match.candidateID, match.existingID))
    }

    func mergeDedupe(_ match: DedupeMatch) {
        guard let candidateIndex = transactions.firstIndex(where: { $0.id == match.candidateID }),
              let existingIndex = transactions.firstIndex(where: { $0.id == match.existingID }) else {
            return
        }

        let candidate = transactions[candidateIndex]
        let existing = transactions[existingIndex]
        let keepCandidate = candidate.items.count > existing.items.count || candidate.confidence > existing.confidence

        let keep = keepCandidate ? candidate : existing
        let drop = keepCandidate ? existing : candidate
        let keepIndex = keepCandidate ? candidateIndex : existingIndex

        let merged = SpendTransaction(
            id: keep.id,
            date: max(keep.date, drop.date),
            merchant: keep.merchant,
            sourceApp: keep.sourceApp,
            paymentApp: keep.paymentApp ?? drop.paymentApp,
            amount: keep.amount,
            currencyCode: keep.currencyCode,
            category: keep.category,
            source: keep.source,
            items: keep.items.isEmpty ? drop.items : keep.items,
            confidence: max(keep.confidence, drop.confidence),
            receipt: keep.receipt ?? drop.receipt,
            subcategory: keep.subcategory,
            creditKind: keep.creditKind
        )

        var next = transactions
        next[keepIndex] = merged
        next.removeAll { $0.id == drop.id }
        guard persistReviewedExpenses(next) else { return }
        ignoredDedupePairs.insert(dedupePairKey(candidate.id, existing.id))
    }

    func transaction(for id: UUID) -> SpendTransaction? {
        transactions.first { $0.id == id }
    }

    func resetToSampleData() {
        transactions = SampleData.transactions.sorted { $0.date > $1.date }
    }

    // MARK: - Disk I/O

    private func save() {
        // Legacy mutation callers still pass through the same atomic ledger writer.
        let next = transactions
        if !persistReviewedExpenses(next) {
            isApplyingPersistedExpense = true
            transactions = syncLedger.transactions
            isApplyingPersistedExpense = false
        }
    }

    private func saveBudgets() {
        let encoded = categoryBudgets.reduce(into: [String: String]()) { partial, item in
            partial[item.key.rawValue] = NSDecimalNumber(decimal: item.value).stringValue
        }
        guard let data = try? JSONEncoder().encode(encoded),
              let encrypted = try? SecureStorageService.encrypt(data) else { return }
        try? encrypted.write(to: Self.budgetURL, options: .atomic)
    }

    private func saveSubscriptionActions() {
        guard let data = try? JSONEncoder().encode(subscriptionActions),
              let encrypted = try? SecureStorageService.encrypt(data) else { return }
        try? encrypted.write(to: Self.subscriptionActionsURL, options: .atomic)
    }

    private func saveIgnoredDedupePairs() {
        guard let data = try? JSONEncoder().encode(Array(ignoredDedupePairs)),
              let encrypted = try? SecureStorageService.encrypt(data) else { return }
        try? encrypted.write(to: Self.ignoredDedupeURL, options: .atomic)
    }

    private func savePaymentConfirmations() {
        guard let data = try? JSONEncoder().encode(paymentConfirmations),
              let encrypted = try? SecureStorageService.encrypt(data) else { return }
        try? encrypted.write(to: Self.paymentConfirmationsURL, options: .atomic)
    }

    private func saveAssetAccounts() {
        guard let data = try? JSONEncoder().encode(assetAccounts),
              let encrypted = try? SecureStorageService.encrypt(data) else { return }
        try? encrypted.write(to: Self.assetAccountsURL, options: .atomic)
    }

    private func saveLiabilityAccounts() {
        guard let data = try? JSONEncoder().encode(liabilityAccounts),
              let encrypted = try? SecureStorageService.encrypt(data) else { return }
        try? encrypted.write(to: Self.liabilityAccountsURL, options: .atomic)
    }

    private func saveNetWorthSnapshots() {
        guard let data = try? JSONEncoder().encode(netWorthSnapshots),
              let encrypted = try? SecureStorageService.encrypt(data) else { return }
        try? encrypted.write(to: Self.netWorthSnapshotsURL, options: .atomic)
    }

    private func saveHoldings() {
        guard let data = try? JSONEncoder().encode(holdings),
              let encrypted = try? SecureStorageService.encrypt(data) else { return }
        try? encrypted.write(to: Self.holdingsURL, options: .atomic)
    }

    private func saveBillReminders() {
        guard let data = try? JSONEncoder().encode(billReminders),
              let encrypted = try? SecureStorageService.encrypt(data) else { return }
        try? encrypted.write(to: Self.billRemindersURL, options: .atomic)
    }

    private func saveConsentLedger() {
        guard let data = try? JSONEncoder().encode(consentLedger),
              let encrypted = try? SecureStorageService.encrypt(data) else { return }
        try? encrypted.write(to: Self.consentLedgerURL, options: .atomic)
    }

    private func saveAuditEvents() {
        guard let data = try? JSONEncoder().encode(auditEvents),
              let encrypted = try? SecureStorageService.encrypt(data) else { return }
        try? encrypted.write(to: Self.auditEventsURL, options: .atomic)
    }

    private func saveCorporateActions() {
        guard let data = try? JSONEncoder().encode(corporateActions),
              let encrypted = try? SecureStorageService.encrypt(data) else { return }
        try? encrypted.write(to: Self.corporateActionsURL, options: .atomic)
    }

    private static func loadFromDisk() -> SyncLedger? {
        guard let data = try? Data(contentsOf: dataURL),
              let decrypted = try? SecureStorageService.decryptIfNeeded(data) else { return nil }
        if let ledger = try? SyncLedger.decode(decrypted) { return ledger }
        guard let rows = try? PortableBackup.decodeTransactions(decrypted) else { return nil }
        return try? SyncLedger.bootstrap(rows).validated()
    }

    private static func loadBudgetsFromDisk() -> [SpendCategory: Decimal]? {
        let url = budgetURL
        guard FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        let payloadData = (try? SecureStorageService.decryptIfNeeded(data)) ?? data
        guard let payload = try? JSONDecoder().decode([String: String].self, from: payloadData) else {
            return nil
        }
        return payload.reduce(into: [SpendCategory: Decimal]()) { result, entry in
            guard let category = SpendCategory(rawValue: entry.key),
                  let amount = Decimal(string: entry.value) else { return }
            result[category] = amount
        }
    }

    private static func loadSubscriptionActionsFromDisk() -> [String: String]? {
        let url = subscriptionActionsURL
        guard FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url),
              let decrypted = try? SecureStorageService.decryptIfNeeded(data) else {
            return nil
        }
        return try? JSONDecoder().decode([String: String].self, from: decrypted)
    }

    private static func loadIgnoredDedupePairsFromDisk() -> Set<String>? {
        let url = ignoredDedupeURL
        guard FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url),
              let decrypted = try? SecureStorageService.decryptIfNeeded(data),
              let values = try? JSONDecoder().decode([String].self, from: decrypted) else {
            return nil
        }
        return Set(values)
    }

    private static func loadPaymentConfirmationsFromDisk() -> [String: PendingPaymentMeta]? {
        let url = paymentConfirmationsURL
        guard FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url),
              let decrypted = try? SecureStorageService.decryptIfNeeded(data) else {
            return nil
        }
        return try? JSONDecoder().decode([String: PendingPaymentMeta].self, from: decrypted)
    }

    private static func loadAssetAccountsFromDisk() -> [AssetAccount]? {
        loadEncryptedJSON(from: assetAccountsURL)
    }

    private static func loadLiabilityAccountsFromDisk() -> [LiabilityAccount]? {
        loadEncryptedJSON(from: liabilityAccountsURL)
    }

    private static func loadNetWorthSnapshotsFromDisk() -> [NetWorthSnapshot]? {
        loadEncryptedJSON(from: netWorthSnapshotsURL)
    }

    private static func loadHoldingsFromDisk() -> [PortfolioHolding]? {
        loadEncryptedJSON(from: holdingsURL)
    }

    private static func loadBillRemindersFromDisk() -> [BillReminder]? {
        loadEncryptedJSON(from: billRemindersURL)
    }

    private static func loadConsentLedgerFromDisk() -> [ConsentRecord]? {
        loadEncryptedJSON(from: consentLedgerURL)
    }

    private static func loadAuditEventsFromDisk() -> [AuditEvent]? {
        loadEncryptedJSON(from: auditEventsURL)
    }

    private static func loadCorporateActionsFromDisk() -> [CorporateAction]? {
        loadEncryptedJSON(from: corporateActionsURL)
    }

    private static func loadEncryptedJSON<T: Decodable>(from url: URL) -> T? {
        guard FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url) else { return nil }
        let payload = (try? SecureStorageService.decryptIfNeeded(data)) ?? data
        return try? JSONDecoder().decode(T.self, from: payload)
    }

    func exportJSONData() throws -> Data {
        guard !transactionStorageBlocked else { throw PortableBackup.Failure.storage }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(transactions)
    }

    func exportCSVData() -> Data {
        var lines = ["date,merchant,amount,category,source,paymentApp"]
        let iso = ISO8601DateFormatter()
        for tx in transactions {
            let line = [
                iso.string(from: tx.date),
                csvEscape(tx.merchant),
                NSDecimalNumber(decimal: tx.amount).stringValue,
                tx.category.rawValue,
                tx.source.rawValue,
                csvEscape(tx.paymentApp ?? "")
            ].joined(separator: ",")
            lines.append(line)
        }
        return Data(lines.joined(separator: "\n").utf8)
    }

    func encryptedBackupData(passphrase: String) throws -> Data {
        guard !transactionStorageBlocked else { throw PortableBackup.Failure.storage }
        return try PortableBackup.seal(exportJSONData(), passphrase: passphrase)
    }

    func restoreFromEncryptedBackupData(_ data: Data, passphrase: String, merge: Bool, allowLegacy: Bool = false) throws {
        let restored = try decodeBackupTransactions(data, passphrase: passphrase, allowLegacy: allowLegacy)
        let next = try merge
            ? PortableBackup.merge(existing: transactions, incoming: restored.filter { row in !syncLedger.records.contains { $0.id == row.id && $0.transaction == nil } })
            : restored.sorted { $0.date > $1.date }
        guard persistReviewedExpenses(next) else { throw PortableBackup.Failure.storage }
        recordAudit(action: "Transaction backup restored", details: "\(restored.count) records; \(merge ? "merge" : "replace")")
    }

    func previewEncryptedBackupData(_ data: Data, passphrase: String, allowLegacy: Bool = false) throws -> BackupPreview {
        let restored = try decodeBackupTransactions(data, passphrase: passphrase, allowLegacy: allowLegacy)
        let ordered = restored.sorted { $0.date < $1.date }
        let existingIDs = Set(transactions.map(\.id))
        let overlap = restored.filter { existingIDs.contains($0.id) }.count
        let sourceMix = restored
            .reduce(into: [String: Int]()) { $0[$1.source.title, default: 0] += 1 }
            .sorted { $0.value > $1.value }
            .prefix(3)
            .map { "\($0.key) (\($0.value))" }

        return BackupPreview(
            transactionCount: restored.count,
            dateRangeStart: ordered.first?.date,
            dateRangeEnd: ordered.last?.date,
            topSources: sourceMix,
            isLegacy: !PortableBackup.isVersion2(data),
            newCount: restored.count - overlap,
            existingIDCount: overlap
        )
    }

    private func decodeBackupTransactions(_ data: Data, passphrase: String, allowLegacy: Bool) throws -> [SpendTransaction] {
        try PortableBackup.decodeTransactions(PortableBackup.open(data, passphrase: passphrase, allowLegacy: allowLegacy))
    }

    private func dedupePairKey(_ lhs: UUID, _ rhs: UUID) -> String {
        let sorted = [lhs.uuidString, rhs.uuidString].sorted()
        return sorted.joined(separator: "|")
    }

    private func dedupeScore(candidate: SpendTransaction, existing: SpendTransaction) -> DedupeMatch? {
        guard candidate.creditKind == existing.creditKind,
              !isAwaitingUPIConfirmation(candidate), !isAwaitingUPIConfirmation(existing),
              !candidate.isLiteTopUp, !existing.isLiteTopUp,
              candidate.liteFundingID == nil, existing.liteFundingID == nil else { return nil }
        var score = 0.0
        var reasons: [String] = []

        let amountDelta = abs((existing.amount - candidate.amount).doubleValue)
        let maxAmount = max(existing.amount.doubleValue, candidate.amount.doubleValue, 1)
        let amountRatio = amountDelta / maxAmount
        if amountRatio <= 0.02 {
            score += 0.4
            reasons.append("amount match")
        } else if amountRatio <= 0.08 {
            score += 0.2
            reasons.append("amount close")
        }

        let dateDelta = abs(existing.date.timeIntervalSince(candidate.date))
        if dateDelta < 4 * 3600 {
            score += 0.25
            reasons.append("time window overlap")
        } else if dateDelta < 36 * 3600 {
            score += 0.15
            reasons.append("same-day proximity")
        }

        if existing.merchant.caseInsensitiveCompare(candidate.merchant) == .orderedSame {
            score += 0.25
            reasons.append("merchant match")
        } else if existing.merchant.lowercased().contains(candidate.merchant.lowercased()) ||
                    candidate.merchant.lowercased().contains(existing.merchant.lowercased()) {
            score += 0.15
            reasons.append("merchant partial match")
        }

        if existing.source != candidate.source {
            score += 0.1
            reasons.append("different import source")
        }

        guard score >= 0.45 else { return nil }
        return DedupeMatch(
            candidateID: candidate.id,
            existingID: existing.id,
            score: min(1, score),
            reasons: reasons
        )
    }

    private func reconcilePendingPayments(with incoming: SpendTransaction) {
        guard incoming.source == .paymentNotification || incoming.source == .manual || incoming.source == .bankFeed else {
            return
        }

        let incomingText = ([incoming.merchant] + incoming.items.map(\.name)).joined(separator: " ").lowercased()

        for (key, meta) in paymentConfirmations where meta.state == .pending {
            guard let id = UUID(uuidString: key),
                  let pendingTx = transactions.first(where: { $0.id == id }) else { continue }

            var score = 0.0

            let amountDelta = abs((pendingTx.amount - incoming.amount).doubleValue)
            let maxAmount = max(1, pendingTx.amount.doubleValue)
            if amountDelta / maxAmount <= 0.03 { score += 0.5 }

            let dateDelta = abs(pendingTx.date.timeIntervalSince(incoming.date))
            if dateDelta <= 48 * 3600 { score += 0.2 }

            if pendingTx.merchant.lowercased().contains(incoming.merchant.lowercased()) ||
                incoming.merchant.lowercased().contains(pendingTx.merchant.lowercased()) {
                score += 0.2
            }

            if let upiRef = meta.upiRef, !upiRef.isEmpty, incomingText.contains(upiRef.lowercased()) {
                score += 0.5
            }

            if score >= 0.85 {
                var updated = meta
                updated.state = .confirmed
                updated.matchedTransactionID = incoming.id
                paymentConfirmations[key] = updated
            } else if score >= 0.6 {
                var updated = meta
                updated.state = .needsReview
                updated.matchedTransactionID = incoming.id
                paymentConfirmations[key] = updated
            }
        }
    }

    private func csvEscape(_ raw: String) -> String {
        if raw.contains(",") || raw.contains("\"") {
            return "\"" + raw.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return raw
    }

    // MARK: - Debug helpers

    /// Returns the path to the JSON file so you can inspect it in a debugger or Files app
    var storagePath: String { Self.dataURL.path }

    /// File size in KB, or nil if the file does not exist yet
    var storageSizeKB: Int? {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: Self.dataURL.path),
              let size = attrs[.size] as? Int else { return nil }
        return size / 1024
    }

    private func paymentRiskScore(meta: PendingPaymentMeta, transaction: SpendTransaction) -> Double {
        let stateWeight: Double
        switch meta.state {
        case .needsReview: stateWeight = 0.75
        case .pending: stateWeight = 0.55
        case .confirmed: stateWeight = 0.05
        }

        let ageHours = max(0, Date().timeIntervalSince(meta.createdAt) / 3600)
        let ageWeight = min(0.25, ageHours / 96 * 0.25)

        let amountWeight = min(0.20, transaction.amount.doubleValue / 50000 * 0.20)
        return min(1, stateWeight + ageWeight + amountWeight)
    }
}
