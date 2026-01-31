import Foundation

struct PatternAnalysis: Codable {
    let headline: String
    let topPatterns: [PatternEvidence]
    let next7DaysPlan: [PlanItem]

    struct PatternEvidence: Codable {
        let pattern: String
        let evidence: String
    }

    struct PlanItem: Codable {
        let day: String
        let focus: String
        let drill: String
    }
}

struct PatternAIService {
    static var isConfigured: Bool { AIConfiguration.apiKey != nil }

    func analyze(sessions: [StudySession], today: Date) async throws -> PatternAnalysis {
        let client = OpenAIClient()
        let todayText = ISO8601DateFormatter().string(from: today)
        let sessionsData = try JSONEncoder.pretty.encode(sessions)
        let sessionsText = String(decoding: sessionsData, as: UTF8.self)

        let systemPrompt = """
        You are an analyst that summarizes patterns and proposes a 7-day plan. Output JSON only.
        """

        let userPrompt = """
        Today: \(todayText)
        SessionsJSON: \(sessionsText)

        Output JSON schema (no extra text):
        {
         "headline": "요약 1문장",
         "topPatterns": [
           {"pattern":"...", "evidence":"..."},
           {"pattern":"...", "evidence":"..."}
         ],
         "next7DaysPlan": [
           {"day":"D1", "focus":"...", "drill":"..."},
           {"day":"D2", "focus":"...", "drill":"..."}
         ]
        }
        """

        let jsonText = try await client.fetchJSON(system: systemPrompt, user: userPrompt)
        guard let data = jsonText.data(using: .utf8) else { throw AIServiceError.decodingFailed }
        return try JSONDecoder().decode(PatternAnalysis.self, from: data)
    }
}
