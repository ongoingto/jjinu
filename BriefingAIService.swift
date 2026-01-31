import Foundation

struct DailyBriefing: Codable {
    let brief: String
    let dont: String
    let ifCollapse: String
}

struct DailyBriefingSummary: Codable {
    let totalSeconds: Int
    let successRate: Double
    let topStruggle: String
    let topCause: String
    let noteSamples: [String]
    let coreMission: Mission
    let optionMission: Mission

    static func fromSessions(sessions: [StudySession], core: Mission, option: Mission) -> DailyBriefingSummary {
        let recent = sessions.prefix(7)
        let totalSeconds = recent.reduce(0) { $0 + $1.durationSeconds }
        let successRate: Double = {
            guard !recent.isEmpty else { return 0 }
            let wins = recent.filter { $0.success }.count
            return Double(wins) / Double(recent.count)
        }()

        let struggleCounts = Dictionary(grouping: recent, by: { $0.reflection.struggle.rawValue })
        let topStruggle = struggleCounts.max { $0.value.count < $1.value.count }?.key ?? ""
        let causeCounts = Dictionary(grouping: recent, by: { $0.reflection.cause.rawValue })
        let topCause = causeCounts.max { $0.value.count < $1.value.count }?.key ?? ""
        let noteSamples = recent.map { $0.reflection.note }.filter { !$0.isEmpty }.prefix(3).map { $0 }

        return DailyBriefingSummary(
            totalSeconds: totalSeconds,
            successRate: successRate,
            topStruggle: topStruggle,
            topCause: topCause,
            noteSamples: Array(noteSamples),
            coreMission: core,
            optionMission: option
        )
    }
}

struct BriefingAIService {
    static var isConfigured: Bool { AIConfiguration.apiKey != nil }

    func generateBriefing(summary: DailyBriefingSummary, today: Date) async throws -> DailyBriefing {
        let client = OpenAIClient()
        let todayText = ISO8601DateFormatter().string(from: today)
        let summaryData = try JSONEncoder.pretty.encode(summary)
        let summaryText = String(decoding: summaryData, as: UTF8.self)

        let systemPrompt = """
        You are a daily briefing assistant. Output JSON only.
        """

        let userPrompt = """
        Today: \(todayText)
        SummaryJSON: \(summaryText)

        Output JSON schema (no extra text):
        {
         "brief": "오늘의 핵심 1줄",
         "dont": "금지 1줄",
         "ifCollapse": "무너지는 날 플랜 1줄"
        }
        """

        let jsonText = try await client.fetchJSON(system: systemPrompt, user: userPrompt)
        guard let data = jsonText.data(using: .utf8) else { throw AIServiceError.decodingFailed }
        return try JSONDecoder().decode(DailyBriefing.self, from: data)
    }
}
