import Foundation

public struct MarketIndicator: Identifiable, Equatable {
    public let id: String
    public let name: String
    public let emoji: String
    public let shortDescription: String
    public let detailDescription: String
    public let bullishCondition: String
    public let bearishCondition: String
    public let sourceURL: String
    public let yahooSymbol: String?
    public let unit: String
    public let isFearGreed: Bool

    public var currentValue: Double?
    public var changePercent: Double?
    public var isLoading: Bool = false
    public var error: String?
    public var lastUpdated: Date?

    public var signal: MarketSignal {
        if isLoading { return .loading }
        if error != nil { return .error }
        guard let value = currentValue else { return .neutral }
        return computeSignal(value: value)
    }

    private func computeSignal(value: Double) -> MarketSignal {
        switch id {
        case "vix":
            if value < 15 { return .bullish }
            if value > 25 { return .bearish }
            return .neutral
        case "fear_greed":
            if value <= 30 { return .bullish }
            if value >= 70 { return .bearish }
            return .neutral
        case "sp500", "nifty":
            guard let chg = changePercent else { return .neutral }
            if chg > 0.3 { return .bullish }
            if chg < -0.3 { return .bearish }
            return .neutral
        case "in_bond":
            guard let chg = changePercent else { return .neutral }
            if chg < -1.0 { return .bullish }
            if chg > 1.0 { return .bearish }
            return .neutral
        default:
            return .neutral
        }
    }

    public var formattedValue: String {
        guard let value = currentValue else { return "-" }
        switch unit {
        case "%":
            return String(format: "%.2f%%", value)
        case "/100":
            return String(format: "%.0f", value)
        default:
            return value >= 1_000 ? String(format: "%.0f", value) : String(format: "%.2f", value)
        }
    }

    public var formattedChange: String {
        guard let changePercent else { return "" }
        return (changePercent >= 0 ? "+" : "") + String(format: "%.2f%%", changePercent)
    }

    public var isPositiveChange: Bool { (changePercent ?? 0) >= 0 }
}

public enum MarketSignal: String, Equatable {
    case bullish
    case neutral
    case bearish
    case loading
    case error

    public var label: String {
        switch self {
        case .bullish: return "Bullish"
        case .neutral: return "Neutral"
        case .bearish: return "Bearish"
        case .loading: return "Loading"
        case .error: return "Error"
        }
    }

    public var systemImage: String {
        switch self {
        case .bullish: return "arrow.up.circle.fill"
        case .neutral: return "minus.circle.fill"
        case .bearish: return "arrow.down.circle.fill"
        case .loading: return "clock.circle"
        case .error: return "exclamationmark.circle"
        }
    }
}

public struct YahooFinanceResponse: Codable {
    let chart: YahooChart
}

public struct YahooChart: Codable {
    let result: [YahooChartResult]?
}

public struct YahooChartResult: Codable {
    let meta: YahooMeta
}

public struct YahooMeta: Codable {
    let regularMarketPrice: Double?
    let regularMarketChangePercent: Double?
}

struct IndicatorUpdate {
    let id: String
    var value: Double?
    var changePercent: Double?
    var error: String?
}

