import Combine
import Foundation

@MainActor
final class MarketDataService: ObservableObject {
    @Published private(set) var indicators: [MarketIndicator] = MarketDataService.makeDefaultIndicators()
    @Published private(set) var isRefreshing = false
    @Published private(set) var lastRefreshed: Date?

    func refreshAll() async {
        isRefreshing = true

        for index in indicators.indices where indicators[index].yahooSymbol != nil || indicators[index].isFearGreed {
            indicators[index].isLoading = true
            indicators[index].error = nil
        }

        await withTaskGroup(of: IndicatorUpdate.self) { group in
            for indicator in indicators {
                if let symbol = indicator.yahooSymbol {
                    let id = indicator.id
                    group.addTask { await Self.fetchYahoo(id: id, symbol: symbol) }
                } else if indicator.isFearGreed {
                    group.addTask { await Self.fetchFearGreed() }
                }
            }

            for await update in group {
                guard let index = indicators.firstIndex(where: { $0.id == update.id }) else { continue }
                indicators[index].currentValue = update.value
                indicators[index].changePercent = update.changePercent
                indicators[index].error = update.error
                indicators[index].isLoading = false
                if update.error == nil {
                    indicators[index].lastUpdated = Date()
                }
            }
        }

        isRefreshing = false
        lastRefreshed = Date()
    }

    private static func fetchYahoo(id: String, symbol: String) async -> IndicatorUpdate {
        let encoded = symbol.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? symbol
        let path = "https://query1.finance.yahoo.com/v8/finance/chart/\(encoded)?interval=1d&range=1d"
        guard let url = URL(string: path) else { return IndicatorUpdate(id: id, error: "Bad URL") }

        do {
            var request = URLRequest(url: url)
            request.timeoutInterval = 12
            request.setValue(
                "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15",
                forHTTPHeaderField: "User-Agent"
            )
            let (data, _) = try await URLSession.shared.data(for: request)
            let decoded = try JSONDecoder().decode(YahooFinanceResponse.self, from: data)
            guard let meta = decoded.chart.result?.first?.meta else {
                return IndicatorUpdate(id: id, error: "No data")
            }
            return IndicatorUpdate(id: id, value: meta.regularMarketPrice, changePercent: meta.regularMarketChangePercent)
        } catch {
            return IndicatorUpdate(id: id, error: "Load failed")
        }
    }

    private static func fetchFearGreed() async -> IndicatorUpdate {
        guard let url = URL(string: "https://production.dataviz.cnn.io/index/fearandgreed/graphdata") else {
            return IndicatorUpdate(id: "fear_greed", error: "Bad URL")
        }

        do {
            var request = URLRequest(url: url)
            request.timeoutInterval = 12
            request.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
            request.setValue("https://edition.cnn.com", forHTTPHeaderField: "Referer")
            request.setValue("https://edition.cnn.com", forHTTPHeaderField: "Origin")

            let (data, _) = try await URLSession.shared.data(for: request)
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let node = json["fear_and_greed"] as? [String: Any],
               let score = node["score"] as? Double {
                return IndicatorUpdate(id: "fear_greed", value: score)
            }
            return IndicatorUpdate(id: "fear_greed", error: "Parse error")
        } catch {
            return IndicatorUpdate(id: "fear_greed", error: "Load failed")
        }
    }

