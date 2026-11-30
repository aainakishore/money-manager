import SwiftUI
import Charts

struct MarketPulseView: View {
    @StateObject private var market = MarketDataService()
    @StateObject private var news = FinanceNewsService()
    @State private var selected: MarketIndicator?
    @State private var showSettings = false
    @State private var filter = "All"
    @State private var search = ""
    @AppStorage("anthropic_api_key") private var apiKey = ""

    var body: some View {
        #if targetEnvironment(macCatalyst)
        NavigationStack { workspace }
        #else
        workspace
        #endif
    }
    private var workspace: some View {
        MoneyLensScreen {
            VStack(alignment: .leading, spacing: 18) {
                overview
                relationships
                NavigationLink { MarketScenarioLab() } label: {
                    MoneyLensCard {
                        HStack {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Scenario laboratory").font(.headline)
                                Text("Experiment with oil, the rupee, inflation and volatility.").font(.subheadline).foregroundStyle(MoneyLensTheme.mutedText)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                    }
                }.buttonStyle(.plain)
                TextField("Search indicators and concepts", text: $search).moneyLensField()
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(["All"] + MarketCatalog.groups, id: \.self) { group in
                            Button { filter = group } label: {
                                Text(group).font(.subheadline.weight(.medium)).padding(.horizontal, 12).frame(minHeight: 44)
                                    .background(filter == group ? MoneyLensTheme.teal.opacity(0.17) : MoneyLensTheme.elevated, in: Capsule())
                            }.buttonStyle(.plain)
                        }
                    }
                }
                ForEach(MarketCatalog.groups, id: \.self) { group in
                    let rows = market.indicators.filter { indicator in
                        indicator.group == group && (filter == "All" || filter == group) &&
                        (search.isEmpty || [indicator.name, indicator.shortDescription, indicator.mechanism].joined(separator: " ").localizedCaseInsensitiveContains(search))
                    }
                    if !rows.isEmpty {
                        Text(group).font(.headline)
                        ForEach(rows) { indicator in
                            Button { selected = indicator } label: { MarketQuoteCard(indicator: indicator) }.buttonStyle(.plain)
                        }
                    }
                }
                briefing
                Text("Educational research, not a trading recommendation. Quotes may be delayed or unavailable. Reference indicators never receive invented values.").font(.caption).foregroundStyle(MoneyLensTheme.mutedText)
            }
        }
        .navigationTitle("Market Pulse")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { Task { await market.refreshAll() } } label: { Image(systemName: "arrow.clockwise") }
                    .disabled(market.isRefreshing).accessibilityLabel("Refresh market data")
            }
        }
        .sheet(isPresented: $showSettings) { APIKeySheet() }
        .sheet(item: $selected) { row in NavigationStack { MarketResearchDetail(indicator: row) } }
        .task { await market.refreshAll() }
    }
    private var overview: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Market intelligence").font(.title2.weight(.semibold))
                Text("India in context: equities, volatility, money, currencies and commodities.").font(.subheadline).foregroundStyle(MoneyLensTheme.mutedText)
                let feeds = market.indicators.filter(\.hasFeed)
                let observed = feeds.filter { $0.observation != nil }
                let recent = observed.filter { row in
                    guard let date = row.observation?.asOf else { return false }
                    return row.error == nil && Date().timeIntervalSince(date) <= 96 * 3600
                }
                HStack(alignment: .firstTextBaseline) {
                    Text("\(observed.count)/\(feeds.count)").font(.title.monospacedDigit())
                    Text("feeds with observations").font(.caption)
                    Spacer()
                    if market.isRefreshing { ProgressView() }
                }
                Text("\(recent.count) timestamped within 96 hours without a reported error. Coverage is not a market score. Holidays and delayed data matter.").font(.caption).foregroundStyle(MoneyLensTheme.mutedText)
                if let date = market.lastRefreshed { Text("Last refresh attempt: \(date.formatted(date: .abbreviated, time: .shortened))").font(.caption) }
            }
        }
    }
    private var relationships: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Read markets together").font(.headline)
                connection("Equity risk", "nifty", "vix", "Rising equities with rising volatility can indicate demand for protection despite gains. Falling volatility alone does not establish direction.")
                Divider()
                connection("India import pressure", "brent", "usd_inr", "Oil in dollars × rupees per dollar determines INR benchmark cost. Both rising compounds pressure; taxes and hedging change retail effects.")
                Divider()
                connection("Global financial conditions", "us_bond", "dxy", "Higher US yields and a stronger dollar can tighten external conditions, but growth and foreign flows shape the impact.")
                Text("Compare timestamps before interpreting co-movements. Research lenses, not causal alerts.").font(.caption).foregroundStyle(MoneyLensTheme.mutedText)
            }
        }
    }
    private func connection(_ title: String, _ first: String, _ second: String, _ explanation: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title).font(.subheadline.weight(.semibold))
            ForEach([first, second], id: \.self) { id in
                if let row = market.indicators.first(where: { $0.id == id }) {
                    Button { selected = row } label: {
                        HStack {
                            Text(row.name).font(.subheadline)
                            Spacer()
                            Text(row.formattedChange).font(.caption.monospacedDigit()).multilineTextAlignment(.trailing)
                        }
                    }.buttonStyle(.plain)
                    Text(row.freshness()).font(.caption2).foregroundStyle(MoneyLensTheme.mutedText)
                }
            }
            Text(explanation).font(.caption).foregroundStyle(MoneyLensTheme.mutedText)
        }
    }
    private var briefing: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Research briefing · optional AI").font(.headline)
                Text("Core research works without an API key. Generating a briefing sends a market research request to Anthropic and may incur charges. No expense records are sent.").font(.subheadline).foregroundStyle(MoneyLensTheme.mutedText)
                Button("API settings") { showSettings = true }
                Button("Generate sourced briefing") { Task { await news.fetchDailySummary() } }.buttonStyle(.borderedProminent).disabled(apiKey.isEmpty || news.isLoading)
                if news.isLoading { ProgressView() }
                if let error = news.error { Text(error).font(.caption).foregroundStyle(MoneyLensTheme.orange) }
                if let summary = news.summary {
                    if let date = news.summaryDate { Text("Generated \(date.formatted(date: .abbreviated, time: .shortened))").font(.caption) }
                    Text(summary).font(.subheadline).textSelection(.enabled)
                    ForEach(news.sources, id: \.self) { source in
                        if let url = URL(string: source) { Link(source, destination: url).font(.caption).lineLimit(2) }
                    }
                    if news.sources.isEmpty { Text("No machine-readable citations returned. Treat as unverified.").font(.caption).foregroundStyle(MoneyLensTheme.orange) }
                }
            }
        }
    }
}
private struct MarketQuoteCard: View {
    let indicator: MarketIndicator
    var body: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(indicator.name).font(.headline)
                        Text(indicator.shortDescription).font(.subheadline).foregroundStyle(MoneyLensTheme.mutedText)
                    }
                    Spacer(minLength: 6)
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(MoneyLensTheme.mutedText)
                }
                if indicator.hasFeed {
                    HStack(alignment: .firstTextBaseline) {
                        Text(indicator.formattedValue).font(.title3.weight(.semibold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                        Spacer(minLength: 8)
                        Text(indicator.formattedChange).font(.caption.monospacedDigit()).multilineTextAlignment(.trailing)
                    }
                    if let points = indicator.observation?.window(days: 30), points.count >= 2 {
                        Chart(points) { point in
                            LineMark(x: .value("Date", point.date), y: .value("Value", point.value)).foregroundStyle(MoneyLensTheme.teal)
                        }.chartYAxis(.hidden).chartXAxis(.hidden).chartYScale(domain: .automatic(includesZero: false)).frame(height: 42)
                    }
                    Text(indicator.reading).font(.subheadline.weight(.medium))
                }
                Text(indicator.freshness()).font(.caption).foregroundStyle(MoneyLensTheme.mutedText)
                if let asOf = indicator.observation?.asOf { Text("As of \(asOf.formatted(date: .abbreviated, time: .shortened))").font(.caption2).foregroundStyle(MoneyLensTheme.mutedText) }
                if indicator.isLoading { ProgressView().controlSize(.small) }
            }
        }
    }
}
private struct MarketResearchDetail: View {
    let indicator: MarketIndicator
    @Environment(\.dismiss) private var dismiss
    @State private var days = 90
    var body: some View {
        MoneyLensScreen {
            VStack(alignment: .leading, spacing: 16) {
                MarketQuoteCard(indicator: indicator)
                if let observation = indicator.observation {
                    history(observation)
                    if indicator.id == "vix" || indicator.id == "us_vix" {
                        section("Translate volatility into a range", String(format: "At %.2f%% annualised volatility, approximate 30-day standard deviation is %.2f%% (VIX × √(30/365)). Not a direction, probability guarantee or price target.", observation.value, MarketMath.volatilityMove(annualPercent: observation.value, days: 30)))
                    }
                }
                section("01 · What does it measure?", indicator.detailDescription)
                section("02 · How does it work?", indicator.mechanism)
                section("03 · If it rises", indicator.rising)
                section("04 · If it falls", indicator.falling)
                section("05 · Where it misleads", indicator.caveat)
                section("06 · What to cross-check", indicator.crossCheck)
                section("07 · Research exercise", "Write two competing explanations for the latest change. What would disprove each? Compare the same time periods and distinguish expectations from realised outcomes.")
                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 9) {
                        Text("Provenance").font(.headline)
                        Text(indicator.provider).font(.subheadline)
                        if let observation = indicator.observation { Text("Downloaded \(observation.fetchedAt.formatted(date: .abbreviated, time: .shortened))").font(.caption) }
                        if let error = indicator.error { Text(error).font(.caption).foregroundStyle(MoneyLensTheme.orange) }
                        if let url = URL(string: indicator.sourceURL) { Link("Read publisher or official methodology", destination: url) }
                        Text("Provider data and official reference links are distinct. Not an exchange-certified real-time service.").font(.caption).foregroundStyle(MoneyLensTheme.mutedText)
                    }
                }
            }
        }.navigationTitle(indicator.name).navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
    }
    private func history(_ observation: MarketObservation) -> some View {
        let points = observation.window(days: days)
        return MoneyLensCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Historical context").font(.headline)
                Picker("History", selection: $days) { Text("1M").tag(30); Text("3M").tag(90); Text("1Y").tag(365) }.pickerStyle(.segmented)
                if points.count >= 2 {
                    Chart(points) { point in
                        LineMark(x: .value("Date", point.date), y: .value("Value", point.value)).foregroundStyle(MoneyLensTheme.teal)
                    }.chartYScale(domain: .automatic(includesZero: false)).frame(height: 200)
                    if let low = points.map(\.value).min(), let high = points.map(\.value).max() {
                        Text("Window low: \(indicator.format(low))").font(.subheadline)
                        Text("Window high: \(indicator.format(high))").font(.subheadline)
                    }
                    if let rank = observation.percentile { Text(String(format: "%.0f%% of available historical observations are at or below the latest value.", rank)).font(.caption) }
                    Text("\(points.count) observations. History may include an incomplete current session and gaps. Price-only, not total return. Rank uses all available history.").font(.caption).foregroundStyle(MoneyLensTheme.mutedText)
                } else { Text("Not enough history for this window.").font(.subheadline) }
            }
        }
    }
    private func section(_ title: String, _ text: String) -> some View {
        MoneyLensCard { VStack(alignment: .leading, spacing: 8) { Text(title).font(.headline); Text(text).font(.body).fixedSize(horizontal: false, vertical: true) } }
    }
}
private struct MarketScenarioLab: View {
    @State private var oil = 10.0
    @State private var fx = 3.0
    @State private var vix = 18.0
    @State private var rate = 6.0
    @State private var inflation = 4.0
    var body: some View {
        MoneyLensScreen {
            VStack(alignment: .leading, spacing: 16) {
                Text("Change assumptions, not your portfolio. All inputs hypothetical.").font(.subheadline)
                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Imported oil in rupees").font(.headline)
                        input("Brent change", value: $oil, range: -30...50)
                        input("USD/INR change", value: $fx, range: -15...15)
                        Text(String(format: "%+.2f%% benchmark cost change", MarketMath.importCostChange(oilPercent: oil, fxPercent: fx))).font(.title3.weight(.semibold))
                        Text("(1 + oil change) × (1 + FX change) − 1. Excludes hedging, shipping, taxes and retail policy.").font(.caption)
                    }
                }
                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Volatility translator").font(.headline)
                        input("Annualised VIX", value: $vix, range: 5...60)
                        Text(String(format: "±%.2f%% over 30 days", MarketMath.volatilityMove(annualPercent: vix, days: 30))).font(.title3.weight(.semibold))
                        Text("Square-root-of-time standard deviation approximation, not a forecast or guaranteed interval.").font(.caption)
                    }
                }
                MoneyLensCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Real interest rate").font(.headline)
                        input("Nominal annual rate", value: $rate, range: 0...15)
                        input("Annual inflation", value: $inflation, range: -2...15)
                        Text(String(format: "%.2f%% real rate", MarketMath.realRate(nominalPercent: rate, inflationPercent: inflation))).font(.title3.weight(.semibold))
                        Text("(1 + nominal rate) / (1 + inflation) − 1. Forward-looking real rates require expected inflation.").font(.caption)
                    }
                }
            }
        }.navigationTitle("Scenario lab")
    }
    private func input(_ name: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading) {
            Text("\(name): \(value.wrappedValue.formatted(.number.precision(.fractionLength(1))))%").font(.subheadline)
            Slider(value: value, in: range, step: 0.5).accessibilityLabel(name)
        }
    }
}

private struct APIKeySheet: View {
    @AppStorage("anthropic_api_key") private var storedKey = ""
    @State private var draftKey = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    SecureField("sk-ant-api03-...", text: $draftKey)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(MoneyLensTheme.text)
                        .listRowBackground(Color.white.opacity(0.06))
                } header: {
                    Text("Anthropic API key")
                } footer: {
                    Text("Stored on this device and used only for Anthropic market-briefing requests.")
                }

                Section {
                    Link("Get key at console.anthropic.com", destination: URL(string: "https://console.anthropic.com")!)
                        .font(.system(size: 13))
                        .foregroundStyle(MoneyLensTheme.teal)
                        .listRowBackground(Color.white.opacity(0.06))
                }
            }
            .scrollContentBackground(.hidden)
            .background(MoneyLensTheme.background)
            .navigationTitle("API Settings")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { draftKey = storedKey }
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

