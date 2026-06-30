# MoneyLens — Market Pulse Tab
### Complete implementation guide · SwiftUI · iOS 17+

---

## What you're building

A new **Markets** tab (5th tab) in MoneyLens that shows:

| Feature | How it works |
|---|---|
| Live market cards | Yahoo Finance free API — Nifty 50, India VIX, S&P 500, India 10Y Bond |
| CNN Fear & Greed | Unofficial CNN data API — live sentiment score |
| Reference indicators | Tap-to-open cards for BDI, CPI, Repo Rate, NSE Insider Trading with source links |
| AI daily briefing | Calls Anthropic's Claude API (with web search) for a fresh India markets summary |

---

## Files you will create

```
MoneyLens/
├── Domain/
│   └── MarketModels.swift           ← NEW: data models & enums
├── Services/
│   ├── MarketDataService.swift      ← NEW: fetches Yahoo Finance + CNN
│   └── FinanceNewsService.swift     ← NEW: calls Anthropic API
└── Views/
    ├── MarketPulseView.swift        ← NEW: the full Markets screen
    ├── ContentView.swift            ← EDIT: add 5th tab
    └── MoneyLensTheme+Market.swift  ← NEW: colour extension for signals
```

---

## Step 1 · Create `MarketModels.swift`

**Folder:** `MoneyLens/Domain/`

This file defines every data structure used by the market feature. It only imports `Foundation` — no SwiftUI — keeping it consistent with the rest of your Domain layer.

```swift
// MoneyLens/Domain/MarketModels.swift
import Foundation

// MARK: - Core model

/// One market indicator card (Nifty, VIX, BDI, etc.)
public struct MarketIndicator: Identifiable, Equatable {

    // ── Static configuration ──────────────────────────────────────
    public let id: String               // unique key e.g. "vix"
    public let name: String             // display name e.g. "India VIX"
    public let emoji: String            // icon shown in card
    public let shortDescription: String // one-line subtitle
    public let detailDescription: String// full explanation (shown in detail sheet)
    public let bullishCondition: String // what a rising / low value means
    public let bearishCondition: String // what a falling / high value means
    public let sourceURL: String        // tap-to-open link
    public let yahooSymbol: String?     // Yahoo Finance ticker; nil = no live data
    public let unit: String             // "pts", "%", "/100", or ""
    public let isFearGreed: Bool        // true = use CNN endpoint instead of Yahoo

    // ── Dynamic (updated by MarketDataService) ────────────────────
    public var currentValue: Double?
    public var changePercent: Double?
    public var isLoading: Bool = false
    public var error: String?
    public var lastUpdated: Date?

    // ── Derived ───────────────────────────────────────────────────

    /// Bullish / bearish / neutral signal derived from the current value.
    /// Each indicator has its own thresholds.
    public var signal: MarketSignal {
        if isLoading { return .loading }
        if error != nil { return .error }
        guard let value = currentValue else { return .neutral }
        return computeSignal(value: value)
    }

    private func computeSignal(value: Double) -> MarketSignal {
        switch id {
        case "vix":
            // Low VIX = calm = bullish backdrop; high VIX = fear = bearish
            if value < 15  { return .bullish }
            if value > 25  { return .bearish }
            return .neutral
        case "fear_greed":
            // Contrarian: extreme fear is a buy signal, extreme greed is a warning
            if value <= 30 { return .bullish }
            if value >= 70 { return .bearish }
            return .neutral
        case "sp500", "nifty":
            // Simple day-change signal
            guard let chg = changePercent else { return .neutral }
            if chg >  0.3  { return .bullish }
            if chg < -0.3  { return .bearish }
            return .neutral
        case "in_bond":
            // Rising yields = tighter conditions = bearish for equity
            guard let chg = changePercent else { return .neutral }
            if chg < -1.0  { return .bullish }
            if chg >  1.0  { return .bearish }
            return .neutral
        default:
            return .neutral
        }
    }

    /// Human-readable value string, respecting the indicator's unit
    public var formattedValue: String {
        guard let v = currentValue else { return "—" }
        switch unit {
        case "%":    return String(format: "%.2f%%", v)
        case "/100": return String(format: "%.0f", v)
        default:     return v >= 1_000 ? String(format: "%.0f", v)
                                       : String(format: "%.2f", v)
        }
    }

    /// "+1.23%" or "-0.54%"
    public var formattedChange: String {
        guard let chg = changePercent else { return "" }
        return (chg >= 0 ? "+" : "") + String(format: "%.2f%%", chg)
    }

    /// True when the day's change is positive
    public var isPositiveChange: Bool { (changePercent ?? 0) >= 0 }
}

// MARK: - Signal enum

/// The three (+ meta) states for a market indicator
public enum MarketSignal: String, Equatable {
    case bullish, neutral, bearish, loading, error

    public var label: String {
        switch self {
        case .bullish: return "Bullish"
        case .neutral: return "Neutral"
        case .bearish: return "Bearish"
        case .loading: return "Loading"
        case .error:   return "Error"
        }
    }

    public var systemImage: String {
        switch self {
        case .bullish: return "arrow.up.circle.fill"
        case .neutral: return "minus.circle.fill"
        case .bearish: return "arrow.down.circle.fill"
        case .loading: return "clock.circle"
        case .error:   return "exclamationmark.circle"
        }
    }
}

// MARK: - Yahoo Finance response shapes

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

// MARK: - Internal transfer type

/// Used inside MarketDataService to carry fetch results back to the main actor
struct IndicatorUpdate {
    let id: String
    var value: Double?
    var changePercent: Double?
    var error: String?
}
```

---

## Step 2 · Create `MarketDataService.swift`

**Folder:** `MoneyLens/Services/`

This `@MainActor ObservableObject` owns the list of indicators and fetches
live data from **Yahoo Finance** and the **CNN Fear & Greed** endpoint
concurrently using Swift's `withTaskGroup`.

