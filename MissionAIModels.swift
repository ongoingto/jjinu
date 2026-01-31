import Foundation

struct MissionPayload: Codable {
    let title: String
    let amount: String
    let timeLimitMinutes: Int
    let successCriteria: [String]
    let isCore: Bool

    func toMission() -> Mission {
        Mission(
            title: title,
            amount: amount,
            timeLimitMinutes: timeLimitMinutes,
            successCriteria: successCriteria,
            isCore: isCore
        )
    }
}

struct MissionAIResponse: Codable {
    let core: MissionPayload
    let option: MissionPayload
    let rationale: String
}
