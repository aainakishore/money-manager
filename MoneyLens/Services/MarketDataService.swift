import Combine
import Foundation

@MainActor
final class MarketDataService: ObservableObject {
    @Published private(set) var indicators = MarketCatalog.indicators
    @Published private(set) var isRefreshing = false
    @Published private(set) var lastRefreshed: Date?
    private let cacheKey = "market-pulse-observations-v2"
    init() {
        if let data = UserDefaults.standard.data(forKey: cacheKey),
           let cache = try? JSONDecoder().decode([String: MarketObservation].self, from: data) {
            for i in indicators.indices { indicators[i].observation = cache[indicators[i].id] }
        }
    }
    func refreshAll() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false; lastRefreshed = Date() }
        let feeds = indicators.filter(\.hasFeed)
        for i in indicators.indices where indicators[i].hasFeed { indicators[i].isLoading = true }
        for start in stride(from: 0, to: feeds.count, by: 4) {
            if Task.isCancelled { break }
            let batch = Array(feeds[start..<min(start + 4, feeds.count)])
            await withTaskGroup(of: FetchResult.self) { group in
                for indicator in batch { group.addTask { await Self.fetch(indicator) } }
                for await result in group {
                    guard let i = indicators.firstIndex(where: { $0.id == result.id }) else { continue }
                    if let observation = result.observation {
                        if let old = indicators[i].observation?.asOf, observation.asOf == nil || observation.asOf! < old {
                            indicators[i].error = "Provider returned an older or undated observation."
                        } else { indicators[i].observation = observation; indicators[i].error = nil }
                    } else { indicators[i].error = result.error }
                    indicators[i].isLoading = false
                }
            }
        }
        for i in indicators.indices { indicators[i].isLoading = false }
        let cache = Dictionary(uniqueKeysWithValues: indicators.compactMap { indicator in
            indicator.observation.map { (indicator.id, $0) }
        })
        if let data = try? JSONEncoder().encode(cache) { UserDefaults.standard.set(data, forKey: cacheKey) }
    }
    private struct FetchResult: Sendable {
        let id: String
        var observation: MarketObservation?
        var error: String?
    }
    nonisolated private static func fetch(_ indicator: MarketIndicator) async -> FetchResult {
        do {
            let url: URL?
            if indicator.isFearGreed { url = URL(string: "https://production.dataviz.cnn.io/index/fearandgreed/graphdata") }
            else if let symbol = indicator.yahooSymbol {
                var parts = URLComponents()
                parts.scheme = "https"; parts.host = "query1.finance.yahoo.com"
                parts.path = "/v8/finance/chart/" + symbol
                parts.queryItems = [URLQueryItem(name: "range", value: "1y"), URLQueryItem(name: "interval", value: "1d")]
                url = parts.url
            } else { url = nil }
            guard let url else { return FetchResult(id: indicator.id, error: "No provider URL") }
            var request = URLRequest(url: url)
            request.timeoutInterval = 15
            request.setValue("MoneyLens/2.0", forHTTPHeaderField: "User-Agent")
            if indicator.isFearGreed { request.setValue("https://www.cnn.com/", forHTTPHeaderField: "Referer") }
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                return FetchResult(id: indicator.id, error: "Provider HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0)")
            }
            let observation = try indicator.isFearGreed ? MarketFeedParser.cnn(data) : MarketFeedParser.yahoo(data)
            return FetchResult(id: indicator.id, observation: observation)
        } catch { return FetchResult(id: indicator.id, error: error.localizedDescription) }
    }
}