**Free data sources used:**
- `https://query1.finance.yahoo.com/v8/finance/chart/{SYMBOL}` — Nifty 50, India VIX, S&P 500, India 10Y Bond
- `https://production.dataviz.cnn.io/index/fearandgreed/graphdata` — Fear & Greed score

```swift
// MoneyLens/Services/MarketDataService.swift
import Foundation

@MainActor
public final class MarketDataService: ObservableObject {

    @Published public private(set) var indicators: [MarketIndicator] = MarketDataService.makeDefaultIndicators()
    @Published public private(set) var isRefreshing: Bool = false
    @Published public private(set) var lastRefreshed: Date?

    // ── Public API ────────────────────────────────────────────────

    /// Call this on appear or when the user taps the refresh button.
    /// Fetches all live indicators concurrently.
    public func refreshAll() async {
        isRefreshing = true

        // Mark every live indicator as "loading" before the network calls start
        for i in indicators.indices where indicators[i].yahooSymbol != nil || indicators[i].isFearGreed {
            indicators[i].isLoading = true
            indicators[i].error = nil
        }

        // Run all network calls at the same time, collect results back on main actor
        await withTaskGroup(of: IndicatorUpdate.self) { group in
            for indicator in indicators {
                if let symbol = indicator.yahooSymbol {
                    let id = indicator.id
                    group.addTask { await Self.fetchYahoo(id: id, symbol: symbol) }
                } else if indicator.isFearGreed {
                    group.addTask { await Self.fetchFearGreed() }
                }
            }

            // Apply each result as it arrives (already on main actor via @MainActor class)
            for await update in group {
                guard let idx = indicators.firstIndex(where: { $0.id == update.id }) else { continue }
                indicators[idx].currentValue  = update.value
                indicators[idx].changePercent  = update.changePercent
                indicators[idx].error          = update.error
                indicators[idx].isLoading      = false
                if update.error == nil { indicators[idx].lastUpdated = Date() }
            }
        }

        isRefreshing  = false
        lastRefreshed = Date()
    }

    // ── Private fetch helpers (static = no main-actor requirement) ────

    /// Calls Yahoo Finance v8 chart endpoint — works without an API key.
    private static func fetchYahoo(id: String, symbol: String) async -> IndicatorUpdate {
        let encoded = symbol.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? symbol
        let urlStr  = "https://query1.finance.yahoo.com/v8/finance/chart/\(encoded)?interval=1d&range=1d"
        guard let url = URL(string: urlStr) else { return IndicatorUpdate(id: id, error: "Bad URL") }

        do {
            var req = URLRequest(url: url)
            req.timeoutInterval = 12
            // A browser-like User-Agent prevents 401/429 from Yahoo
            req.setValue(
                "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15",
                forHTTPHeaderField: "User-Agent"
            )
            let (data, _) = try await URLSession.shared.data(for: req)
            let decoded   = try JSONDecoder().decode(YahooFinanceResponse.self, from: data)
            guard let meta = decoded.chart.result?.first?.meta else {
                return IndicatorUpdate(id: id, error: "No data")
            }
            return IndicatorUpdate(
                id:            id,
                value:         meta.regularMarketPrice,
                changePercent: meta.regularMarketChangePercent
            )
        } catch {
            return IndicatorUpdate(id: id, error: "Load failed")
        }
    }

    /// Calls CNN's unofficial Fear & Greed data endpoint.
    private static func fetchFearGreed() async -> IndicatorUpdate {
        guard let url = URL(string: "https://production.dataviz.cnn.io/index/fearandgreed/graphdata") else {
            return IndicatorUpdate(id: "fear_greed", error: "Bad URL")
        }
        do {
            var req = URLRequest(url: url)
            req.timeoutInterval = 12
            req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
            req.setValue("https://edition.cnn.com", forHTTPHeaderField: "Referer")
            req.setValue("https://edition.cnn.com", forHTTPHeaderField: "Origin")
            let (data, _) = try await URLSession.shared.data(for: req)
            // Response: { "fear_and_greed": { "score": 45.2, "rating": "Neutral" } }
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let fg   = json["fear_and_greed"] as? [String: Any],
               let score = fg["score"] as? Double {
                return IndicatorUpdate(id: "fear_greed", value: score)
            }
            return IndicatorUpdate(id: "fear_greed", error: "Parse error")
        } catch {
            return IndicatorUpdate(id: "fear_greed", error: "Load failed")
        }
    }

    // ── Indicator definitions ─────────────────────────────────────

    static func makeDefaultIndicators() -> [MarketIndicator] {
        [
            // ─ LIVE: Yahoo Finance ──────────────────────────────
            MarketIndicator(
                id: "nifty",
                name: "Nifty 50",
                emoji: "📈",
                shortDescription: "India's benchmark index",
                detailDescription: """
The Nifty 50 tracks the top 50 large-cap companies on NSE India by free-float \
market cap. It is the primary gauge of Indian equity market health and the \
underlying for most NSE F&O contracts. Weightings tilt toward Financials (~35%), \
IT (~13%), and Energy (~12%).
""",
                bullishCondition: "Rising Nifty signals strong FII inflows, corporate earnings beats, or positive macro data. IT, banking, and FMCG lead bull phases.",
                bearishCondition: "Falling Nifty reflects FII selling, global risk-off sentiment, or domestic macro headwinds such as high inflation or RBI hawkishness.",
                sourceURL: "https://www.nseindia.com",
                yahooSymbol: "^NSEI",
                unit: "pts",
                isFearGreed: false
            ),
            MarketIndicator(
                id: "vix",
                name: "India VIX",
                emoji: "🌀",
                shortDescription: "India's fear gauge (calm < 15 / fear > 25)",
                detailDescription: """
India VIX (Volatility Index) measures the market's expectation of Nifty \
volatility over the next 30 days, derived from bid-ask spreads of Nifty \
options using the Black-Scholes model. It is published by NSE. Rule of thumb: \
<15 = calm, 15–25 = normal, >25 = elevated fear, >30 = panic.
""",
                bullishCondition: "VIX below 15 means the market is calm. Trend-following works well. Options are cheap to buy for leveraged upside.",
                bearishCondition: "VIX above 25 signals anxiety or a near-term shock. Options premiums inflate sharply — good for sellers, dangerous for naked buyers. Expect intraday swings of 1–2%.",
                sourceURL: "https://www.nseindia.com",
                yahooSymbol: "^INDIAVIX",
                unit: "",
                isFearGreed: false
            ),
            MarketIndicator(
                id: "sp500",
                name: "S&P 500",
                emoji: "🇺🇸",
                shortDescription: "US market benchmark (global risk driver)",
                detailDescription: """
The S&P 500 tracks 500 large US-listed companies. As the world's most-watched \
equity index, it sets the tone for global risk appetite. Strong US markets \
typically bring FII money into Indian equities (especially IT stocks). A >1% \
US down-day is almost always felt in India the next morning.
""",
                bullishCondition: "Strong US markets lift global risk sentiment. FII money flows into EMs including India. Nifty IT index is the most correlated sector.",
                bearishCondition: "US sell-offs trigger FII redemptions in Indian markets. Rupee often weakens, crude spikes, putting India's current account under pressure.",
                sourceURL: "https://www.google.com/finance/quote/.INX:INDEXSP",
                yahooSymbol: "^GSPC",
                unit: "pts",
                isFearGreed: false
            ),
            MarketIndicator(
                id: "in_bond",
                name: "India 10Y Bond",
                emoji: "🏛️",
                shortDescription: "Government borrowing cost (risk-free rate)",
                detailDescription: """
The yield on India's 10-year Government Security (G-Sec) is the market's \
implied view on long-run inflation, RBI policy, and India's fiscal position. \
It is the risk-free benchmark for pricing all other financial assets in India. \
Sensitive sectors: banks (NIM compression), real estate (housing loan rates), \
and infrastructure (project financing).
""",
                bullishCondition: "Falling yields signal falling inflation or RBI rate-cut expectations. Equity valuations expand as the discount rate drops. Banks and real estate rally.",
                bearishCondition: "Rising yields increase corporate borrowing costs and compress bank NIMs. Equity risk premium falls relative to debt, shifting flows to bonds.",
                sourceURL: "https://tradingeconomics.com/india/government-bond-yield",
                yahooSymbol: "IN10YT=RR",
                unit: "%",
                isFearGreed: false
            ),
            // ─ LIVE: CNN ────────────────────────────────────────
            MarketIndicator(
                id: "fear_greed",
                name: "CNN Fear & Greed",
                emoji: "😨",
                shortDescription: "US sentiment score 0 (fear) → 100 (greed)",
                detailDescription: """
CNN aggregates 7 market signals into a 0–100 score: S&P momentum vs 125-day MA, \
52-week new highs vs lows, market breadth (McClellan Volume Summation Index), \
put/call ratio, junk bond demand spread, VIX level, and safe-haven demand \
(bonds vs stocks). Updated each trading day. Classic contrarian tool: extreme \
readings at both ends have historically inverted within weeks.
""",
                bullishCondition: "Score 0–30 (Extreme Fear): historically strong buying opportunities. Retail panic peaks before institutional accumulation. \"Be greedy when others are fearful\" — Buffett.",
                bearishCondition: "Score 70–100 (Extreme Greed): euphoria and complacency — corrections frequently follow readings above 80. Consider trimming positions or buying put protection.",
                sourceURL: "https://edition.cnn.com/markets/fear-and-greed",
                yahooSymbol: nil,
                unit: "/100",
                isFearGreed: true
            ),
            // ─ REFERENCE: tap → open source URL ────────────────
            MarketIndicator(
                id: "bdi",
                name: "Baltic Dry Index",
                emoji: "🚢",
                shortDescription: "Global trade & commodity demand barometer",
                detailDescription: """
The Baltic Dry Index (BDI) tracks the daily cost of hiring dry bulk cargo ships \
(Capesize, Panamax, Supramax) across 26 major global routes. Published by the \
Baltic Exchange, London. Because contracts are real and executed — not \
derivative-based — the BDI is near-impossible to manipulate. It is one of the \
purest real-time signals of global industrial demand and trade volume. No free API \
exists; the source link opens Trading Economics for the latest chart.
""",
                bullishCondition: "Rising BDI = growing demand for iron ore, coal, grain, and cement. Metals, mining (Tata Steel, JSPL, SAIL), and global shipping stocks benefit. Often leads commodity prices by weeks.",
                bearishCondition: "Falling BDI warns of slowing Chinese industrial output, trade contraction, or oversupply of vessels. Has historically led global recessions by 3–6 months.",
                sourceURL: "https://tradingeconomics.com/commodity/baltic",
                yahooSymbol: nil,
                unit: "pts",
                isFearGreed: false
            ),
            MarketIndicator(
                id: "india_cpi",
                name: "India CPI",
                emoji: "🛒",
                shortDescription: "Consumer inflation (RBI target: 4% ± 2%)",
                detailDescription: """
India's Consumer Price Index (CPI) measures the percentage change in retail \
prices of a fixed basket: food & beverages (46%), housing (10%), fuel (7%), \
clothing (6%), and miscellaneous. Released monthly by MOSPI (Ministry of Statistics). \
RBI's flexible inflation target is 4% with a ±2% tolerance band. Core CPI \
(excluding food and fuel) reflects demand-side pressure and is more closely \
watched by the RBI for policy decisions. No free live API; tap to open \
Trading Economics for the latest number.
""",
                bullishCondition: "CPI at or below 4% gives RBI space to cut the repo rate. Lower interest rates boost consumption, credit growth, and equity valuations. FMCG and discretionary stocks rally.",
                bearishCondition: "CPI above 6% forces RBI to hold or hike. High food inflation (monsoon failure, supply disruption) hits rural incomes. FMCG volumes, auto sales, and housing demand slow.",
                sourceURL: "https://tradingeconomics.com/india/consumer-price-index-cpi",
                yahooSymbol: nil,
                unit: "%",
                isFearGreed: false
            ),
            MarketIndicator(
                id: "repo_rate",
                name: "RBI Repo Rate",
                emoji: "🏦",
                shortDescription: "India's benchmark lending rate",
                detailDescription: """
The repo rate is the rate at which the RBI lends overnight funds to commercial \
banks against government securities as collateral. The RBI Monetary Policy \
Committee (MPC) — 6 members, meets every 6–8 weeks — votes on changes. The \
reverse repo rate (rate banks earn on deposits with RBI) is typically 25 bps \
below repo. Together these form the interest rate corridor. Watch for: MPC \
meeting dates, RBI Governor statements, and CPI / GDP surprises that drive \
rate change expectations. No free live API; tap to open Trading Economics.
""",
                bullishCondition: "Rate cuts reduce the cost of capital across the economy. EMIs fall → consumption rises. Capex cycle improves. Banks can expand NIM. PE multiples expand for equities.",
                bearishCondition: "Rate hikes slow credit growth, raise EMIs, and hurt rate-sensitive sectors: real estate, automobiles, NBFCs. Higher rates make FDs more attractive vs equities.",
                sourceURL: "https://tradingeconomics.com/india/interest-rate",
                yahooSymbol: nil,
                unit: "%",
                isFearGreed: false
            ),
            MarketIndicator(
                id: "nse_insider",
                name: "NSE Insider Trading",
                emoji: "👁️",
                shortDescription: "Promoter & director buy / sell signals",
                detailDescription: """
Under SEBI's Prevention of Insider Trading Regulations (2015), company \
insiders — promoters, directors, KMPs, and connected persons — must disclose \
any trade in their company's shares within 2 trading days. NSE publishes these \
in real time. This is one of the strongest quality signals available to retail \
investors: promoters buying their own stock, especially at market lows or in \
block deals, is considered extremely bullish. The data is especially actionable \
in mid-cap and small-cap names where promoter conviction matters most.
""",
                bullishCondition: "Multiple insiders buying simultaneously (especially during market corrections or at 52-week lows) signals genuine confidence in the company's future prospects. High-conviction buy.",
                bearishCondition: "Heavy or coordinated promoter selling, particularly after a price run-up, often precedes negative news, pledging announcements, or earnings disappointments.",
                sourceURL: "https://www.nseindia.com/companies-listing/corporate-filings-insider-trading",
                yahooSymbol: nil,
                unit: "",
                isFearGreed: false
            ),
        ]
    }
}
```

