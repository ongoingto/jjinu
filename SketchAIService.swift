import Foundation

struct SketchInput {
    let topic: String
    let axis: String
    let paragraphRoles: [String]
    let evidenceLine: String
}

struct SketchResult: Codable {
    let score: Int
    let missing: [String]
    let fix: [String]
    let betterExample: BetterExample

    struct BetterExample: Codable {
        let topic: String
        let axis: String
        let paragraphRoles: [String]
        let evidenceLine: String
    }
}

struct SketchAIService {
    static var isConfigured: Bool { AIConfiguration.apiKey != nil }

    func grade(input: SketchInput) async throws -> SketchResult {
        let client = OpenAIClient()
        let systemPrompt = """
        You are a grader for structure sketches. Output JSON only.
        """

        let userPrompt = """
        Topic: \(input.topic)
        Axis: \(input.axis)
        ParagraphRoles: \(input.paragraphRoles)
        EvidenceLine: \(input.evidenceLine)

        Output JSON schema (no extra text):
        {
         "score": 0,
         "missing": ["..."],
         "fix": ["수정 지시 1", "수정 지시 2"],
         "betterExample": {"topic":"...", "axis":"...", "paragraphRoles":["..."], "evidenceLine":"..."}
        }
        """

        let jsonText = try await client.fetchJSON(system: systemPrompt, user: userPrompt)
        guard let data = jsonText.data(using: .utf8) else { throw AIServiceError.decodingFailed }
        return try JSONDecoder().decode(SketchResult.self, from: data)
    }
}
