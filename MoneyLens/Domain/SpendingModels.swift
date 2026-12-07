import Foundation

struct HouseholdPerson: Codable, Equatable {
    var name: String
    var income: Decimal = 0
    var sleep = 56
    var work = 0
    var care = 0
    var study = 0
}

struct HouseholdCost: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var amount: Decimal = 0
}

struct HouseholdDuty: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var owner = 0
}

struct HouseholdPlan: Codable, Equatable {
    var first = HouseholdPerson(name: "Partner A")
    var second = HouseholdPerson(name: "Partner B")
    var costs = ["Home and groceries", "Help at home", "Travel fund", "Learning fund", "Health and care"].map { HouseholdCost(name: $0) }
    var custom = false
    var firstPercent = 50
    var responsibilities = ""
    var duties = ["Meals and grocery planning", "Bills and renewals", "Care and appointments"].map { HouseholdDuty(name: $0) }
    var lifeStage = ""
    var agreement = ""
    var review = Calendar.current.date(byAdding: .month, value: 1, to: Date()) ?? Date()
    var total: Decimal { costs.reduce(0) { $0 + $1.amount } }
    var firstShare: Decimal? {
        let income = first.income + second.income
        guard total == 0 || custom || income > 0 else { return nil }
        var raw = custom ? total * Decimal(firstPercent) / 100 : income > 0 ? total * first.income / income : 0
        var rounded = Decimal.zero
        NSDecimalRound(&rounded, &raw, 2, .plain)
        return rounded
    }
    var valid: Bool {
        first.income >= 0 && second.income >= 0 && costs.allSatisfy { $0.amount >= 0 }
    }
}

public struct LineItem: Codable, Hashable, Identifiable {
    public var id: UUID
    public var name: String
    public var quantity: Int
    public var unitPrice: Decimal
    public var category: SpendCategory
    public var categoryConfidence: CategoryConfidence
    public var sku: String?
    public var subcategory: String?
    public var productAlias: String?

    public init(
        id: UUID = UUID(),
        name: String,
        quantity: Int,
        unitPrice: Decimal,
        category: SpendCategory,
        categoryConfidence: CategoryConfidence = .medium,
        sku: String? = nil,
        subcategory: String? = nil,
        productAlias: String? = nil
    ) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.unitPrice = unitPrice
        self.category = category
        self.categoryConfidence = categoryConfidence
        self.sku = sku
        self.subcategory = subcategory
        self.productAlias = productAlias
    }

    public var total: Decimal {
        unitPrice * Decimal(quantity)
    }

    public var normalizedName: String {
        name
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
}

public enum CreditKind: String, Codable, CaseIterable {
    case salary = "Salary"
    case refund = "Refund"
    case other = "Other credit"
}

public struct SpendTransaction: Codable, Hashable, Identifiable {
    public var id: UUID
    public var date: Date
    public var merchant: String
    public var sourceApp: String
    public var paymentApp: String?
    public var amount: Decimal
    public var currencyCode: String
    public var category: SpendCategory
    public var source: TransactionSource
    public var items: [LineItem]
    public var confidence: Double
    public var receipt: ReceiptEvidence?
    public var subcategory: String?
    public var creditKind: CreditKind?
    public var liteTopUp: Bool?
    public var liteFundingID: UUID?
    public var upiPending: Bool?

    public var isCredit: Bool { creditKind != nil }
    public var isLiteTopUp: Bool { liteTopUp == true }
    public var bankDebit: Decimal { isCredit || liteFundingID != nil || upiPending == true ? 0 : amount }

    public init(
        id: UUID = UUID(),
        date: Date,
        merchant: String,
        sourceApp: String,
        paymentApp: String? = nil,
        amount: Decimal,
        currencyCode: String = "INR",
        category: SpendCategory,
        source: TransactionSource,
        items: [LineItem],
        confidence: Double = 1.0,
        receipt: ReceiptEvidence? = nil,
        subcategory: String? = nil,
        creditKind: CreditKind? = nil
    ) {
        self.id = id
        self.date = date
        self.merchant = merchant
        self.sourceApp = sourceApp
        self.paymentApp = paymentApp
        self.amount = amount
        self.currencyCode = currencyCode
        self.category = category
        self.source = source
        self.items = items
        self.confidence = confidence
        self.receipt = receipt
        self.subcategory = subcategory
        self.creditKind = creditKind
    }
}

