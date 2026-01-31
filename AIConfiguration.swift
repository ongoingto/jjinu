import Foundation

enum AIConfiguration {
    static var apiKey: String? {
        Bundle.main.object(forInfoDictionaryKey: "OPENAI_API_KEY") as? String
    }

    static var baseURL: URL {
        URL(string: "https://api.openai.com/v1/responses")!
    }
}

enum AIServiceError: Error {
    case missingAPIKey
    case invalidResponse
    case decodingFailed
}