---

## Step 3 · Create `FinanceNewsService.swift`

**Folder:** `MoneyLens/Services/`

This service calls the **Anthropic API** (`claude-sonnet-4-6` with the
`web_search` tool enabled) to generate a live India market briefing.

> **Why `web_search`?** Claude's training data has a cutoff. The web search
> tool lets it fetch today's actual market news and prices before answering.
> This is what gives you Perplexity-style real-time summaries.

```swift
// MoneyLens/Services/FinanceNewsService.swift
import Foundation

@MainActor
public final class FinanceNewsService: ObservableObject {

    @Published public private(set) var summary:     String?
    @Published public private(set) var summaryDate: Date?
    @Published public private(set) var isLoading:   Bool   = false
    @Published public private(set) var error:       String?

    /// Stored in UserDefaults under "anthropic_api_key"
    @AppStorage("anthropic_api_key") private var apiKey: String = ""

    public func fetchDailySummary() async {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            error = "Add your Anthropic API key (tap 🔑) to enable AI briefings."
            return
        }

        isLoading = true
        error     = nil

        let today = DateFormatter.localizedString(from: Date(), dateStyle: .long, timeStyle: .none)

        // The prompt tells Claude exactly what structure to produce.
        // Web search is enabled via the tool, so Claude will look up
        // today's actual market numbers before writing.
        let prompt = """
        Today is \(today). You are a sharp financial analyst covering Indian markets.

        Search for today's latest financial news and write a concise market briefing:

        **1. Indian indices** — Nifty 50 & Sensex: direction, key reasons (FII/DII, sectors)
        **2. Macro / RBI** — any policy updates, inflation, liquidity data released today
        **3. Global triggers** — US markets close, crude oil, DXY Dollar Index, China
        **4. Sectoral watch** — 1–2 sectors moving and why
        **5. Data on radar** — one upcoming release this week (CPI, IIP, earnings, etc.)

        Use brief bullet points under each bold header. Max 280 words. Be factual and cite numbers.
        Start with: 📊 **India Market Briefing · \(today)**
        """

        let body: [String: Any] = [
            "model":      "claude-sonnet-4-6",
            "max_tokens": 1024,
            "tools": [
                ["type": "web_search_20250305", "name": "web_search"]
            ],
            "messages": [
                ["role": "user", "content": prompt]
            ]
        ]

        guard let url  = URL(string: "https://api.anthropic.com/v1/messages"),
              let data = try? JSONSerialization.data(withJSONObject: body)
        else {
            error = "Could not build request."
            isLoading = false
            return
        }

        var req = URLRequest(url: url)
        req.httpMethod  = "POST"
        req.httpBody    = data
        req.timeoutInterval = 90          // web search can take up to ~30s
        req.setValue("application/json",     forHTTPHeaderField: "Content-Type")
        req.setValue(trimmedKey,             forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01",           forHTTPHeaderField: "anthropic-version")
        req.setValue("web-search-2025-03-05", forHTTPHeaderField: "anthropic-beta")

        do {
            let (respData, httpResp) = try await URLSession.shared.data(for: req)

            // Surface HTTP errors with the raw error message from Claude
            if let http = httpResp as? HTTPURLResponse, http.statusCode != 200 {
                let msg = String(data: respData, encoding: .utf8) ?? "Unknown"
                error = "API error \(http.statusCode): \(msg.prefix(160))"
                isLoading = false
                return
            }

            // Parse the response — content is an array of blocks; we want type == "text"
            if let json    = try? JSONSerialization.jsonObject(with: respData) as? [String: Any],
               let content = json["content"] as? [[String: Any]] {
                let text = content
                    .filter { $0["type"] as? String == "text" }
                    .compactMap { $0["text"] as? String }
                    .joined(separator: "\n")
                    .trimmingCharacters(in: .whitespacesAndNewlines)

                if !text.isEmpty {
                    summary     = text
                    summaryDate = Date()
                } else {
                    error = "No text returned — double-check your API key."
                }
            } else {
                error = "Could not parse API response."
            }
        } catch {
            self.error = "Network error: \(error.localizedDescription)"
        }

        isLoading = false
    }
}
```

