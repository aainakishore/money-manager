import Foundation

/// OpenAI-compatible local LLM client, intended for servers like MLX-LM.
struct LocalLLMService {
    struct ChatMessage: Codable {
        var role: String
        var content: String
    }

    private struct ChatRequest: Codable {
        var model: String
        var messages: [ChatMessage]
        var max_tokens: Int
        var temperature: Double
    }

    private struct ChatResponse: Codable {
        struct Choice: Codable {
            struct Message: Codable {
                var content: String
            }
            var message: Message
        }
        var choices: [Choice]
    }

    private struct ModelsResponse: Codable {
        struct ModelInfo: Codable {
            var id: String
        }
        var data: [ModelInfo]
    }

    func testConnection(endpoint: String) async throws -> [String] {
        let url = try buildModelsURL(from: endpoint)

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 12

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200 ... 299).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw LocalLLMError.httpError(text)
        }

        let parsed = try JSONDecoder().decode(ModelsResponse.self, from: data)
        return parsed.data.map(\.id)
    }

    func ask(
        endpoint: String,
        model: String,
        systemPrompt: String,
        userPrompt: String,
        maxTokens: Int = 320,
        temperature: Double = 0.3
    ) async throws -> String {
        try await ask(
            endpoint: endpoint,
            model: model,
            messages: [
                ChatMessage(role: "system", content: systemPrompt),
                ChatMessage(role: "user", content: userPrompt)
            ],
            maxTokens: maxTokens,
            temperature: temperature
        )
    }

    func ask(
        endpoint: String,
        model: String,
        messages: [ChatMessage],
        maxTokens: Int = 320,
        temperature: Double = 0.3
    ) async throws -> String {
        let url = try buildChatURL(from: endpoint)

        let body = ChatRequest(
            model: model,
            messages: messages,
            max_tokens: maxTokens,
            temperature: temperature
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 45
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200 ... 299).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw LocalLLMError.httpError(text)
        }

        let parsed = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let text = parsed.choices.first?.message.content.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else {
            throw LocalLLMError.emptyResponse
        }
        return text
    }

    private func buildChatURL(from endpoint: String) throws -> URL {
        let trimmed = endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw LocalLLMError.invalidEndpoint }

        guard var components = URLComponents(string: trimmed) else {
            throw LocalLLMError.invalidEndpoint
        }

        // If user provides host only (e.g. http://192.168.1.45:8080), route to /v1/chat/completions.
        // If path already ends with completions, keep as-is.
        let currentPath = components.path
        if !currentPath.hasSuffix("/chat/completions") {
            if currentPath.isEmpty || currentPath == "/" {
                components.path = "/v1/chat/completions"
            } else if currentPath.hasSuffix("/v1") {
                components.path = currentPath + "/chat/completions"
            } else {
                components.path = currentPath + "/v1/chat/completions"
            }
        }

        guard let url = components.url else {
            throw LocalLLMError.invalidEndpoint
        }
        return url
    }

    private func buildModelsURL(from endpoint: String) throws -> URL {
        let trimmed = endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw LocalLLMError.invalidEndpoint }

        guard var components = URLComponents(string: trimmed) else {
            throw LocalLLMError.invalidEndpoint
        }

        let currentPath = components.path
        if !currentPath.hasSuffix("/models") {
            if currentPath.isEmpty || currentPath == "/" {
                components.path = "/v1/models"
            } else if currentPath.hasSuffix("/v1") {
                components.path = currentPath + "/models"
            } else {
                components.path = currentPath + "/v1/models"
            }
        }

        guard let url = components.url else {
            throw LocalLLMError.invalidEndpoint
        }
        return url
    }
}

enum LocalLLMError: LocalizedError {
    case invalidEndpoint
    case emptyResponse
    case httpError(String)

    var errorDescription: String? {
        switch self {
        case .invalidEndpoint:
            return "Invalid local LLM endpoint."
        case .emptyResponse:
            return "Local LLM returned an empty response."
        case .httpError(let message):
            return "Local LLM request failed: \(message)"
        }
    }
}

