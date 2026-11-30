import Foundation

public struct MarketPoint: Codable, Equatable, Identifiable, Sendable {
    public let date: Date
    public let value: Double
    public var id: Date { date }
}
public struct MarketObservation: Codable, Equatable, Sendable {
    public let value: Double
    public let asOf: Date?
    public let fetchedAt: Date
    public let previousValue: Double?
    public let history: [MarketPoint]
    public var changePercent: Double? {
        guard let previousValue, previousValue != 0 else { return nil }
        let result = (value - previousValue) / abs(previousValue) * 100
        return result.isFinite ? result : nil
    }
    public var changePoints: Double? { previousValue.map { value - $0 } }
    public var percentile: Double? {
        guard history.count >= 20 else { return nil }
        return Double(history.filter { $0.value <= value }.count) / Double(history.count) * 100
    }
    public func window(days: Int) -> [MarketPoint] {
        guard let anchor = asOf ?? history.last?.date else { return [] }
        return history.filter { $0.date >= anchor.addingTimeInterval(-Double(days) * 86400) && $0.date <= anchor }
    }
}
public struct MarketIndicator: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let group: String
    public let yahooSymbol: String?
    public let unit: String
    public let sourceURL: String
    public let shortDescription: String
    public let detailDescription: String
    public let mechanism: String
    public let rising: String
    public let falling: String
    public let caveat: String
    public let crossCheck: String
    public var observation: MarketObservation?
    public var isLoading = false
    public var error: String?
    public var isFearGreed: Bool { id == "fear_greed" }
    public var hasFeed: Bool { yahooSymbol != nil || isFearGreed }
    public var isYield: Bool { id == "in_bond" || id == "us_bond" }
    public var provider: String { isFearGreed ? "CNN (unofficial endpoint)" : yahooSymbol != nil ? "Yahoo Finance (unofficial endpoint)" : "Reference only" }
    public var formattedValue: String { observation.map { format($0.value) } ?? "Unavailable" }
    public func format(_ value: Double) -> String {
        let number = value.formatted(.number.precision(.fractionLength(unit == "pts" || unit == "/100" ? 0 : 2)))
        return unit == "%" ? number + "%" : unit == "/100" ? number + "/100" : number + (unit.isEmpty ? "" : " " + unit)
    }
    public var formattedChange: String {
        guard let observation else { return "No prior reading" }
        if isYield, let delta = observation.changePoints { return String(format: "%+.1f bp", delta * 100) }
        if isFearGreed, let delta = observation.changePoints { return String(format: "%+.1f points", delta) }
        if let delta = observation.changePercent { return String(format: "%+.2f%%", delta) }
        return "No prior reading"
    }
    public var reading: String {
        guard let value = observation?.value else { return hasFeed ? "No quote" : "Reference only" }
        if id == "vix" || id == "us_vix" { return value < 15 ? "Lower implied volatility" : value > 25 ? "Elevated implied volatility" : "Intermediate volatility" }
        if isFearGreed { return value < 25 ? "Extreme fear" : value < 45 ? "Fear" : value <= 55 ? "Neutral sentiment" : value <= 75 ? "Greed" : "Extreme greed" }
        guard let delta = observation?.changePoints else { return "Level only" }
        if delta > 0 { return isYield ? "Yield rising" : id == "usd_inr" ? "Rupee weakening" : "Higher than prior reading" }
        if delta < 0 { return isYield ? "Yield falling" : id == "usd_inr" ? "Rupee strengthening" : "Lower than prior reading" }
        return "Unchanged"
    }
    public func freshness(now: Date = Date()) -> String {
        guard hasFeed else { return "Official source link only" }
        guard let observation else { return isLoading ? "Fetching" : "No data" }
        if error != nil { return "Cached · refresh failed" }
        guard let asOf = observation.asOf else { return "Quote time unknown" }
        if now.timeIntervalSince(asOf) > 96 * 3600 { return "Older observation" }
        return "Latest received · may be delayed"
    }
}
public enum MarketSignal: String, Equatable { case bullish, neutral, bearish, loading, error }
public enum MarketCatalog {
    public static let groups = ["India equities", "Risk & sentiment", "Global equities", "Rates & liquidity", "Currency & commodities", "Macro & flows"]
    public static var indicators: [MarketIndicator] {
        [
            MarketIndicator(id: "nifty", name: "Nifty 50", group: "India equities", yahooSymbol: "^NSEI", unit: "pts", sourceURL: "https://www.niftyindices.com/indices/equity/broad-based-indices/NIFTY-50", shortDescription: "Large-cap Indian equity prices", detailDescription: "Free-float weighted price index of 50 NSE companies; excludes dividends.", mechanism: "Earnings expectations, discount rates and investor flows affect constituent prices.", rising: "May reflect stronger earnings or lower risk premiums.", falling: "May reflect weak profits or higher risk premiums.", caveat: "Concentration can hide weakness in most stocks; price increases do not establish cheap valuations.", crossCheck: "Compare midcaps, Bank Nifty, VIX and earnings."),
            MarketIndicator(id: "bank", name: "Nifty Bank", group: "India equities", yahooSymbol: "^NSEBANK", unit: "pts", sourceURL: "https://www.niftyindices.com/", shortDescription: "Banking sector equity prices", detailDescription: "Free-float weighted basket of major Indian listed banks.", mechanism: "Loan growth, deposit costs, asset quality and margins drive profits.", rising: "Relative strength may reflect credit growth optimism.", falling: "Weakness may reflect funding costs or bad loans.", caveat: "Rate cuts can compress margins even as they support borrowers.", crossCheck: "Compare repo, India 10Y, credit growth and earnings."),
            MarketIndicator(id: "sensex", name: "Sensex", group: "India equities", yahooSymbol: "^BSESN", unit: "pts", sourceURL: "https://www.bseindia.com/", shortDescription: "30 large Indian stocks", detailDescription: "Free-float weighted BSE benchmark of 30 companies.", mechanism: "Earnings and risk premiums affect valuations.", rising: "Strength can indicate improving expectations.", falling: "Weakness may be concentrated in heavyweights.", caveat: "Nifty and Sensex overlap; they are not independent confirmations.", crossCheck: "Compare Nifty and market breadth."),
            MarketIndicator(id: "midcap", name: "Nifty Midcap 100", group: "India equities", yahooSymbol: "^CNXMIDCAP", unit: "pts", sourceURL: "https://www.niftyindices.com/", shortDescription: "Mid-sized Indian equities", detailDescription: "Price index of selected mid-cap NSE stocks.", mechanism: "Domestic growth, liquidity and valuations affect midcaps.", rising: "Outperformance can suggest broader risk appetite.", falling: "Underperformance can suggest valuation or liquidity pressure.", caveat: "Relative strength can be speculative; price return excludes dividends.", crossCheck: "Compare Nifty, volatility and earnings revisions."),
            MarketIndicator(id: "vix", name: "India VIX", group: "Risk & sentiment", yahooSymbol: "^INDIAVIX", unit: "%", sourceURL: "https://www.nseindia.com/static/products-services/indices-indiavix-index", shortDescription: "Implied Nifty volatility", detailDescription: "Annualised volatility implied by Nifty options for the next 30 calendar days.", mechanism: "Option premiums reflect demand for protection and uncertainty.", rising: "Wider expected swings, not necessarily a falling market.", falling: "Calmer expected conditions, not guaranteed gains.", caveat: "Volatility is directionless; high VIX can persist.", crossCheck: "Compare Nifty direction, events and realised volatility."),
            MarketIndicator(id: "us_vix", name: "CBOE VIX", group: "Risk & sentiment", yahooSymbol: "^VIX", unit: "%", sourceURL: "https://www.cboe.com/tradable_products/vix/", shortDescription: "US implied volatility", detailDescription: "Options-derived annualised 30-day S&P 500 volatility estimate.", mechanism: "US equity protection demand affects implied volatility.", rising: "Can coincide with global de-risking.", falling: "May reflect reduced uncertainty.", caveat: "US and Indian volatility differ; time zones matter.", crossCheck: "Compare India VIX, S&P 500 and dollar."),
            MarketIndicator(id: "fear_greed", name: "CNN Fear & Greed", group: "Risk & sentiment", yahooSymbol: nil, unit: "/100", sourceURL: "https://www.cnn.com/markets/fear-and-greed", shortDescription: "US market sentiment", detailDescription: "Composite US sentiment gauge built from seven market-behaviour indicators.", mechanism: "Momentum, risk demand and safe-haven demand affect the score.", rising: "Greed; momentum may persist at extremes.", falling: "Fear; drawdowns may continue at extremes.", caveat: "Contrarian interpretations are hypotheses, not timing rules; this is US sentiment.", crossCheck: "Compare US VIX and US/India equity indices."),
            MarketIndicator(id: "sp500", name: "S&P 500", group: "Global equities", yahooSymbol: "^GSPC", unit: "pts", sourceURL: "https://www.spglobal.com/spdji/en/indices/equity/sp-500/", shortDescription: "Large US companies", detailDescription: "Market-cap weighted benchmark of large US firms.", mechanism: "Earnings, rates and risk appetite influence global allocations.", rising: "May support global risk appetite.", falling: "May spill into emerging markets.", caveat: "Sector concentration and different sessions complicate comparisons.", crossCheck: "Compare Nasdaq, dollar, US yields and Indian foreign flows."),
            MarketIndicator(id: "nasdaq", name: "Nasdaq Composite", group: "Global equities", yahooSymbol: "^IXIC", unit: "pts", sourceURL: "https://www.nasdaq.com/", shortDescription: "US growth-heavy index", detailDescription: "Nasdaq-listed equities, heavily exposed to growth and technology.", mechanism: "Long-duration valuations respond to earnings and discount rates.", rising: "May support global growth-stock sentiment.", falling: "Can pressure technology valuations.", caveat: "Not a pure technology index; gains may be concentrated.", crossCheck: "Compare S&P 500, US yields and Indian IT earnings."),
            MarketIndicator(id: "in_bond", name: "India 10Y yield", group: "Rates & liquidity", yahooSymbol: "IN10YT=RR", unit: "%", sourceURL: "https://www.rbi.org.in/", shortDescription: "Long-term borrowing rate", detailDescription: "Indicative ten-year government bond yield feed; verify benchmark identity.", mechanism: "Inflation expectations, supply, policy and term premium drive yields.", rising: "May raise discount rates or reflect stronger growth.", falling: "May ease financing costs or signal weaker growth.", caveat: "Yield and bond price usually move opposite; provider may change benchmark.", crossCheck: "Compare CPI, repo, US yields and fiscal borrowing."),
            MarketIndicator(id: "us_bond", name: "US 10Y yield", group: "Rates & liquidity", yahooSymbol: "^TNX", unit: "%", sourceURL: "https://home.treasury.gov/resource-center/data-chart-center/interest-rates", shortDescription: "US Treasury yield", detailDescription: "Ten-year US Treasury yield proxy; verify provider units.", mechanism: "Expected short rates, inflation and term premium affect yield.", rising: "Can raise global discount rates and support dollar.", falling: "Can ease conditions or reflect recession concerns.", caveat: "Yields can rise with equities during growth regimes.", crossCheck: "Compare dollar, equities, India yields and Fed policy."),
            MarketIndicator(id: "usd_inr", name: "USD/INR", group: "Currency & commodities", yahooSymbol: "INR=X", unit: "₹/USD", sourceURL: "https://www.rbi.org.in/", shortDescription: "Rupees per US dollar", detailDescription: "Rupees required to buy one US dollar.", mechanism: "Trade, capital flows, relative rates and intervention affect FX.", rising: "Rupee depreciates; imported goods cost more all else equal.", falling: "Rupee appreciates; imports cost less all else equal.", caveat: "Exporters may benefit from depreciation; hedges matter.", crossCheck: "Compare Brent, DXY and FPI flows."),
            MarketIndicator(id: "dxy", name: "US Dollar Index", group: "Currency & commodities", yahooSymbol: "DX-Y.NYB", unit: "pts", sourceURL: "https://www.ice.com/", shortDescription: "Dollar against major currencies", detailDescription: "Dollar against six currencies, weighted heavily toward euro.", mechanism: "Relative rates, growth and demand for dollar liquidity affect index.", rising: "May pressure emerging currencies and dollar debt.", falling: "May ease external financing pressure.", caveat: "DXY excludes INR and is not a complete liquidity measure.", crossCheck: "Compare USD/INR, US yields and oil."),
            MarketIndicator(id: "brent", name: "Brent crude futures", group: "Currency & commodities", yahooSymbol: "BZ=F", unit: "USD/bbl", sourceURL: "https://www.eia.gov/", shortDescription: "Global oil benchmark proxy", detailDescription: "Front-contract Brent futures in dollars per barrel.", mechanism: "Supply disruptions, demand, inventory and futures structure matter.", rising: "May increase India's import costs and inflation pressure.", falling: "May ease import costs or indicate weak demand.", caveat: "Futures rolls and taxes mean this is not retail fuel price.", crossCheck: "Compare USD/INR, CPI and oil-sensitive sectors."),
            MarketIndicator(id: "gold", name: "Gold futures", group: "Currency & commodities", yahooSymbol: "GC=F", unit: "USD/oz", sourceURL: "https://www.gold.org/", shortDescription: "Global gold futures proxy", detailDescription: "Front-contract gold in dollars per troy ounce.", mechanism: "Real yields, dollar, central banks and uncertainty affect gold.", rising: "May reflect risk aversion or falling real yields.", falling: "May reflect higher real yields or dollar strength.", caveat: "Gold and equities can rise together; INR affects local prices.", crossCheck: "Compare real yields, DXY and USD/INR."),
            MarketIndicator(id: "copper", name: "Copper futures", group: "Currency & commodities", yahooSymbol: "HG=F", unit: "USD/lb", sourceURL: "https://www.cmegroup.com/", shortDescription: "Industrial metal proxy", detailDescription: "Front-contract copper futures in dollars per pound.", mechanism: "Construction, electrification, China demand and mine supply matter.", rising: "May reflect demand or supply scarcity.", falling: "May reflect soft demand or rising supply.", caveat: "Not a pure growth indicator; supply and futures rolls matter.", crossCheck: "Compare oil, industrial output and China activity."),
            MarketIndicator(id: "bdi", name: "Baltic Dry Index", group: "Macro & flows", yahooSymbol: nil, unit: "pts", sourceURL: "https://www.balticexchange.com/", shortDescription: "Dry bulk freight rates", detailDescription: "Composite freight rates for commodities such as coal and iron ore.", mechanism: "Cargo demand and vessel capacity determine rates.", rising: "May indicate demand or vessel shortages.", falling: "May indicate weak demand or excess fleet capacity.", caveat: "Freight rates do not measure trade volume alone.", crossCheck: "Compare commodity prices and industrial production."),
            MarketIndicator(id: "india_cpi", name: "India CPI inflation", group: "Macro & flows", yahooSymbol: nil, unit: "% YoY", sourceURL: "https://www.mospi.gov.in/", shortDescription: "Consumer price inflation", detailDescription: "Year-on-year change in official CPI; check latest series and base.", mechanism: "Food, fuel, services and base effects affect readings.", rising: "Can squeeze purchasing power and constrain easing.", falling: "May allow easing or reflect weak demand.", caveat: "Disinflation means prices rise more slowly, not necessarily fall.", crossCheck: "Compare core/food inflation, repo and wages."),
            MarketIndicator(id: "repo_rate", name: "RBI repo rate", group: "Rates & liquidity", yahooSymbol: nil, unit: "%", sourceURL: "https://www.rbi.org.in/", shortDescription: "Monetary policy rate", detailDescription: "Policy repo rate; read current MPC decision and stance.", mechanism: "Transmits via money markets, bank funding, loans and expectations.", rising: "May restrain demand and inflation over time.", falling: "May support borrowing and growth with lags.", caveat: "A cut can respond to weakness; not automatically bullish.", crossCheck: "Compare CPI, liquidity, credit and long yields."),
            MarketIndicator(id: "fpi", name: "FPI flows", group: "Macro & flows", yahooSymbol: nil, unit: "₹ crore", sourceURL: "https://www.fpi.nsdl.co.in/", shortDescription: "Foreign portfolio flows", detailDescription: "Net purchases less sales; separate equity and debt.", mechanism: "Allocation, currency expectations and global risk influence flows.", rising: "Inflows may support Indian asset demand.", falling: "Outflows may pressure prices and INR.", caveat: "Domestic flows can offset them; correlation is not causation.", crossCheck: "Compare USD/INR, Nifty, DXY and domestic flows."),
            MarketIndicator(id: "gdp", name: "India real GDP", group: "Macro & flows", yahooSymbol: nil, unit: "% YoY", sourceURL: "https://www.mospi.gov.in/", shortDescription: "Real economic growth", detailDescription: "Inflation-adjusted output growth, usually quarterly YoY.", mechanism: "Consumption, investment, government and net exports drive output.", rising: "Faster growth can support revenues.", falling: "Slower growth can weaken earnings expectations.", caveat: "Backward-looking, revised; market returns depend on expectations.", crossCheck: "Compare IIP, CPI, credit and company earnings."),
            MarketIndicator(id: "iip", name: "India industrial production", group: "Macro & flows", yahooSymbol: nil, unit: "% YoY", sourceURL: "https://www.mospi.gov.in/", shortDescription: "Industrial activity", detailDescription: "Index of mining, manufacturing and electricity output.", mechanism: "Orders, inventories, capital spending and supply affect production.", rising: "May signal improving industrial demand.", falling: "May reflect softer activity or base effects.", caveat: "Volatile and excludes much of the service economy.", crossCheck: "Compare GDP, copper, freight and earnings."),
            MarketIndicator(id: "nse_insider", name: "NSE insider disclosures", group: "Macro & flows", yahooSymbol: nil, unit: "", sourceURL: "https://www.nseindia.com/companies-listing/corporate-filings-insider-trading", shortDescription: "Promoter and director transactions", detailDescription: "Disclosed insider trades under applicable securities rules.", mechanism: "Insiders trade for investment, compensation, liquidity or diversification.", rising: "Clustered open-market buying warrants investigation.", falling: "Repeated sales warrant context, not accusations.", caveat: "A single trade is not a forecast; trade type and size matter.", crossCheck: "Compare ownership, filings, valuation and earnings.")
        ]
    }
}
public enum MarketMath {
    public static func volatilityMove(annualPercent: Double, days: Double) -> Double { annualPercent * sqrt(days / 365) }
    public static func importCostChange(oilPercent: Double, fxPercent: Double) -> Double { ((1 + oilPercent / 100) * (1 + fxPercent / 100) - 1) * 100 }
    public static func realRate(nominalPercent: Double, inflationPercent: Double) -> Double { ((1 + nominalPercent / 100) / (1 + inflationPercent / 100) - 1) * 100 }
}
public enum MarketFeedParser {
    private struct Response: Decodable {
        struct Chart: Decodable {
            struct Result: Decodable {
                struct Meta: Decodable {
                    let regularMarketPrice: Double?
                    let regularMarketTime: Double?
                    let exchangeTimezoneName: String?
                }
                struct Indicators: Decodable {
                    struct Quote: Decodable { let close: [Double?]? }
                    let quote: [Quote]?
                }
                let meta: Meta
                let timestamp: [Double]?
                let indicators: Indicators?
            }
            let result: [Result]?
        }
        let chart: Chart
    }
    public enum Failure: LocalizedError {
        case noQuote
        public var errorDescription: String? { "Provider returned no usable quote." }
    }
    public static func yahoo(_ data: Data, fetchedAt: Date = Date()) throws -> MarketObservation {
        let decoded = try JSONDecoder().decode(Response.self, from: data)
        guard let result = decoded.chart.result?.first,
              let value = result.meta.regularMarketPrice, value.isFinite, value > 0 else { throw Failure.noQuote }
        let asOf = result.meta.regularMarketTime.flatMap { $0.isFinite && $0 > 0 ? Date(timeIntervalSince1970: $0) : nil }
        let history = zip(result.timestamp ?? [], result.indicators?.quote?.first?.close ?? []).compactMap { time, close -> MarketPoint? in
            guard time.isFinite, time > 0, let close, close.isFinite, close > 0 else { return nil }
            return MarketPoint(date: Date(timeIntervalSince1970: time), value: close)
        }.sorted { $0.date < $1.date }
        var calendar = Calendar(identifier: .gregorian)
        let zone = result.meta.exchangeTimezoneName.flatMap { TimeZone(identifier: $0) }
        if let zone { calendar.timeZone = zone }
        let previous = asOf.flatMap { date in
            zone == nil ? nil : history.last(where: { $0.date < calendar.startOfDay(for: date) })?.value
        }
        return MarketObservation(value: value, asOf: asOf, fetchedAt: fetchedAt, previousValue: previous, history: history)
    }
    public static func cnn(_ data: Data, fetchedAt: Date = Date()) throws -> MarketObservation {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let node = json["fear_and_greed"] as? [String: Any],
              let score = node["score"] as? Double, score.isFinite, (0...100).contains(score) else { throw Failure.noQuote }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let asOf = (node["timestamp"] as? String).flatMap { iso.date(from: $0) ?? ISO8601DateFormatter().date(from: $0) }
        let historical = json["fear_and_greed_historical"] as? [String: Any]
        let points = (historical?["data"] as? [[String: Any]] ?? []).compactMap { point -> MarketPoint? in
            guard let x = point["x"] as? Double, x.isFinite, x > 0, let y = point["y"] as? Double, y.isFinite, (0...100).contains(y) else { return nil }
            return MarketPoint(date: Date(timeIntervalSince1970: x / 1000), value: y)
        }.sorted { $0.date < $1.date }
        let previous = (node["previous_close"] as? Double).flatMap { $0.isFinite && (0...100).contains($0) ? $0 : nil }
        return MarketObservation(value: score, asOf: asOf, fetchedAt: fetchedAt, previousValue: previous, history: points)
    }
}
