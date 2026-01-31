import Foundation

enum NetworkClientError: Error {
    case configurationMissing
    case invalidURL
    case requestFailed(statusCode: Int)
    case decodingFailed
}

final class NetworkClient {
    static let shared = NetworkClient()

    private let session: URLSession
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    private init(session: URLSession = .shared) {
        self.session = session
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    func uploadSessions(_ sessions: [StudySession]) async throws {
        guard let baseURL = APIConfiguration.baseURL else { throw NetworkClientError.configurationMissing }
        let url = baseURL.appendingPathComponent("sessions")
        let payload = SessionUploadRequest(sessions: sessions.map(SessionUploadSession.init))
        var request = try makeRequest(url: url, method: "POST")
        request.httpBody = try encoder.encode(payload)
        _ = try await send(request)
    }

    func fetchProfile() async throws -> ProfileSummary {
        guard let baseURL = APIConfiguration.baseURL else { throw NetworkClientError.configurationMissing }
        let url = baseURL.appendingPathComponent("profile")
        let request = try makeRequest(url: url, method: "GET")
        let data = try await send(request)
        return try decoder.decode(ProfileSummary.self, from: data)
    }

    func fetchDailyBriefing() async throws -> DailyBriefing {
        guard let baseURL = APIConfiguration.baseURL else { throw NetworkClientError.configurationMissing }
        let url = baseURL.appendingPathComponent("briefing")
        let request = try makeRequest(url: url, method: "GET")
        let data = try await send(request)
        return try decoder.decode(DailyBriefing.self, from: data)
    }

    func generateReflectionCoach(input: ReflectionCoachInput) async throws -> ReflectionCoachResponse {
        guard let baseURL = APIConfiguration.baseURL else { throw NetworkClientError.configurationMissing }
        let url = baseURL.appendingPathComponent("coach")
        let payload = ReflectionCoachRequest(input: input)
        var request = try makeRequest(url: url, method: "POST")
        request.httpBody = try encoder.encode(payload)
        let data = try await send(request)
        return try decoder.decode(ReflectionCoachResponse.self, from: data)
    }

    private func makeRequest(url: URL, method: String) throws -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token = APIConfiguration.apiToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        request.setValue(userId(), forHTTPHeaderField: "X-User-ID")
        return request
    }

    private func send(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw NetworkClientError.requestFailed(statusCode: -1)
        }
        guard (200..<300).contains(http.statusCode) else {
            throw NetworkClientError.requestFailed(statusCode: http.statusCode)
        }
        return data
    }

    private func userId() -> String {
        let key = "leetcore.userId"
        if let existing = UserDefaults.standard.string(forKey: key) {
            return existing
        }
        let newValue = UUID().uuidString
        UserDefaults.standard.set(newValue, forKey: key)
        return newValue
    }
}
