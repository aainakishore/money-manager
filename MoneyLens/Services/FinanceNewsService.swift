import Combine
import Foundation

@MainActor
final class FinanceNewsService: ObservableObject {
    @Published private(set) var summary: String?
    @Published private(set) var summaryDate: Date?
    @Published private(set) var isLoading = false
    @Published private(set) var error: String?

    private let apiKeyDefaultsKey = "anthropic_api_key"

    func fetchDailySummary() async {
        let key = (UserDefaults.standard.string(forKey: apiKeyDefaultsKey) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else {
            error = "Add your Anthropic API key (tap key icon) to enable AI briefings."
            return
        }

        isLoading = true
        error = nil

        let today = DateFormatter.localizedString(from: Date(), dateStyle: .long, timeStyle: .none)
        let prompt = """
        Today is \(today). You are a financial analyst focused on India.

        Write a concise market briefing with these headings:
        1) Indian indices: Nifty and Sensex direction with key drivers.
        2) Macro/RBI: key inflation, policy, or liquidity updates.
        3) Global triggers: US markets, crude, dollar index, China.
        4) Sectoral watch: one or two sectors moving and why.
        5) Data on radar: one upcoming release this week.

        Keep under 280 words, use bullet points, and include key numbers.
        Start with: [India Market Briefing - \(today)]
        """

        let body: [String: Any] = [
            "model": "claude-sonnet-4-6",
            "max_tokens": 1024,
            "tools": [
                ["type": "web_search_20250305", "name": "web_search"]
            ],
            "messages": [
                ["role": "user", "content": prompt]
            ]
        ]

        guard let url = URL(string: "https://api.anthropic.com/v1/messages"),
              let data = try? JSONSerialization.data(withJSONObject: body) else {
            error = "Could not build request."
            isLoading = false
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = data
        request.timeoutInterval = 90
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(key, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("web-search-2025-03-05", forHTTPHeaderField: "anthropic-beta")

        do {
            let (responseData, response) = try await URLSession.shared.data(for: request)

            if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                let raw = String(data: responseData, encoding: .utf8) ?? "Unknown"
                error = "API error \(http.statusCode): \(raw.prefix(160))"
                isLoading = false
                return
            }

            if let json = try? JSONSerialization.jsonObject(with: responseData) as? [String: Any],
               let content = json["content"] as? [[String: Any]] {
                let text = content
                    .filter { $0["type"] as? String == "text" }
                    .compactMap { $0["text"] as? String }
                    .joined(separator: "\n")
                    .trimmingCharacters(in: .whitespacesAndNewlines)

                if text.isEmpty {
                    error = "No text returned - check API key and retry."
                } else {
                    summary = text
                    summaryDate = Date()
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