    static func makeDefaultIndicators() -> [MarketIndicator] {
        [
            MarketIndicator(
                id: "nifty",
                name: "Nifty 50",
                emoji: "📈",
                shortDescription: "India benchmark index",
                detailDescription: "Top 50 NSE companies by free-float market cap.",
                bullishCondition: "Rising index supports broad risk-on sentiment.",
                bearishCondition: "Falling index often reflects risk-off or earnings pressure.",
                sourceURL: "https://www.nseindia.com",
                yahooSymbol: "^NSEI",
                unit: "pts",
                isFearGreed: false
            ),
            MarketIndicator(
                id: "vix",
                name: "India VIX",
                emoji: "🌀",
                shortDescription: "India volatility gauge",
                detailDescription: "Expected Nifty volatility over the next 30 days.",
                bullishCondition: "Lower VIX suggests calmer market conditions.",
                bearishCondition: "Higher VIX signals elevated fear and wider swings.",
                sourceURL: "https://www.nseindia.com",
                yahooSymbol: "^INDIAVIX",
                unit: "",
                isFearGreed: false
            ),
            MarketIndicator(
                id: "sp500",
                name: "S&P 500",
                emoji: "🇺🇸",
                shortDescription: "US benchmark index",
                detailDescription: "A key driver of global risk appetite and FII flows.",
                bullishCondition: "US strength can lift risk appetite in India.",
                bearishCondition: "US weakness can pressure EM equities.",
                sourceURL: "https://www.google.com/finance/quote/.INX:INDEXSP",
                yahooSymbol: "^GSPC",
                unit: "pts",
                isFearGreed: false
            ),
            MarketIndicator(
                id: "in_bond",
                name: "India 10Y Bond",
                emoji: "🏛️",
                shortDescription: "10Y government bond yield",
                detailDescription: "India risk-free rate proxy for valuation discounting.",
                bullishCondition: "Falling yields often help equity valuations.",
                bearishCondition: "Rising yields can pressure valuations and credit demand.",
                sourceURL: "https://tradingeconomics.com/india/government-bond-yield",
                yahooSymbol: "IN10YT=RR",
                unit: "%",
                isFearGreed: false
            ),
            MarketIndicator(
                id: "fear_greed",
                name: "CNN Fear & Greed",
                emoji: "😨",
                shortDescription: "US sentiment score 0 to 100",
                detailDescription: "Composite sentiment score built from multiple market signals.",
                bullishCondition: "Extreme fear can be a contrarian buy setup.",
                bearishCondition: "Extreme greed can warn of overheating.",
                sourceURL: "https://edition.cnn.com/markets/fear-and-greed",
                yahooSymbol: nil,
                unit: "/100",
                isFearGreed: true
            ),
            MarketIndicator(
                id: "bdi",
                name: "Baltic Dry Index",
                emoji: "🚢",
                shortDescription: "Global shipping demand gauge",
                detailDescription: "Tracks dry bulk shipping rates across major routes.",
                bullishCondition: "Rising BDI can support cyclicals and commodity demand.",
                bearishCondition: "Falling BDI can hint at slowing global trade.",
                sourceURL: "https://tradingeconomics.com/commodity/baltic",
                yahooSymbol: nil,
                unit: "pts",
                isFearGreed: false
            ),
            MarketIndicator(
                id: "india_cpi",
                name: "India CPI",
                emoji: "🛒",
                shortDescription: "Consumer inflation",
                detailDescription: "Retail inflation trend used by RBI policy decisions.",
                bullishCondition: "Cooling CPI can open room for rate cuts.",
                bearishCondition: "High CPI can keep policy tighter for longer.",
                sourceURL: "https://tradingeconomics.com/india/consumer-price-index-cpi",
                yahooSymbol: nil,
                unit: "%",
                isFearGreed: false
            ),
            MarketIndicator(
                id: "repo_rate",
                name: "RBI Repo Rate",
                emoji: "🏦",
                shortDescription: "India policy rate",
                detailDescription: "Benchmark rate set by RBI's MPC.",
                bullishCondition: "Rate cuts can support growth and valuations.",
                bearishCondition: "Rate hikes can slow demand and credit growth.",
                sourceURL: "https://tradingeconomics.com/india/interest-rate",
                yahooSymbol: nil,
                unit: "%",
                isFearGreed: false
            ),
            MarketIndicator(
                id: "nse_insider",
                name: "NSE Insider Trading",
                emoji: "👁️",
                shortDescription: "Promoter/director trade filings",
                detailDescription: "SEBI-mandated insider trade disclosures published by NSE.",
                bullishCondition: "Clustered insider buying can be a confidence signal.",
                bearishCondition: "Sustained insider selling can be a caution signal.",
                sourceURL: "https://www.nseindia.com/companies-listing/corporate-filings-insider-trading",
                yahooSymbol: nil,
                unit: "",
                isFearGreed: false
            )
        ]
    }
}

