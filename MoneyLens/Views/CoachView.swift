import SwiftUI

struct CoachView: View {
    @EnvironmentObject private var store: SpendingStore

    @AppStorage("coach_engine_mode") private var engineModeRaw = CoachEngine.deterministic.rawValue
    @AppStorage("coach_local_llm_endpoint") private var localEndpoint = "http://127.0.0.1:8080"
    @AppStorage("coach_local_llm_model") private var localModel = "default_model"
    @AppStorage("coach_memory_enabled") private var memoryEnabled = true
    @AppStorage("coach_strict_numbers_mode") private var strictNumbersMode = true

    @State private var input = ""
    @State private var isSending = false
    @State private var showSettings = false
    @State private var isTestingConnection = false
    @State private var connectionStatus = ""
    @State private var messages: [CoachMessage] = [
        CoachMessage(role: .assistant, text: "Ask me about your spending: weekly food average, on-track status, or why this month changed.")
    ]

    private let coach = AICoachService()
    private let localLLM = LocalLLMService()

    private var engineMode: CoachEngine {
        CoachEngine(rawValue: engineModeRaw) ?? .deterministic
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                modeBar

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 8) {
                        suggestionRow
                            .padding(.bottom, 4)

                        ForEach(messages) { message in
                            MessageBubble(message: message)
                        }
                    }
                    .padding(12)
                }

                HStack(spacing: 8) {
                    TextField("Ask about your spending...", text: $input)
                        .textFieldStyle(.roundedBorder)

                    Button {
                        Task { await send() }
                    } label: {
                        if isSending {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.system(size: 22))
                        }
                    }
                    .disabled(isSending || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding(12)
                .background(MoneyLensTheme.background)
            }
            .navigationTitle("Coach")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings.toggle()
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .foregroundStyle(MoneyLensTheme.teal)
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                coachSettingsSheet
            }
            .background(MoneyLensTheme.background.ignoresSafeArea())
        }
    }

    private var suggestionRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach([
                    "Weekly average on food",
                    "Am I on track this month?",
                    "Why did this month change?",
                    "Recurring charges"
                ], id: \.self) { question in
                    SuggestionChip(text: question) {
                        input = question
                    }
                    .disabled(isSending)
                }
            }
        }
        .accessibilityLabel("Suggested spending questions")
    }

    private var modeBar: some View {
        HStack(spacing: 8) {
            Text("Mode")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(MoneyLensTheme.mutedText)

            Picker("Coach mode", selection: $engineModeRaw) {
                ForEach(CoachEngine.allCases, id: \.rawValue) { mode in
                    Text(mode.label).tag(mode.rawValue)
                }
            }
            .pickerStyle(.segmented)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private var coachSettingsSheet: some View {
        NavigationStack {
            Form {
                Section("Local LLM") {
                    TextField("Endpoint", text: $localEndpoint)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Model", text: $localModel)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Text("Use base URL like http://192.168.1.45:8080 or full /v1 endpoint.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Button {
                        Task { await testConnection() }
                    } label: {
                        HStack {
                            if isTestingConnection {
                                ProgressView().controlSize(.small)
                            }
                            Text(isTestingConnection ? "Testing..." : "Test connection")
                        }
                    }
                    .disabled(isTestingConnection)

                    if !connectionStatus.isEmpty {
                        Text(connectionStatus)
                            .font(.caption)
                            .foregroundStyle(connectionStatus.hasPrefix("Connected") ? .green : .orange)
                    }
                }

                Section("Current mode") {
                    Text(engineMode == .deterministic
                         ? "Deterministic: fully offline, no network needed."
                         : "Local LLM: calls your OpenAI-compatible server on local network.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Memory modes") {
                    Toggle("Short-term session memory", isOn: $memoryEnabled)
                    Toggle("Strict numbers from data only", isOn: $strictNumbersMode)
                    Text("Strict mode asks the coach to avoid unsupported claims and stick to local numbers.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Coach Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showSettings = false }
                }
            }
        }
    }

    private func send() async {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isSending else { return }

        isSending = true
        defer { isSending = false }

        messages.append(CoachMessage(role: .user, text: trimmed))
        input = ""

        switch engineMode {
        case .deterministic:
            let reply = coach.answer(trimmed, transactions: store.expenseTransactions, analyzer: store.analyzer)
            messages.append(CoachMessage(role: .assistant, text: reply))
        case .localLLM:
            let fallback = coach.answer(trimmed, transactions: store.expenseTransactions, analyzer: store.analyzer)
            do {
                let history = memoryEnabled
                    ? messages.suffix(8).map { LocalLLMService.ChatMessage(role: $0.role.rawValue, content: $0.text) }
                    : []
                let payload = [LocalLLMService.ChatMessage(role: "system", content: makeSystemPrompt())] + history
                let reply = try await localLLM.ask(endpoint: localEndpoint, model: localModel, messages: payload)
                messages.append(CoachMessage(role: .assistant, text: reply))
            } catch {
                let message = "Local LLM unavailable (\(error.localizedDescription)). Fallback: \(fallback)"
                messages.append(CoachMessage(role: .assistant, text: message))
            }
        }
    }

    private func testConnection() async {
        isTestingConnection = true
        defer { isTestingConnection = false }

        do {
            let models = try await localLLM.testConnection(endpoint: localEndpoint)
            if models.isEmpty {
                connectionStatus = "Connected, but server returned no models."
            } else {
                connectionStatus = "Connected. Models: \(models.prefix(3).joined(separator: ", "))"
            }
        } catch {
            connectionStatus = "Connection failed: \(error.localizedDescription)"
        }
    }

    private func makeSystemPrompt() -> String {
        let monthTotal = store.analyzer.monthlyTotal(for: store.expenseTransactions, containing: Date())
        let recurring = store.recurringCharges.prefix(5).map { "\($0.merchant): ~\(AppFormatters.currency($0.averageAmount))" }
        let topMerchants = store.merchantBreakdown.prefix(5).map { "\($0.merchant): \(AppFormatters.currency($0.amount))" }

        return """
        You are MoneyLens Coach. Answer user questions about their personal spend data only.
        Keep answers concise and actionable, usually under 140 words.
        If uncertain, say so clearly.
        \(strictNumbersMode ? "Only use values that can be derived from provided data. If unknown, explicitly say unknown." : "")

        Current month total: \(AppFormatters.currency(monthTotal))
        Top merchants: \(topMerchants.joined(separator: "; "))
        Recurring signals: \(recurring.joined(separator: "; "))
        """
    }
}

private enum CoachEngine: String, CaseIterable {
    case deterministic
    case localLLM

    var label: String {
        switch self {
        case .deterministic: return "Deterministic"
        case .localLLM: return "Local LLM"
        }
    }
}

private struct MessageBubble: View {
    var message: CoachMessage

    var body: some View {
        HStack {
            if message.role == .assistant {
                bubble
                Spacer(minLength: 24)
            } else {
                Spacer(minLength: 24)
                bubble
            }
        }
    }

    private var bubble: some View {
        Text(message.text)
            .font(.system(size: 12))
            .foregroundStyle(MoneyLensTheme.text)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(message.role == .assistant ? Color.white.opacity(0.08) : MoneyLensTheme.teal.opacity(0.22))
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

private struct SuggestionChip: View {
    var text: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.system(size: 10, weight: .semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.08))
                .foregroundStyle(MoneyLensTheme.text)
                .clipShape(Capsule())
        }
    }
}

private struct CoachMessage: Identifiable {
    enum Role: String { case user, assistant }
    let id = UUID()
    let role: Role
    let text: String
}
