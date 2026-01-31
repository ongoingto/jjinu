import Foundation

struct SessionUploadRequest: Codable {
    let sessions: [SessionUploadSession]
}

struct SessionUploadSession: Codable {
    let startedAt: Date
    let durationSeconds: Int
    let success: Bool
    let mission: SessionMissionDTO
    let preCheck: SessionPreCheckDTO
    let reflection: SessionReflectionDTO

    init(_ session: StudySession) {
        startedAt = session.startedAt
        durationSeconds = session.durationSeconds
        success = session.success
        mission = SessionMissionDTO(mission: session.mission)
        preCheck = SessionPreCheckDTO(preCheck: session.preCheck)
        reflection = SessionReflectionDTO(reflection: session.reflection)
    }
}

struct SessionMissionDTO: Codable {
    let title: String
    let isCore: Bool
    let timeLimitMinutes: Int

    init(mission: Mission) {
        title = mission.title
        isCore = mission.isCore
        timeLimitMinutes = mission.timeLimitMinutes
    }
}

struct SessionPreCheckDTO: Codable {
    let condition: String
    let distractor: String
    let goalOneLine: String

    init(preCheck: PreCheck) {
        condition = preCheck.condition.rawValue
        distractor = preCheck.distractor
        goalOneLine = preCheck.goalOneLine
    }
}

struct SessionReflectionDTO: Codable {
    let struggle: String
    let cause: String
    let note: String

    init(reflection: Reflection) {
        struggle = reflection.struggle.rawValue
        cause = reflection.cause.rawValue
        note = reflection.note
    }
}

struct ProfileSummary: Codable {
    let days: Int
    let totalSeconds: Int
    let successRate: Double
    let topStruggle: [TagCount]
    let topCause: [TagCount]
}

struct TagCount: Codable {
    let tag: String
    let count: Int
}

struct ReflectionCoachRequest: Codable {
    let input: ReflectionCoachInputDTO

    init(input: ReflectionCoachInput) {
        self.input = ReflectionCoachInputDTO(input: input)
    }
}

struct ReflectionCoachInputDTO: Codable {
    let missionTitle: String
    let durationSeconds: Int
    let success: Bool
    let struggleTag: String
    let causeTag: String
    let note: String
    let struggleFrequency: [String: Int]
    let causeFrequency: [String: Int]

    init(input: ReflectionCoachInput) {
        missionTitle = input.missionTitle
        durationSeconds = input.durationSeconds
        success = input.success
        struggleTag = input.struggleTag
        causeTag = input.causeTag
        note = input.note
        struggleFrequency = input.struggleFrequency
        causeFrequency = input.causeFrequency
    }
}