---

## Step 4 · Create `MoneyLensTheme+Market.swift`

**Folder:** `MoneyLens/Views/`

Adds `Color` properties to `MarketSignal` so the views can use theme colours.
Keep colour logic in the view layer, not in the domain model.

```swift
// MoneyLens/Views/MoneyLensTheme+Market.swift
import SwiftUI

extension MarketSignal {
    /// The brand colour that represents this signal
    var color: Color {
        switch self {
        case .bullish: return MoneyLensTheme.teal    // green-teal = good
        case .bearish: return MoneyLensTheme.red     // red = warning
        case .neutral: return MoneyLensTheme.orange  // amber = watch
        case .loading: return Color.white.opacity(0.30)
        case .error:   return Color.gray
        }
    }
}
```

---

## Step 5 · Create `MarketPulseView.swift`

**Folder:** `MoneyLens/Views/`

This is the main screen. It contains four sections:

1. **Live indicator cards** — tap for the detail sheet
2. **Reference cards** — static indicators; tap to open the source URL in Safari
3. **AI Market Briefing** — generates via Anthropic API
4. **Indicator detail sheet** — full description + signal explanations

```swift
// MoneyLens/Views/MarketPulseView.swift
import SwiftUI

// ═══════════════════════════════════════════════════════════════════════
// MARK: - Main screen
// ═══════════════════════════════════════════════════════════════════════

struct MarketPulseView: View {

    @StateObject private var market = MarketDataService()
    @StateObject private var news   = FinanceNewsService()

    @State  private var selectedIndicator: MarketIndicator?
    @State  private var showSettings       = false
    @AppStorage("anthropic_api_key") private var apiKey = ""

    // ── Body ──────────────────────────────────────────────────────

    var body: some View {
        NavigationStack {
            MoneyLensScreen {
                VStack(alignment: .leading, spacing: 10) {
                    refreshHeader
                    liveSection
                    sectionLabel("Macro Indicators — Tap to Open Source")
                    referenceSection
                    newsBriefingCard
                }
            }
            .navigationTitle("Market Pulse")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 14) {
                        // API key button — turns red when no key is set
                        Button { showSettings = true } label: {
                            Image(systemName: "key.fill")
                                .foregroundStyle(apiKey.isEmpty ? MoneyLensTheme.red
                                                               : MoneyLensTheme.teal)
                        }
                        // Refresh button
                        Button {
                            Task { await market.refreshAll() }
                        } label: {
                            Image(systemName: market.isRefreshing ? "hourglass" : "arrow.clockwise")
                                .foregroundStyle(MoneyLensTheme.teal)
                        }
                        .disabled(market.isRefreshing)
                    }
                }
            }
            // API key entry sheet
            .sheet(isPresented: $showSettings) { APIKeySheet() }
            // Indicator detail sheet (tap on any card)
            .sheet(item: $selectedIndicator)   { IndicatorDetailSheet(indicator: $0) }
            // Auto-refresh when the view appears
            .task { await market.refreshAll() }
        }
    }

    // ── Sub-sections ──────────────────────────────────────────────

    private var refreshHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text("Live Market Signals")
                    .font(.system(size: 11))
                    .foregroundStyle(MoneyLensTheme.mutedText)
                if let date = market.lastRefreshed {
                    Text("Updated \(RelativeDateTimeFormatter().localizedString(for: date, relativeTo: Date()))")
                        .font(.system(size: 9))
                        .foregroundStyle(MoneyLensTheme.mutedText.opacity(0.55))
                }
            }
            Spacer()
            if market.isRefreshing {
                ProgressView().scaleEffect(0.7).tint(MoneyLensTheme.teal)
            }
        }
        .padding(.bottom, 2)
    }

    /// Cards for indicators that have live Yahoo / CNN data
    private var liveSection: some View {
        let live = market.indicators.filter { $0.yahooSymbol != nil || $0.isFearGreed }
        return VStack(spacing: 8) {
            ForEach(live) { ind in
                LiveIndicatorCard(indicator: ind)
                    .onTapGesture { selectedIndicator = ind }
            }
        }
    }

    /// Cards for indicators that only link to a source website
    private var referenceSection: some View {
        let refs = market.indicators.filter { $0.yahooSymbol == nil && !$0.isFearGreed }
        return VStack(spacing: 8) {
            ForEach(refs) { ind in
                ReferenceIndicatorCard(indicator: ind)
                    .onTapGesture { selectedIndicator = ind }
            }
        }
    }

    // ── AI News Briefing card ─────────────────────────────────────

    private var newsBriefingCard: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 10) {
                // Header row
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        sectionLabel("AI Market Briefing")
                        if let date = news.summaryDate {
                            Text("Generated \(RelativeDateTimeFormatter().localizedString(for: date, relativeTo: Date()))")
                                .font(.system(size: 9))
                                .foregroundStyle(MoneyLensTheme.mutedText.opacity(0.55))
                        }
                    }
                    Spacer()
                    generateButton
                }

                // Content states
                if news.isLoading {
                    loadingRow("Searching India market news…")
                } else if let err = news.error {
                    infoRow(icon: "info.circle.fill", color: MoneyLensTheme.orange, text: err)
                } else if let text = news.summary {
                    Text(text)
                        .font(.system(size: 12))
                        .foregroundStyle(MoneyLensTheme.text.opacity(0.85))
                        .lineSpacing(3.5)
                        .fixedSize(horizontal: false, vertical: true)
                } else if apiKey.isEmpty {
                    infoRow(icon: "key.fill", color: MoneyLensTheme.orange,
                            text: "Tap 🔑 above to add your Anthropic API key and enable AI briefings.")
                } else {
                    Text("Tap Generate for today's India market briefing (powered by Claude + web search).")
                        .font(.system(size: 11))
                        .foregroundStyle(MoneyLensTheme.mutedText)
                }
            }
        }
    }

    private var generateButton: some View {
        let disabled = news.isLoading || apiKey.isEmpty
        return Button {
            Task { await news.fetchDailySummary() }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: news.isLoading ? "hourglass" : "sparkles")
                    .font(.system(size: 11))
                Text(news.isLoading ? "Generating…"
                     : news.summary == nil ? "Generate" : "Refresh")
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(disabled ? MoneyLensTheme.mutedText : MoneyLensTheme.teal)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(MoneyLensTheme.teal.opacity(disabled ? 0 : 0.12))
            .overlay(RoundedRectangle(cornerRadius: 6)
                .stroke(MoneyLensTheme.teal.opacity(disabled ? 0.15 : 0.3), lineWidth: 0.5))
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .disabled(disabled)
    }

    // ── Helpers ───────────────────────────────────────────────────

    private func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .semibold))
            .tracking(0.4)
            .foregroundStyle(MoneyLensTheme.mutedText)
            .padding(.top, 4)
    }

    private func loadingRow(_ text: String) -> some View {
        HStack(spacing: 8) {
            ProgressView().scaleEffect(0.7).tint(MoneyLensTheme.teal)
            Text(text).font(.system(size: 11)).foregroundStyle(MoneyLensTheme.mutedText)
        }
    }

    private func infoRow(icon: String, color: Color, text: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: icon).foregroundStyle(color).font(.system(size: 12))
            Text(text).font(.system(size: 11)).foregroundStyle(MoneyLensTheme.mutedText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// ═══════════════════════════════════════════════════════════════════════
// MARK: - Live indicator card (has real-time data)
// ═══════════════════════════════════════════════════════════════════════

struct LiveIndicatorCard: View {
    let indicator: MarketIndicator

    var body: some View {
        MoneyLensCard {
            HStack(spacing: 12) {
                // Emoji icon with coloured background
                Text(indicator.emoji)
                    .font(.system(size: 20))
                    .frame(width: 40, height: 40)
                    .background(indicator.signal.color.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 10))

                // Name + subtitle
                VStack(alignment: .leading, spacing: 3) {
                    Text(indicator.name)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(MoneyLensTheme.text)
                    Text(indicator.shortDescription)
                        .font(.system(size: 10))
                        .foregroundStyle(MoneyLensTheme.mutedText)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                // Value + change (right side)
                VStack(alignment: .trailing, spacing: 3) {
                    if indicator.isLoading {
                        ProgressView().scaleEffect(0.6).tint(MoneyLensTheme.teal)
                    } else {
                        Text(indicator.formattedValue)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(MoneyLensTheme.text)
                        if !indicator.formattedChange.isEmpty {
                            Text(indicator.formattedChange)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(indicator.isPositiveChange
                                                 ? MoneyLensTheme.teal : MoneyLensTheme.red)
                        }
                    }
                }

                // Signal dot
                Image(systemName: indicator.signal.systemImage)
                    .font(.system(size: 18))
                    .foregroundStyle(indicator.signal.color)
            }
        }
    }
}

// ═══════════════════════════════════════════════════════════════════════
// MARK: - Reference card (no live data, just a link)
// ═══════════════════════════════════════════════════════════════════════

struct ReferenceIndicatorCard: View {
    let indicator: MarketIndicator

    var body: some View {
        MoneyLensCard {
            HStack(spacing: 12) {
                Text(indicator.emoji)
                    .font(.system(size: 20))
                    .frame(width: 40, height: 40)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 3) {
                    Text(indicator.name)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(MoneyLensTheme.text)
                    Text(indicator.shortDescription)
                        .font(.system(size: 10))
                        .foregroundStyle(MoneyLensTheme.mutedText)
                        .lineLimit(1)
                }

                Spacer()

                // "Open" affordance
                HStack(spacing: 3) {
                    Text("Details")
                        .font(.system(size: 10))
                        .foregroundStyle(MoneyLensTheme.teal)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(MoneyLensTheme.mutedText)
                }
            }
        }
    }
}

// ═══════════════════════════════════════════════════════════════════════
// MARK: - Indicator detail sheet
// ═══════════════════════════════════════════════════════════════════════

struct IndicatorDetailSheet: View {
    let indicator: MarketIndicator
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            MoneyLensScreen {
                VStack(alignment: .leading, spacing: 12) {

                    // ── Hero card ──────────────────────────────
                    MoneyLensCard {
                        HStack(alignment: .top, spacing: 14) {
                            Text(indicator.emoji)
                                .font(.system(size: 30))
                                .frame(width: 56, height: 56)
                                .background(indicator.signal.color.opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 14))

                            VStack(alignment: .leading, spacing: 6) {
                                Text(indicator.name)
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(MoneyLensTheme.text)

                                HStack(spacing: 5) {
                                    Image(systemName: indicator.signal.systemImage)
                                    Text(indicator.signal.label)
                                        .font(.system(size: 11, weight: .semibold))
                                }
                                .foregroundStyle(indicator.signal.color)

                                if let _ = indicator.currentValue {
                                    Text(indicator.formattedValue)
                                        .font(.system(size: 26, weight: .bold, design: .rounded))
                                        .foregroundStyle(MoneyLensTheme.text)
                                        .padding(.top, 2)
                                    if !indicator.formattedChange.isEmpty {
                                        Text(indicator.formattedChange)
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(indicator.isPositiveChange
                                                             ? MoneyLensTheme.teal : MoneyLensTheme.red)
                                    }
                                }
                            }
                        }
                    }

                    // ── What it measures ───────────────────────
                    MoneyLensCard {
                        VStack(alignment: .leading, spacing: 8) {
                            MoneyLensSectionLabel(title: "What it measures")
                            Text(indicator.detailDescription)
                                .font(.system(size: 12))
                                .foregroundStyle(MoneyLensTheme.text.opacity(0.85))
                                .lineSpacing(3.5)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    // ── Signal guide ───────────────────────────
                    MoneyLensCard {
                        VStack(alignment: .leading, spacing: 10) {
                            MoneyLensSectionLabel(title: "Reading the signal")

                            SignalRow(
                                icon: "arrow.up.circle.fill",
                                color: MoneyLensTheme.teal,
                                label: "Bullish",
                                text: indicator.bullishCondition
                            )

                            Rectangle()
                                .fill(MoneyLensTheme.border)
                                .frame(height: 0.5)

                            SignalRow(
                                icon: "arrow.down.circle.fill",
                                color: MoneyLensTheme.red,
                                label: "Bearish",
                                text: indicator.bearishCondition
                            )
                        }
                    }

                    // ── Source link ────────────────────────────
                    if let url = URL(string: indicator.sourceURL) {
                        Link(destination: url) {
                            HStack {
                                Image(systemName: "safari.fill")
                                Text("Open source")
                                    .font(.system(size: 12, weight: .semibold))
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 11))
                            }
                            .foregroundStyle(MoneyLensTheme.teal)
                            .padding(.horizontal, 13).padding(.vertical, 11)
                            .background(MoneyLensTheme.teal.opacity(0.08))
                            .overlay(RoundedRectangle(cornerRadius: 14)
                                .stroke(MoneyLensTheme.teal.opacity(0.22), lineWidth: 0.5))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                }
            }
            .navigationTitle(indicator.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                        .tint(MoneyLensTheme.teal)
                }
            }
        }
    }
}

// ═══════════════════════════════════════════════════════════════════════
// MARK: - Helper views
// ═══════════════════════════════════════════════════════════════════════

private struct SignalRow: View {
    let icon: String, color: Color, label: String, text: String
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(color)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 3) {
                Text(label)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(color)
                Text(text)
                    .font(.system(size: 11))
                    .foregroundStyle(MoneyLensTheme.mutedText)
                    .lineSpacing(2.5)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// ═══════════════════════════════════════════════════════════════════════
// MARK: - API Key settings sheet
// ═══════════════════════════════════════════════════════════════════════

struct APIKeySheet: View {
    @AppStorage("anthropic_api_key") private var storedKey: String = ""
    @State private var draftKey = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    SecureField("sk-ant-api03-…", text: $draftKey)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(MoneyLensTheme.text)
                        .listRowBackground(Color.white.opacity(0.06))
                } header: {
                    Text("Anthropic API Key")
                } footer: {
                    Text("""
Your key is stored securely in this device's UserDefaults (not sent anywhere \
except the Anthropic API). It is used only to call claude-sonnet-4-6 for your \
daily market briefing. Get a key free at console.anthropic.com.
""")
                }

                Section {
                    Link("Get key at console.anthropic.com",
                         destination: URL(string: "https://console.anthropic.com")!)
                        .font(.system(size: 13))
                        .foregroundStyle(MoneyLensTheme.teal)
                        .listRowBackground(Color.white.opacity(0.06))
                }
            }
            .scrollContentBackground(.hidden)
            .background(MoneyLensTheme.background)
            .navigationTitle("API Settings")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear  { draftKey = storedKey }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .tint(MoneyLensTheme.mutedText)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        storedKey = draftKey.trimmingCharacters(in: .whitespacesAndNewlines)
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .tint(MoneyLensTheme.teal)
                }
            }
        }
    }
}
```

