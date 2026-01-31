import Foundation

struct ReflectionCoachResponse: Codable {
    let nextAction: String
    let avoidAction: String
    let microDrill: MicroDrill

    struct MicroDrill: Codable {
        let title: String
        let minutes: Int
        let steps: [String]
    }
}

struct ReflectionCoachInput {
    let missionTitle: String
    let durationSeconds: Int
    let success: Bool
    let struggleTag: String
    let causeTag: String
    let note: String
    let struggleFrequency: [String: Int]
    let causeFrequency: [String: Int]
}

struct ReflectionAIService {
    static var isConfigured: Bool { AIConfiguration.apiKey != nil }

    func generateCoach(input: ReflectionCoachInput) async throws -> ReflectionCoachResponse {
        let client = OpenAIClient()
        let systemPrompt = """
        You are a coach that returns a single actionable next action and an avoid action. Output JSON only.
        """

        let userPrompt = """
        Mission: \(input.missionTitle)
        DurationSeconds: \(input.durationSeconds)
        Success: \(input.success)
        Struggle: \(input.struggleTag)
        Cause: \(input.causeTag)
        Note: \(input.note)
        RecentStruggleFrequency: \(input.struggleFrequency)
        RecentCauseFrequency: \(input.causeFrequency)

        Output JSON schema (no extra text):
        {
         "nextAction": "한 문장(명령형)",
         "avoidAction": "한 문장(금지형)",
         "microDrill": {"title":"...", "minutes": 5, "steps":["...","..."]}
        }
        """

        let jsonText = try await client.fetchJSON(system: systemPrompt, user: userPrompt)
        guard let data = jsonText.data(using: .utf8) else { throw AIServiceError.decodingFailed }
        return try JSONDecoder().decode(ReflectionCoachResponse.self, from: data)
    }
}