enum UPILiteLedger {
    static func remaining(for topUp: SpendTransaction, in rows: [SpendTransaction], excluding id: UUID? = nil) -> Decimal {
        rows.filter { $0.id != id && $0.liteFundingID == topUp.id }
            .reduce(topUp.amount) { $0 - $1.amount }
    }

    static func validate(_ rows: [SpendTransaction]) throws {
        let topUps = Dictionary(grouping: rows.filter(\.isLiteTopUp), by: \.id)
        var available: [UUID: Decimal] = [:]
        for (id, matches) in topUps {
            guard matches.count == 1, let topUp = matches.first,
                  !topUp.isCredit, topUp.liteFundingID == nil, topUp.amount > 0,
                  topUp.currencyCode == "INR" else { throw Failure.invalidTopUp }
            available[id] = topUp.amount
        }
        for row in rows {
            guard let id = row.liteFundingID else { continue }
            guard let topUp = topUps[id]?.first, row.date >= topUp.date,
                  !row.isCredit, row.currencyCode == "INR", row.amount > 0 else { throw Failure.missingTopUp }
            guard let balance = available[id], balance >= row.amount else { throw Failure.insufficientFunds }
            available[id] = balance - row.amount
        }
    }

    enum Failure: LocalizedError {
        case invalidTopUp, missingTopUp, insufficientFunds
        var errorDescription: String? {
            switch self {
            case .invalidTopUp: return "A UPI Lite top-up must be a positive bank debit in rupees."
            case .missingTopUp: return "A Lite payment needs an existing top-up dated on or before the payment. Reassign linked payments before removing the top-up."
            case .insufficientFunds: return "The linked purchases exceed the amount loaded in this UPI Lite top-up."
            }
        }
    }
}

public struct CategorySpend: Hashable, Identifiable {
    public var category: SpendCategory
    public var amount: Decimal

    public init(category: SpendCategory, amount: Decimal) {
        self.category = category
        self.amount = amount
    }

    public var id: SpendCategory { category }
}

public struct MerchantSpend: Hashable, Identifiable {
    public var merchant: String
    public var amount: Decimal

    public init(merchant: String, amount: Decimal) {
        self.merchant = merchant
        self.amount = amount
    }

    public var id: String { merchant }
}

public struct PriceChangeInsight: Hashable, Identifiable {
    public var id: String { "\(itemName)-\(merchant)" }
    public var itemName: String
    public var merchant: String
    public var previousPrice: Decimal
    public var latestPrice: Decimal
    public var percentageChange: Decimal
    public var latestDate: Date

    public init(
        itemName: String,
        merchant: String,
        previousPrice: Decimal,
        latestPrice: Decimal,
        percentageChange: Decimal,
        latestDate: Date
    ) {
        self.itemName = itemName
        self.merchant = merchant
        self.previousPrice = previousPrice
        self.latestPrice = latestPrice
        self.percentageChange = percentageChange
        self.latestDate = latestDate
    }
}

public struct MonthOverMonthCategoryDelta: Hashable, Identifiable {
    public var category: SpendCategory
    public var currentMonthAmount: Decimal
    public var previousMonthAmount: Decimal

    public init(category: SpendCategory, currentMonthAmount: Decimal, previousMonthAmount: Decimal) {
        self.category = category
        self.currentMonthAmount = currentMonthAmount
        self.previousMonthAmount = previousMonthAmount
    }

    public var id: SpendCategory { category }

    public var deltaAmount: Decimal { currentMonthAmount - previousMonthAmount }

    public var deltaPercent: Decimal? {
        guard previousMonthAmount > .zero else { return nil }
        return (deltaAmount / previousMonthAmount) * 100
    }
}

public struct SpendAnomaly: Hashable, Identifiable {
    public var category: SpendCategory
    public var baselineWeeklySpend: Decimal
    public var currentWeekSpend: Decimal

    public init(category: SpendCategory, baselineWeeklySpend: Decimal, currentWeekSpend: Decimal) {
        self.category = category
        self.baselineWeeklySpend = baselineWeeklySpend
        self.currentWeekSpend = currentWeekSpend
    }

    public var id: SpendCategory { category }