---

## Step 6 · Update `ContentView.swift`

Add the 5th tab. The only change from your existing file is the last `TabView` item.

```swift
// MoneyLens/Views/ContentView.swift
import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Dashboard", systemImage: "chart.pie.fill") }

            TransactionsView()
                .tabItem { Label("Orders", systemImage: "list.bullet.rectangle.fill") }

            ImportView()
                .tabItem { Label("Import", systemImage: "square.and.arrow.down.fill") }

            InsightsView()
                .tabItem { Label("Insights", systemImage: "lightbulb.fill") }

            // ← ADD THIS ────────────────────────────────────────────
            MarketPulseView()
                .tabItem { Label("Markets", systemImage: "chart.line.uptrend.xyaxis") }
            // ────────────────────────────────────────────────────────
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(SpendingStore())
}
```

---

## Step 7 · Add files to your Xcode project

You **must** register the 5 new `.swift` files in Xcode or the compiler won't see them. New files created outside Xcode are invisible until you do this.

**Method A — drag & drop (easiest):**

1. In Finder, copy the 5 new files into the correct folders inside your repo.
2. Open `MoneyLens.xcodeproj` in Xcode.
3. In the Project Navigator (left panel), drag each file from Finder into the correct Xcode group:
   - `MarketModels.swift` → group **Domain**
   - `MarketDataService.swift` → group **Services**
   - `FinanceNewsService.swift` → group **Services**
   - `MarketPulseView.swift` → group **Views**
   - `MoneyLensTheme+Market.swift` → group **Views**
