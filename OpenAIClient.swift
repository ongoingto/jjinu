import Foundation

struct OpenAIClient {
    struct Message: Encodable {
        let role: String
        let content: [Content]

        struct Content: Encodable {
            let type: String
            let text: String
        }
    }

    struct ResponseFormat: Encodable {
        let type: String
    }

    struct Request: Encodable {
        let model: String
        let input: [Message]
        let responseFormat: ResponseFormat

        enum CodingKeys: String, CodingKey {
            case model
            case input
            case responseFormat = "response_format"
        }
    }

    struct ResponseEnvelope: Decodable {
        let output: [Output]

        struct Output: Decodable {
            let content: [Content]
        }

        struct Content: Decodable {
            let text: String?
        }
    }

    func fetchJSON(system: String, user: String, model: String = "gpt-4.1-mini") async throws -> String {
        guard let apiKey = AIConfiguration.apiKey else { throw AIServiceError.missingAPIKey }
        var request = URLRequest(url: AIConfiguration.baseURL)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload = Request(
            model: model,
            input: [
                Message(role: "system", content: [.init(type: "input_text", text: system)]),
                Message(role: "user", content: [.init(type: "input_text", text: user)])
            ],
            responseFormat: ResponseFormat(type: "json_object")
        )

        request.httpBody = try JSONEncoder().encode(payload)

        let (data, _) = try await URLSession.shared.data(for: request)
        let envelope = try JSONDecoder().decode(ResponseEnvelope.self, from: data)
        guard let text = envelope.output.first?.content.first?.text else {
            throw AIServiceError.invalidResponse
        }
        return text
    }
}