    public var multiple: Decimal {
        guard baselineWeeklySpend > .zero else { return 0 }
        return currentWeekSpend / baselineWeeklySpend
    }
}

public struct SavingsProjection: Hashable {
    public var monthlyReduction: Decimal
    public var annualSavings: Decimal
    public var annualSavingsWithCompounding: Decimal

    public init(monthlyReduction: Decimal, annualSavings: Decimal, annualSavingsWithCompounding: Decimal) {
        self.monthlyReduction = monthlyReduction
        self.annualSavings = annualSavings
        self.annualSavingsWithCompounding = annualSavingsWithCompounding
    }
}

public struct RecurringChargeInsight: Hashable, Identifiable {
    public var merchant: String
    public var averageAmount: Decimal
    public var cadenceDays: Int
    public var lastChargeDate: Date
    public var predictedNextDate: Date

    public init(
        merchant: String,
        averageAmount: Decimal,
        cadenceDays: Int,
        lastChargeDate: Date,
        predictedNextDate: Date
    ) {
        self.merchant = merchant
        self.averageAmount = averageAmount
        self.cadenceDays = cadenceDays
        self.lastChargeDate = lastChargeDate
        self.predictedNextDate = predictedNextDate
    }

    public var id: String { merchant }
}

public struct MerchantMonthlyPoint: Hashable, Identifiable {
    public var merchant: String
    public var monthStart: Date
    public var amount: Decimal

    public init(merchant: String, monthStart: Date, amount: Decimal) {
        self.merchant = merchant
        self.monthStart = monthStart
        self.amount = amount
    }

    public var id: String { "\(merchant)-\(monthStart.timeIntervalSince1970)" }
}

public struct CategoryBudgetStatus: Hashable, Identifiable {
    public var category: SpendCategory
    public var monthlyBudget: Decimal
    public var spentSoFar: Decimal
    public var elapsedMonthRatio: Double

    public init(category: SpendCategory, monthlyBudget: Decimal, spentSoFar: Decimal, elapsedMonthRatio: Double) {
        self.category = category
        self.monthlyBudget = monthlyBudget
        self.spentSoFar = spentSoFar
        self.elapsedMonthRatio = elapsedMonthRatio
    }

    public var id: SpendCategory { category }
    public var usedRatio: Double {
        guard monthlyBudget > 0 else { return 0 }
        let spent = NSDecimalNumber(decimal: spentSoFar).doubleValue
        let budget = NSDecimalNumber(decimal: monthlyBudget).doubleValue
        return min(3, spent / max(1, budget))
    }
    public var isPaceHigh: Bool { usedRatio > (elapsedMonthRatio + 0.12) }
}

public struct DedupeMatch: Hashable, Identifiable {
    public var candidateID: UUID
    public var existingID: UUID
    public var score: Double
    public var reasons: [String]

    public init(candidateID: UUID, existingID: UUID, score: Double, reasons: [String]) {
        self.candidateID = candidateID
        self.existingID = existingID
        self.score = score
        self.reasons = reasons
    }

    public var id: String { "\(candidateID.uuidString)-\(existingID.uuidString)" }
}

public struct GoalBucketProgress: Hashable {
    public var merchant: String
    public var targetMonthlyReduction: Decimal
    public var currentMonthSpend: Decimal
    public var previousMonthSpend: Decimal

    public init(merchant: String, targetMonthlyReduction: Decimal, currentMonthSpend: Decimal, previousMonthSpend: Decimal) {
        self.merchant = merchant
        self.targetMonthlyReduction = targetMonthlyReduction
        self.currentMonthSpend = currentMonthSpend
        self.previousMonthSpend = previousMonthSpend
    }

    public var achievedReduction: Decimal { max(0, previousMonthSpend - currentMonthSpend) }
    public var progressRatio: Double {
        guard targetMonthlyReduction > 0 else { return 0 }
        let achieved = NSDecimalNumber(decimal: achievedReduction).doubleValue
        let target = NSDecimalNumber(decimal: targetMonthlyReduction).doubleValue
        return min(1.5, achieved / max(1, target))
    }
}

public struct MerchantItemFrequency: Hashable, Identifiable {
    public var itemName: String
    public var orderCount: Int
    public var latestUnitPrice: Decimal

