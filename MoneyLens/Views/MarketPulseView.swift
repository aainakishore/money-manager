import SwiftUI

struct MarketPulseView: View {
    @StateObject private var market = MarketDataService()
    @StateObject private var news = FinanceNewsService()

    @State private var selectedIndicator: MarketIndicator?
    @State private var showSettings = false
    @AppStorage("anthropic_api_key") private var apiKey = ""

    var body: some View {
        NavigationStack {
            MoneyLensScreen {
                VStack(alignment: .leading, spacing: 10) {
                    refreshHeader
                    liveSection
                    sectionLabel("Macro indicators")
                    referenceSection
                    newsBriefingCard
                }
            }
            .navigationTitle("Market Pulse")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 14) {
                        Button { showSettings = true } label: {
                            Image(systemName: "key.fill")
                                .foregroundStyle(apiKey.isEmpty ? MoneyLensTheme.red : MoneyLensTheme.teal)
                        }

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
            .sheet(isPresented: $showSettings) { APIKeySheet() }
            .sheet(item: $selectedIndicator) { IndicatorDetailSheet(indicator: $0) }
            .task { await market.refreshAll() }
        }
    }

    private var refreshHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text("Live market signals")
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
                ProgressView()
                    .scaleEffect(0.7)
                    .tint(MoneyLensTheme.teal)
            }
        }
        .padding(.bottom, 2)
    }

    private var liveSection: some View {
        let live = market.indicators.filter { $0.yahooSymbol != nil || $0.isFearGreed }
        return VStack(spacing: 8) {
            ForEach(live) { indicator in
                LiveIndicatorCard(indicator: indicator)
                    .onTapGesture { selectedIndicator = indicator }
            }
        }
    }

    private var referenceSection: some View {
        let references = market.indicators.filter { $0.yahooSymbol == nil && !$0.isFearGreed }
        return VStack(spacing: 8) {
            ForEach(references) { indicator in
                ReferenceIndicatorCard(indicator: indicator)
                    .onTapGesture { selectedIndicator = indicator }
            }
        }
    }

    private var newsBriefingCard: some View {
        MoneyLensCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        sectionLabel("AI market briefing")
                        if let date = news.summaryDate {
                            Text("Generated \(RelativeDateTimeFormatter().localizedString(for: date, relativeTo: Date()))")
                                .font(.system(size: 9))
                                .foregroundStyle(MoneyLensTheme.mutedText.opacity(0.55))
                        }
                    }
                    Spacer()
                    generateButton
                }

                if news.isLoading {
                    loadingRow("Searching market news...")
                } else if let error = news.error {
                    infoRow(icon: "info.circle.fill", color: MoneyLensTheme.orange, text: error)
                } else if let summary = news.summary {
                    Text(summary)
                        .font(.system(size: 12))
                        .foregroundStyle(MoneyLensTheme.text.opacity(0.85))
                        .lineSpacing(3.5)
                        .fixedSize(horizontal: false, vertical: true)
                } else if apiKey.isEmpty {
                    infoRow(icon: "key.fill", color: MoneyLensTheme.orange, text: "Tap the key icon to add your Anthropic API key and enable AI briefings.")
                } else {
                    Text("Tap Generate for today's India market briefing.")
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
                Text(news.isLoading ? "Generating..." : (news.summary == nil ? "Generate" : "Refresh"))
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(disabled ? MoneyLensTheme.mutedText : MoneyLensTheme.teal)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(MoneyLensTheme.teal.opacity(disabled ? 0 : 0.12))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(MoneyLensTheme.teal.opacity(disabled ? 0.15 : 0.3), lineWidth: 0.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .disabled(disabled)
    }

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
            Image(systemName: icon)
                .foregroundStyle(color)
                .font(.system(size: 12))
            Text(text)
                .font(.system(size: 11))
                .foregroundStyle(MoneyLensTheme.mutedText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct LiveIndicatorCard: View {
    let indicator: MarketIndicator

    var body: some View {
        MoneyLensCard {
            HStack(spacing: 12) {
                Text(indicator.emoji)
                    .font(.system(size: 20))
                    .frame(width: 40, height: 40)
                    .background(indicator.signal.color.opacity(0.12))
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

                Spacer(minLength: 8)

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
                                .foregroundStyle(indicator.isPositiveChange ? MoneyLensTheme.teal : MoneyLensTheme.red)
                        }
                    }
                }

                Image(systemName: indicator.signal.systemImage)
                    .font(.system(size: 18))
                    .foregroundStyle(indicator.signal.color)
            }
        }
    }
}

private struct ReferenceIndicatorCard: View {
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

private struct IndicatorDetailSheet: View {
    let indicator: MarketIndicator
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            MoneyLensScreen {
                VStack(alignment: .leading, spacing: 12) {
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

                                if indicator.currentValue != nil {
                                    Text(indicator.formattedValue)
                                        .font(.system(size: 26, weight: .bold, design: .rounded))
                                        .foregroundStyle(MoneyLensTheme.text)
                                        .padding(.top, 2)
                                    if !indicator.formattedChange.isEmpty {
                                        Text(indicator.formattedChange)
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(indicator.isPositiveChange ? MoneyLensTheme.teal : MoneyLensTheme.red)
                                    }
                                }
                            }
                        }
                    }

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

                    MoneyLensCard {
                        VStack(alignment: .leading, spacing: 10) {
                            MoneyLensSectionLabel(title: "Reading the signal")

                            SignalRow(icon: "arrow.up.circle.fill", color: MoneyLensTheme.teal, label: "Bullish", text: indicator.bullishCondition)
                            Rectangle().fill(MoneyLensTheme.border).frame(height: 0.5)
                            SignalRow(icon: "arrow.down.circle.fill", color: MoneyLensTheme.red, label: "Bearish", text: indicator.bearishCondition)
                        }
                    }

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
                            .padding(.horizontal, 13)
                            .padding(.vertical, 11)
                            .background(MoneyLensTheme.teal.opacity(0.08))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(MoneyLensTheme.teal.opacity(0.22), lineWidth: 0.5)
                            )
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

private struct SignalRow: View {
    let icon: String
    let color: Color
    let label: String
    let text: String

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

