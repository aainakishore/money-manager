import Foundation

public enum BrokerProvider: String, Codable, CaseIterable, Identifiable {
    case kite
    case groww
    case indmoney

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .kite: return "Zerodha Kite"
        case .groww: return "Groww"
        case .indmoney: return "INDmoney"
        }
    }

    public var scopes: [String] {
        switch self {
        case .kite: return ["read_holdings", "read_positions", "read_pnl"]
        case .groww: return ["read_holdings", "read_mf"]
        case .indmoney: return ["read_holdings", "read_networth"]
        }
    }
}

public struct BrokerHoldingDTO {
    public var name: String
    public var symbol: String
    public var units: Decimal
    public var avgCost: Decimal
    public var lastPrice: Decimal
    public var kind: HoldingKind
    public var sector: String?
}

/// Stub broker connector protocol — designed to be drop-in for live API once credentials exist.
public protocol BrokerConnector {
    var provider: BrokerProvider { get }
    func fetchHoldings() async throws -> [BrokerHoldingDTO]
}

public struct MockBrokerConnector: BrokerConnector {
    public let provider: BrokerProvider

    public init(provider: BrokerProvider) {
        self.provider = provider
    }

    public func fetchHoldings() async throws -> [BrokerHoldingDTO] {
        // Mock data so the UI can validate end-to-end while live APIs are pending.
        switch provider {
        case .kite:
            return [
                BrokerHoldingDTO(name: "INFY", symbol: "INFY", units: 10, avgCost: 1400, lastPrice: 1650, kind: .stock, sector: "IT"),
                BrokerHoldingDTO(name: "HDFCBANK", symbol: "HDFCBANK", units: 5, avgCost: 1500, lastPrice: 1620, kind: .stock, sector: "Banking")
            ]
        case .groww:
            return [
                BrokerHoldingDTO(name: "Parag Parikh Flexi Cap", symbol: "PPFAS", units: 250, avgCost: 60, lastPrice: 75, kind: .mutualFund, sector: "Equity"),
                BrokerHoldingDTO(name: "Mirae Asset Large Cap", symbol: "MALC", units: 300, avgCost: 80, lastPrice: 88, kind: .mutualFund, sector: "Equity")
            ]
        case .indmoney:
            return [
                BrokerHoldingDTO(name: "AAPL", symbol: "AAPL", units: 1, avgCost: 12000, lastPrice: 16500, kind: .stock, sector: "US Tech")
            ]
        }
    }
}

public struct BrokerConnectorRegistry {
    public init() {}

    public func connector(for provider: BrokerProvider) -> BrokerConnector {
        // Production must never silently substitute demo holdings.
        UnavailableBrokerConnector(provider: provider)
    }
}


private struct UnavailableBrokerConnector: BrokerConnector {
    let provider: BrokerProvider
    func fetchHoldings() async throws -> [BrokerHoldingDTO] {
        throw BrokerConnectionError.notConfigured
    }
}

private enum BrokerConnectionError: LocalizedError {
    case notConfigured
    var errorDescription: String? { "Live broker integration is not configured. Use manual or CAS import." }
}