    public init(itemName: String, orderCount: Int, latestUnitPrice: Decimal) {
        self.itemName = itemName
        self.orderCount = orderCount
        self.latestUnitPrice = latestUnitPrice
    }

    public var id: String { itemName }
}

public struct ItemInflationCell: Hashable, Identifiable {
    public var itemName: String
    public var monthStart: Date
    public var avgUnitPrice: Decimal

    public init(itemName: String, monthStart: Date, avgUnitPrice: Decimal) {
        self.itemName = itemName
        self.monthStart = monthStart
        self.avgUnitPrice = avgUnitPrice
    }

    public var id: String { "\(itemName)-\(monthStart.timeIntervalSince1970)" }
}

public enum PaymentConfirmationState: String, Codable {
    case pending
    case confirmed
    case needsReview
}

public enum AccountKind: String, Codable, CaseIterable, Identifiable {
    case bank
    case wallet
    case mutualFund
    case stocks
    case fixedDeposit
    case other

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .bank: return "Bank"
        case .wallet: return "Wallet"
        case .mutualFund: return "Mutual Fund"
        case .stocks: return "Stocks"
        case .fixedDeposit: return "Fixed Deposit"
        case .other: return "Other"
        }
    }
}

public struct AssetAccount: Codable, Hashable, Identifiable {
    public var id: UUID
    public var name: String
    public var kind: AccountKind
    public var balance: Decimal
    public var updatedAt: Date

    public init(id: UUID = UUID(), name: String, kind: AccountKind, balance: Decimal, updatedAt: Date = Date()) {
        self.id = id
        self.name = name
        self.kind = kind
        self.balance = balance
        self.updatedAt = updatedAt
    }
}

public enum LiabilityKind: String, Codable, CaseIterable, Identifiable {
    case creditCard
    case homeLoan
    case personalLoan
    case carLoan
    case educationLoan
    case other

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .creditCard: return "Credit Card"
        case .homeLoan: return "Home Loan"
        case .personalLoan: return "Personal Loan"
        case .carLoan: return "Car Loan"
        case .educationLoan: return "Education Loan"
        case .other: return "Other"
        }
    }
}

public struct LiabilityAccount: Codable, Hashable, Identifiable {
    public var id: UUID
    public var name: String
    public var kind: LiabilityKind
    public var outstanding: Decimal
    public var emiAmount: Decimal
    public var emiDayOfMonth: Int
    public var annualInterestRate: Decimal
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        kind: LiabilityKind,
        outstanding: Decimal,
        emiAmount: Decimal,
        emiDayOfMonth: Int,
        annualInterestRate: Decimal,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.outstanding = outstanding
        self.emiAmount = emiAmount
        self.emiDayOfMonth = emiDayOfMonth
        self.annualInterestRate = annualInterestRate
        self.updatedAt = updatedAt
    }

    public var monthlyInterestBurden: Decimal {
        guard outstanding > 0, annualInterestRate > 0 else { return 0 }
        return (outstanding * annualInterestRate) / Decimal(1200)
    }
}

public struct NetWorthSnapshot: Codable, Hashable, Identifiable {
    public var id: UUID
    public var date: Date
    public var assetsTotal: Decimal
    public var liabilitiesTotal: Decimal

    public init(id: UUID = UUID(), date: Date, assetsTotal: Decimal, liabilitiesTotal: Decimal) {
        self.id = id
        self.date = date
        self.assetsTotal = assetsTotal
        self.liabilitiesTotal = liabilitiesTotal
    }

    public var netWorth: Decimal { assetsTotal - liabilitiesTotal }
}

public struct CashflowForecast: Hashable {
    public var windowDays: Int
    public var expectedOutflow: Decimal
    public var expectedRecurringOutflow: Decimal
    public var emiOutflow: Decimal

    public init(windowDays: Int, expectedOutflow: Decimal, expectedRecurringOutflow: Decimal, emiOutflow: Decimal) {
        self.windowDays = windowDays
        self.expectedOutflow = expectedOutflow
        self.expectedRecurringOutflow = expectedRecurringOutflow
        self.emiOutflow = emiOutflow
    }

    public var totalProjected: Decimal {
        expectedOutflow + expectedRecurringOutflow + emiOutflow
    }
}