4. When the dialogue appears: ✅ **Copy items if needed** · ✅ Target **MoneyLens**. Click **Finish**.
5. Replace the existing `ContentView.swift` with the updated version above (or just add the `MarketPulseView()` tab item).

**Method B — add via Xcode menu:**

`File → Add Files to "MoneyLens"…` → select all 5 files → add to **MoneyLens** target.

> **Do NOT** add the new files to `Package.swift` targets (`MoneyLensCore` or `MoneyLensChecks`).
> Those targets are cross-platform (macOS too) and don't support UIKit/Vision/Network.
> The files belong only in the Xcode app target.

---

## Step 8 · Add your Anthropic API key

1. Build and run the app on your device or simulator.
2. Tap the **Markets** tab (last tab, chart icon).
3. Tap the 🔑 key icon in the top-right corner.
4. Paste your API key from [console.anthropic.com](https://console.anthropic.com).
5. Tap **Save**.
6. Tap **Generate** in the AI Market Briefing card.

Your key is saved to `UserDefaults` under `"anthropic_api_key"` and persists across app launches.

---

## How the data sources work

| Indicator | Source | Refresh frequency | Notes |
|---|---|---|---|
| Nifty 50 | Yahoo Finance `^NSEI` | On open / manual refresh | 15-min delay during market hours |
| India VIX | Yahoo Finance `^INDIAVIX` | On open / manual refresh | NSE publishes every 30s; Yahoo lags |
| S&P 500 | Yahoo Finance `^GSPC` | On open / manual refresh | Real-time when US market is open |
| India 10Y Bond | Yahoo Finance `IN10YT=RR` | On open / manual refresh | May show "—" if symbol is stale |
| CNN Fear & Greed | `production.dataviz.cnn.io` | On open / manual refresh | Updated ~daily by CNN |
| Baltic Dry Index | Tap → Trading Economics | Manual (monthly check) | No free machine-readable API exists |
| India CPI | Tap → Trading Economics | Released monthly by MOSPI | Usually around the 12th of each month |
| RBI Repo Rate | Tap → Trading Economics | Every 6–8 weeks (MPC) | Watch RBI MPC calendar for dates |
| NSE Insider Trading | Tap → NSE website | Continuous SEBI filings | Best checked 2× per week |
| AI Briefing | Anthropic API + web search | Manual (tap Generate) | ~10–30s; uses ~₹0.10–₹0.20 of API credits |

---

## Understanding the signals

### India VIX — the fear gauge
```
< 15   Calm markets. Trend strategies work. Options premiums are cheap.
15–25  Normal. Monitor for breakouts.
> 25   Elevated fear. Intraday swings of 1–2% are likely.
> 30   Panic. Historic buying opportunities have appeared here.
```

### CNN Fear & Greed — contrarian indicator
```
0–30   Extreme Fear  → Historically bullish (buy signal, be greedy)
30–45  Fear          → Cautious accumulation zone
45–55  Neutral       → No clear edge
55–70  Greed         → Reduce risk exposure gradually
70–100 Extreme Greed → Bearish warning (take profits, buy puts)
```

### India 10Y Bond Yield — the discount rate for everything
```
Yield falling → RBI rate cut expected → equity PE multiples expand → BULLISH
Yield rising  → Inflation or fiscal concern → equity valuations shrink → BEARISH
Watch: When yield crosses 7.5% upward, mid-cap and small-cap stocks tend to de-rate sharply.
```

### Baltic Dry Index — leading global demand indicator
```
BDI rising  → China / global industrial activity picking up → bullish for metals, mining
BDI falling → Global trade contracting → watch for commodity stock weakness 3–6M ahead
```

### RBI Repo Rate — the cost of money
```
Rate cut → cheaper credit → consumption, capex, real estate boom → BULLISH
Rate hold → status quo → sector rotation possible
Rate hike → expensive credit → FMCG and rate-sensitive sectors under pressure → BEARISH
```

---

## Troubleshooting

| Problem | Fix |
|---|---|
| "Load failed" on Nifty / VIX | Yahoo throttles requests. Wait 30s and retry. A real-device build with cellular data is more reliable than the simulator. |
| India 10Y Bond shows "—" | The symbol `IN10YT=RR` can go stale on Yahoo. Tap the card and open Trading Economics instead. |
| Fear & Greed shows "Parse error" | CNN's unofficial endpoint changes occasionally. Check the URL in `MarketDataService.fetchFearGreed()`. |
| AI briefing: "API error 401" | Your API key is wrong or has been rotated. Re-enter it in Settings. |
| AI briefing: "No text returned" | Claude's web search timed out or returned no results. Try again in a few minutes. |
| Files show "no such module" error | You forgot to add the files to the Xcode target. See Step 7. |
| `chart.line.uptrend.xyaxis` SF Symbol missing | This symbol requires iOS 15+. Your project targets iOS 17 so it should be fine. |

---

## Quick reference — file summary

```
NEW  MoneyLens/Domain/MarketModels.swift
        MarketIndicator struct  — all indicator data and formatting
        MarketSignal enum       — bullish / neutral / bearish / loading / error
        YahooFinanceResponse    — Codable structs for parsing Yahoo JSON
        IndicatorUpdate         — lightweight result type for task group

NEW  MoneyLens/Services/MarketDataService.swift
        @MainActor ObservableObject
        refreshAll()            — concurrent fetch via withTaskGroup
        fetchYahoo()            — static, Yahoo Finance v8 chart endpoint
        fetchFearGreed()        — static, CNN dataviz endpoint
        makeDefaultIndicators() — all 9 indicator definitions

NEW  MoneyLens/Services/FinanceNewsService.swift
        @MainActor ObservableObject
        fetchDailySummary()     — POSTs to Anthropic API with web_search tool

NEW  MoneyLens/Views/MarketPulseView.swift
        MarketPulseView         — main screen with all sections
        LiveIndicatorCard       — card with live price + signal dot
        ReferenceIndicatorCard  — card that opens URL on tap
        IndicatorDetailSheet    — full description + bullish/bearish guide
        APIKeySheet             — SecureField entry for Anthropic key

NEW  MoneyLens/Views/MoneyLensTheme+Market.swift
        extension MarketSignal  — adds .color: Color to the enum

EDIT MoneyLens/Views/ContentView.swift
        Add MarketPulseView() as 5th tab item
```
