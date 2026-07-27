import Foundation

/// Portfolio analytics: XIRR, CAGR, drawdown, allocation, tax preview.
public struct PortfolioAnalyzer {
    public init() {}

    public func metrics(for holdings: [PortfolioHolding]) -> PortfolioMetrics {
        let invested = holdings.reduce(Decimal.zero) { $0 + $1.invested }
        let current = holdings.reduce(Decimal.zero) { $0 + $1.currentValue }
        let absReturn = current - invested

        let xirrValue = xirr(holdings: holdings)
        let cagrValue = cagr(holdings: holdings)
        let drawdownValue = drawdown(holdings: holdings)

        let topConcentration: Double = {
            let totalDouble = NSDecimalNumber(decimal: current).doubleValue
            guard totalDouble > 0,
                  let top = holdings.map({ NSDecimalNumber(decimal: $0.currentValue).doubleValue }).max()
            else { return 0 }
            return (top / totalDouble) * 100
        }()

        var allocationByKind: [HoldingKind: Decimal] = [:]
        for holding in holdings {
            allocationByKind[holding.kind, default: .zero] += holding.currentValue
        }

        var allocationBySector: [String: Decimal] = [:]
        for holding in holdings {
            let sector = holding.sector ?? "Unknown"
            allocationBySector[sector, default: .zero] += holding.currentValue
        }

        return PortfolioMetrics(
            totalInvested: invested,
            currentValue: current,
            absoluteReturn: absReturn,
            xirr: xirrValue,
            cagr: cagrValue,
            drawdown: drawdownValue,
            concentrationRiskTopHolding: topConcentration,
            allocationByKind: allocationByKind,
            allocationBySector: allocationBySector
        )
    }

    public func taxPreview(holdings: [PortfolioHolding]) -> TaxPreview {
        var stcg: Decimal = 0
        var ltcg: Decimal = 0
        var harvestSuggestions: [String] = []

        for holding in holdings {
            let gain = holding.pnl
            if holding.isLongTerm {
                ltcg += gain
            } else {
                stcg += gain
            }

            if holding.pnl < 0 && holding.pnlPercent <= -10 {
                harvestSuggestions.append("\(holding.name): \(formatPercent(holding.pnlPercent)) loss — consider harvesting")
            }
        }

        return TaxPreview(
            stcg: stcg,
            ltcg: ltcg,
            harvestingOpportunities: harvestSuggestions
        )
    }

    public func rebalanceAlerts(
        for holdings: [PortfolioHolding],
        targetAllocation: [HoldingKind: Double],
        bandPercent: Double = 5
    ) -> [String] {
        let metrics = metrics(for: holdings)
        let totalDouble = NSDecimalNumber(decimal: metrics.currentValue).doubleValue
        guard totalDouble > 0 else { return [] }

        var alerts: [String] = []
        for (kind, target) in targetAllocation {
            let actualValue = NSDecimalNumber(decimal: metrics.allocationByKind[kind, default: .zero]).doubleValue
            let actualPercent = (actualValue / totalDouble) * 100
            let delta = actualPercent - target
            if abs(delta) > bandPercent {
                let direction = delta > 0 ? "overweight" : "underweight"
                alerts.append("\(kind.title) is \(direction) by \(String(format: "%.1f", abs(delta)))%")
            }
        }
        return alerts
    }

    // MARK: - XIRR

    public func xirr(holdings: [PortfolioHolding]) -> Double {
        var cashflows: [(date: Date, amount: Double)] = []
        for holding in holdings {
            let invested = NSDecimalNumber(decimal: holding.invested).doubleValue
            cashflows.append((holding.purchaseDate, -invested))
        }
        let totalCurrent = holdings.reduce(0.0) { $0 + NSDecimalNumber(decimal: $1.currentValue).doubleValue }
        cashflows.append((Date(), totalCurrent))

        return computeXIRR(cashflows: cashflows) ?? 0
    }

    private func computeXIRR(cashflows: [(date: Date, amount: Double)]) -> Double? {
        guard cashflows.count >= 2,
              let firstDate = cashflows.first?.date else { return nil }

        var rate = 0.1
        for _ in 0 ..< 80 {
            var npv = 0.0
            var derivative = 0.0
            for cf in cashflows {
                let years = cf.date.timeIntervalSince(firstDate) / (365.25 * 86_400)
                let denom = pow(1 + rate, years)
                guard denom != 0 else { continue }
                npv += cf.amount / denom
                derivative += -years * cf.amount / pow(1 + rate, years + 1)
            }
            guard abs(derivative) > 1e-12 else { break }
            let newRate = rate - npv / derivative
            if !newRate.isFinite { return nil }
            if abs(newRate - rate) < 1e-6 {
                return newRate * 100
            }
            rate = newRate
        }
        return rate * 100
    }

    // MARK: - CAGR

    public func cagr(holdings: [PortfolioHolding]) -> Double {
        let invested = holdings.reduce(0.0) { $0 + NSDecimalNumber(decimal: $1.invested).doubleValue }
        let current = holdings.reduce(0.0) { $0 + NSDecimalNumber(decimal: $1.currentValue).doubleValue }
        guard invested > 0 else { return 0 }

        guard let earliest = holdings.map(\.purchaseDate).min() else { return 0 }
        let years = max(0.01, Date().timeIntervalSince(earliest) / (365.25 * 86_400))
        let ratio = current / invested
        return (pow(ratio, 1.0 / years) - 1) * 100
    }

    // MARK: - Drawdown

    public func drawdown(holdings: [PortfolioHolding]) -> Double {
        let invested = holdings.reduce(0.0) { $0 + NSDecimalNumber(decimal: $1.invested).doubleValue }
        let current = holdings.reduce(0.0) { $0 + NSDecimalNumber(decimal: $1.currentValue).doubleValue }
        guard invested > 0 else { return 0 }
        return min(0, ((current - invested) / invested) * 100)
    }

    private func formatPercent(_ value: Double) -> String {
        String(format: "%.1f%%", value)
    }
}