public enum HoldingKind: String, Codable, CaseIterable, Identifiable {
    case mutualFund
    case stock
    case etf
    case bond
    case other

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .mutualFund: return "Mutual Fund"
        case .stock: return "Stock"
        case .etf: return "ETF"
        case .bond: return "Bond"
        case .other: return "Other"
        }
    }
}

public struct PortfolioHolding: Codable, Hashable, Identifiable {
    public var id: UUID
    public var name: String
    public var kind: HoldingKind
    public var folio: String?
    public var units: Decimal
    public var avgCost: Decimal
    public var currentPrice: Decimal
    public var purchaseDate: Date
    public var sector: String?

    public init(
        id: UUID = UUID(),
        name: String,
        kind: HoldingKind,
        folio: String? = nil,
        units: Decimal,
        avgCost: Decimal,
        currentPrice: Decimal,
        purchaseDate: Date,
        sector: String? = nil
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.folio = folio
        self.units = units
        self.avgCost = avgCost
        self.currentPrice = currentPrice
        self.purchaseDate = purchaseDate
        self.sector = sector
    }

    public var invested: Decimal { units * avgCost }
    public var currentValue: Decimal { units * currentPrice }
    public var pnl: Decimal { currentValue - invested }
    public var pnlPercent: Double {
        let inv = NSDecimalNumber(decimal: invested).doubleValue
        guard inv > 0 else { return 0 }
        let pnlD = NSDecimalNumber(decimal: pnl).doubleValue
        return (pnlD / inv) * 100
    }

    public var holdingDays: Int {
        Calendar.current.dateComponents([.day], from: purchaseDate, to: Date()).day ?? 0
    }

    public var isLongTerm: Bool {
        let threshold = kind == .mutualFund ? 1095 : 365 // 36mo equity MF debt would differ; simplified
        return holdingDays >= threshold
    }
}

public struct PortfolioMetrics: Hashable {
    public var totalInvested: Decimal
    public var currentValue: Decimal
    public var absoluteReturn: Decimal
    public var xirr: Double
    public var cagr: Double
    public var drawdown: Double
    public var concentrationRiskTopHolding: Double
    public var allocationByKind: [HoldingKind: Decimal]
    public var allocationBySector: [String: Decimal]

    public init(
        totalInvested: Decimal,
        currentValue: Decimal,
        absoluteReturn: Decimal,
        xirr: Double,
        cagr: Double,
        drawdown: Double,
        concentrationRiskTopHolding: Double,
        allocationByKind: [HoldingKind: Decimal],
        allocationBySector: [String: Decimal]
    ) {
        self.totalInvested = totalInvested
        self.currentValue = currentValue
        self.absoluteReturn = absoluteReturn
        self.xirr = xirr
        self.cagr = cagr
        self.drawdown = drawdown
        self.concentrationRiskTopHolding = concentrationRiskTopHolding
        self.allocationByKind = allocationByKind
        self.allocationBySector = allocationBySector
    }

    public var returnPercent: Double {
        let inv = NSDecimalNumber(decimal: totalInvested).doubleValue
        guard inv > 0 else { return 0 }
        let ret = NSDecimalNumber(decimal: absoluteReturn).doubleValue
        return (ret / inv) * 100
    }
}

public struct TaxPreview: Hashable {
    public var stcg: Decimal
    public var ltcg: Decimal
    public var harvestingOpportunities: [String]

    public init(stcg: Decimal, ltcg: Decimal, harvestingOpportunities: [String]) {
        self.stcg = stcg
        self.ltcg = ltcg
        self.harvestingOpportunities = harvestingOpportunities
    }
}

public struct BillReminder: Codable, Hashable, Identifiable {
    public var id: UUID
    public var name: String
    public var amount: Decimal
    public var dueDate: Date
    public var recurringDays: Int
    public var lastPaidAt: Date?

    public init(id: UUID = UUID(), name: String, amount: Decimal, dueDate: Date, recurringDays: Int = 30, lastPaidAt: Date? = nil) {
        self.id = id
        self.name = name
        self.amount = amount
        self.dueDate = dueDate
        self.recurringDays = recurringDays
        self.lastPaidAt = lastPaidAt
    }

    public var isOverdue: Bool { dueDate < Date() }
    public var daysUntilDue: Int {
        Calendar.current.dateComponents([.day], from: Date(), to: dueDate).day ?? 0
    }
}

