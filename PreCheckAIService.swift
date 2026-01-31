import Foundation

struct PreCheckRecommendation: Codable {
    let condition: String
    let distractor: String
    let goalOneLine: String
}

struct PreCheckAIService {
    static var isConfigured: Bool { AIConfiguration.apiKey != nil }

    func recommend(sessions: [StudySession], today: Date) async throws -> PreCheckRecommendation {
        let client = OpenAIClient()
        let todayText = ISO8601DateFormatter().string(from: today)
        let sessionsData = try JSONEncoder.pretty.encode(sessions)
        let sessionsText = String(decoding: sessionsData, as: UTF8.self)

        let systemPrompt = """
        You recommend a pre-check configuration. Output JSON only.
        """

        let userPrompt = """
        Today: \(todayText)
        RecentSessionsJSON: \(sessionsText)

        Output JSON schema (no extra text):
        {
         "condition": "상|중|하",
         "distractor": "없음|핸드폰|졸림|불안/걱정|잡생각|소음|기타",
         "goalOneLine": "..."
        }
        """

        let jsonText = try await client.fetchJSON(system: systemPrompt, user: userPrompt)
        guard let data = jsonText.data(using: .utf8) else { throw AIServiceError.decodingFailed }
        return try JSONDecoder().decode(PreCheckRecommendation.self, from: data)
    }
}
