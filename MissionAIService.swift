import Foundation

struct MissionAIService {
    static var isConfigured: Bool { AIConfiguration.apiKey != nil }

    func generateMissions(payload: ExportPayload, today: Date) async throws -> MissionAIResponse {
        let client = OpenAIClient()
        let payloadData = try JSONEncoder.pretty.encode(payload)
        let payloadText = String(decoding: payloadData, as: UTF8.self)
        let todayText = ISO8601DateFormatter().string(from: today)

        let systemPrompt = """
        You are an assistant that creates daily study missions. Return only JSON that matches the schema.
        """

        let userPrompt = """
        Today: \(todayText)
        RecentSessionsJSON: \(payloadText)

        Output JSON schema (no extra text):
        {
         "core": {"title":"...", "amount":"...", "timeLimitMinutes": 25, "successCriteria":["..."], "isCore": true},
         "option": {"title":"...", "amount":"...", "timeLimitMinutes": 15, "successCriteria":["..."], "isCore": false},
         "rationale": "1문장"
        }
        """

        let jsonText = try await client.fetchJSON(system: systemPrompt, user: userPrompt)
        guard let data = jsonText.data(using: .utf8) else { throw AIServiceError.decodingFailed }
        return try JSONDecoder().decode(MissionAIResponse.self, from: data)
    }
}
