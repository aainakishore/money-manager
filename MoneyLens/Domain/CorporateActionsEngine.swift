import Foundation

public enum CorporateActionKind: String, Codable, CaseIterable, Identifiable {
    case split
    case bonus
    case dividend
    case merger

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .split: return "Split"
        case .bonus: return "Bonus"
        case .dividend: return "Dividend"
        case .merger: return "Merger"
        }
    }
}

public struct CorporateAction: Codable, Hashable, Identifiable {
    public var id: UUID
    public var holdingName: String
    public var kind: CorporateActionKind
    public var ratioNumerator: Decimal
    public var ratioDenominator: Decimal
    public var perUnitCashAmount: Decimal
    public var effectiveDate: Date
    public var note: String?

    public init(
        id: UUID = UUID(),
        holdingName: String,
        kind: CorporateActionKind,
        ratioNumerator: Decimal = 1,
        ratioDenominator: Decimal = 1,
        perUnitCashAmount: Decimal = 0,
        effectiveDate: Date,
        note: String? = nil
    ) {
        self.id = id
        self.holdingName = holdingName
        self.kind = kind
        self.ratioNumerator = ratioNumerator
        self.ratioDenominator = ratioDenominator
        self.perUnitCashAmount = perUnitCashAmount
        self.effectiveDate = effectiveDate
        self.note = note
    }
}

public struct CorporateActionsEngine {
    public init() {}

    /// Apply a corporate action to matching holdings and return updated list.
    public func apply(action: CorporateAction, to holdings: [PortfolioHolding]) -> [PortfolioHolding] {
        holdings.map { holding in
            guard holding.name.caseInsensitiveCompare(action.holdingName) == .orderedSame else {
                return holding
            }
            var updated = holding

            switch action.kind {
            case .split:
                guard action.ratioNumerator > 0, action.ratioDenominator > 0 else { return holding }
                updated.units = (holding.units * action.ratioNumerator) / action.ratioDenominator
                updated.avgCost = (holding.avgCost * action.ratioDenominator) / action.ratioNumerator
                updated.currentPrice = (holding.currentPrice * action.ratioDenominator) / action.ratioNumerator

            case .bonus:
                guard action.ratioNumerator > 0, action.ratioDenominator > 0 else { return holding }
                let extraUnits = (holding.units * action.ratioNumerator) / action.ratioDenominator
                let totalInvested = holding.units * holding.avgCost
                updated.units = holding.units + extraUnits
                if updated.units > 0 {
                    updated.avgCost = totalInvested / updated.units
                }

            case .dividend:
                // Dividend has no impact on units/cost; tracked as note.
                updated = holding

            case .merger:
                // Simplified: treat merger like a 1:1 swap; rename and keep totals.
                updated.name = action.note ?? holding.name
            }

            return updated
        }
    }

    /// Approximate dividend payout for portfolio context.
    public func dividendPayout(action: CorporateAction, holdings: [PortfolioHolding]) -> Decimal {
        guard action.kind == .dividend else { return 0 }
        let totalUnits = holdings
            .filter { $0.name.caseInsensitiveCompare(action.holdingName) == .orderedSame }
            .reduce(Decimal.zero) { $0 + $1.units }
        return totalUnits * action.perUnitCashAmount
    }
}