public struct AIActionItem: Hashable, Identifiable {
    public var id: String
    public var title: String
    public var rationale: String
    public var impactValue: Decimal
    public var category: String

    public init(id: String = UUID().uuidString, title: String, rationale: String, impactValue: Decimal, category: String) {
        self.id = id
        self.title = title
        self.rationale = rationale
        self.impactValue = impactValue
        self.category = category
    }
}

public struct AnomalyAlert: Hashable, Identifiable {
    public var id: String { "\(merchant)-\(date.timeIntervalSince1970)" }
    public var merchant: String
    public var amount: Decimal
    public var date: Date
    public var reason: String
    public var riskScore: Double

    public init(merchant: String, amount: Decimal, date: Date, reason: String, riskScore: Double) {
        self.merchant = merchant
        self.amount = amount
        self.date = date
        self.reason = reason
        self.riskScore = riskScore
    }
}

public struct MonthlyJournal: Hashable {
    public var monthLabel: String
    public var summary: String
    public var wins: [String]
    public var concerns: [String]

    public init(monthLabel: String, summary: String, wins: [String], concerns: [String]) {
        self.monthLabel = monthLabel
        self.summary = summary
        self.wins = wins
        self.concerns = concerns
    }
}

public struct ConsentRecord: Codable, Hashable, Identifiable {
    public var id: UUID
    public var provider: String
    public var scopes: [String]
    public var grantedAt: Date
    public var revokedAt: Date?

    public init(id: UUID = UUID(), provider: String, scopes: [String], grantedAt: Date, revokedAt: Date? = nil) {
        self.id = id
        self.provider = provider
        self.scopes = scopes
        self.grantedAt = grantedAt
        self.revokedAt = revokedAt
    }

    public var isActive: Bool { revokedAt == nil }
}

public struct AuditEvent: Codable, Hashable, Identifiable {
    public var id: UUID
    public var timestamp: Date
    public var action: String
    public var details: String

    public init(id: UUID = UUID(), timestamp: Date = Date(), action: String, details: String) {
        self.id = id
        self.timestamp = timestamp
        self.action = action
        self.details = details
    }
}

public struct PendingPaymentMeta: Codable, Hashable {
    public var createdAt: Date
    public var upiRef: String?
    public var payeeAddress: String?
    public var state: PaymentConfirmationState
    public var matchedTransactionID: UUID?

    public init(
        createdAt: Date,
        upiRef: String? = nil,
        payeeAddress: String? = nil,
        state: PaymentConfirmationState = .pending,
        matchedTransactionID: UUID? = nil
    ) {
        self.createdAt = createdAt
        self.upiRef = upiRef
        self.payeeAddress = payeeAddress
        self.state = state
        self.matchedTransactionID = matchedTransactionID
    }
}

public struct PendingPaymentQueueItem: Identifiable {
    public var transaction: SpendTransaction
    public var meta: PendingPaymentMeta
    public var riskScore: Double

    public init(transaction: SpendTransaction, meta: PendingPaymentMeta, riskScore: Double) {
        self.transaction = transaction
        self.meta = meta
        self.riskScore = riskScore
    }

    public var id: UUID { transaction.id }
}

public enum CategoryConfidence: String, Codable {
    case high    // learned rule or strong keyword match
    case medium  // heuristic keyword list
    case low     // no match — needs user review
}


/// A comparable, dated purchase. Measured quantities are normalized to kg/L/pc.
public struct ProductPurchase: Hashable, Identifiable {
    public var id: UUID
    public var transactionID: UUID
    public var merchant: String
    public var date: Date
    public var price: Decimal
}

public struct ProductHistory: Hashable, Identifiable {
    public var id: String
    public var name: String
    public var unit: String
    public var purchases: [ProductPurchase]
}


/// Immutable extraction evidence; reviewed expense values remain authoritative.
public struct ReceiptEvidence: Codable, Hashable {
    public var adapter: String
    public var invoiceNumber: String?
    public var subtotal: Decimal?
    public var fees: Decimal?
    public var discount: Decimal?
    public var tax: Decimal?
    public var warnings: [String]
}


public struct SubcategorySpend: Identifiable, Hashable {
    public var category: SpendCategory
    public var subcategory: String
    public var amount: Decimal
    public var id: String { category.rawValue + "|" + subcategory }
}
