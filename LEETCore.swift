//
//  LEETCore.swift
//  leet_second
//
//  Generated for copy/paste convenience.
//

import SwiftUI
import Foundation
import UniformTypeIdentifiers
import Combine
#if canImport(UIKit)
import UIKit
#endif

// NOTE: If your project already has an @main App (e.g., leet_secondApp),
// remove the @main below or remove the other @main to avoid duplicate entry points.

@main
struct LEETCoreApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

// MARK: - Root

struct RootView: View {
    @StateObject private var store = AppStore()

    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("홈", systemImage: "house") }

            StudyView()
                .tabItem { Label("학습", systemImage: "timer") }

            LogView()
                .tabItem { Label("기록", systemImage: "list.bullet") }

            InsightsView()
                .tabItem { Label("분석", systemImage: "chart.bar") }

            SketchView()
                .tabItem { Label("스케치", systemImage: "square.and.pencil") }

            TagsView()
                .tabItem { Label("태그", systemImage: "tag") }

            AboutView()
                .tabItem { Label("도움말", systemImage: "info.circle") }
        }
        .environmentObject(store)
    }
}

// MARK: - ContentView Bridge

/// Use this in your @main App if it expects a ContentView entry point.
struct ContentView: View {
    var body: some View {
        RootView()
    }
}

// MARK: - Models

enum ConditionLevel: String, Codable, CaseIterable, Identifiable {
    case high = "상"
    case mid = "중"
    case low = "하"

    var id: String { rawValue }
}

struct PreCheck: Codable, Equatable {
    var condition: ConditionLevel = .mid
    var goalOneLine: String = ""
    var distractor: String = "없음"

    static let distractorOptions = ["없음", "핸드폰", "졸림", "불안/걱정", "잡생각", "소음", "기타"]
}

struct Mission: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var title: String
    var amount: String
    var timeLimitMinutes: Int
    var successCriteria: [String]
    var isCore: Bool

    static func placeholderCore() -> Mission {
        Mission(
            title: "언어이해 구조 스케치 1지문",
            amount: "지문 1개",
            timeLimitMinutes: 25,
            successCriteria: ["주제 1문장", "대립축/관점 1개", "문단 기능 3줄 요약"],
            isCore: true
        )
    }

    static func placeholderOption() -> Mission {
        Mission(
            title: "조건문 표지어 체크 10문항",
            amount: "문항 10개",
            timeLimitMinutes: 15,
            successCriteria: ["표지어 밑줄", "조건-결과 분리", "대우 2개 작성"],
            isCore: false
        )
    }
}

enum StruggleTag: String, Codable, CaseIterable, Identifiable {
    case missingCondition = "조건누락"
    case subjectConfusion = "주체혼동"
    case timeShortage = "시간부족"
    case weakEvidence = "근거미확인"
    case optionFixation = "선지과몰입"
    case structureNotFixed = "지문구조미고정"
    case termConfusion = "용어혼동"

    var id: String { rawValue }
}

enum CauseTag: String, Codable, CaseIterable, Identifiable {
    case speedReading = "속독"
    case lowFocus = "집중저하"
    case missedMarkers = "표지어미탐지"
    case wrongType = "유형오판"
    case poorMemo = "메모부족"
    case badPacing = "시간배분실패"

    var id: String { rawValue }
}

struct Reflection: Codable, Equatable {
    var struggle: StruggleTag = .missingCondition
    var cause: CauseTag = .missedMarkers
    var note: String = ""
}

struct StudySession: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var startedAt: Date
    var durationSeconds: Int
    var mission: Mission
    var preCheck: PreCheck
    var reflection: Reflection
    var success: Bool
    var aiNotes: [String] = []
}

struct TagConfig: Codable, Equatable {
    var struggleTags: [String] = StruggleTag.allCases.map { $0.rawValue }
    var causeTags: [String] = CauseTag.allCases.map { $0.rawValue }
}

// MARK: - Store

@MainActor
final class AppStore: ObservableObject {
    @Published var sessions: [StudySession] = []
    @Published var tagConfig: TagConfig = TagConfig()

    @Published var todayCoreMission: Mission = .placeholderCore()
    @Published var todayOptionMission: Mission = .placeholderOption()
    @Published var todayGeneratedDate: Date? = nil

    @Published var activePreCheck: PreCheck = PreCheck()
    @Published var activeMission: Mission? = nil

    @Published var dailyBriefing: DailyBriefing? = nil
    @Published var dailyBriefingDate: Date? = nil
    @Published var patternAnalysis: PatternAnalysis? = nil
    @Published var patternAnalysisDate: Date? = nil

    private let storage = Storage()

    init() {
        load()
        refreshDailyMissionsIfNeeded()
    }

    func load() {
        if let loaded: [StudySession] = storage.load(key: .sessions) {
            sessions = loaded
        }
        if let loaded: TagConfig = storage.load(key: .tagConfig) {
            tagConfig = loaded
        }
        if let core: Mission = storage.load(key: .todayCoreMission) {
            todayCoreMission = core
        }
        if let opt: Mission = storage.load(key: .todayOptionMission) {
            todayOptionMission = opt
        }
        todayGeneratedDate = storage.load(key: .todayGeneratedDate)
        dailyBriefing = storage.load(key: .dailyBriefing)
        dailyBriefingDate = storage.load(key: .dailyBriefingDate)
        patternAnalysis = storage.load(key: .patternAnalysis)
        patternAnalysisDate = storage.load(key: .patternAnalysisDate)
    }

    func save() {
        storage.save(sessions, key: .sessions)
        storage.save(tagConfig, key: .tagConfig)
        storage.save(todayCoreMission, key: .todayCoreMission)
        storage.save(todayOptionMission, key: .todayOptionMission)
        storage.save(todayGeneratedDate, key: .todayGeneratedDate)
        storage.save(dailyBriefing, key: .dailyBriefing)
        storage.save(dailyBriefingDate, key: .dailyBriefingDate)
        storage.save(patternAnalysis, key: .patternAnalysis)
        storage.save(patternAnalysisDate, key: .patternAnalysisDate)
    }

    func addSession(_ session: StudySession) {
        sessions.insert(session, at: 0)
        save()
        refreshDailyMissionsIfNeeded(force: true)
        Task { [weak self] in
            await self?.uploadSessionIfPossible(session)
        }
    }

    func refreshDailyMissionsIfNeeded(force: Bool = false) {
        let today = Calendar.current.startOfDay(for: Date())
        let isSameDay: Bool = {
            guard let d = todayGeneratedDate else { return false }
            return Calendar.current.isDate(d, inSameDayAs: today)
        }()

        if force || !isSameDay {
            let fallback = DailyMissionEngine().generate(sessions: sessions, today: today)
            todayCoreMission = fallback.core
            todayOptionMission = fallback.option
            todayGeneratedDate = today
            save()

            Task { [weak self] in
                await self?.generateDailyMissionsAI(today: today)
            }
        }
    }

    func appendAINoteToLatestSession(_ note: String) {
        guard !note.isEmpty else { return }
        guard let index = sessions.indices.first else { return }
        sessions[index].aiNotes.append(note)
        save()
    }

    func generateDailyBriefing(force: Bool = false) async {
        let today = Calendar.current.startOfDay(for: Date())
        let isSameDay = dailyBriefingDate.map { Calendar.current.isDate($0, inSameDayAs: today) } ?? false
        guard force || !isSameDay else { return }

        do {
            let briefing = try await NetworkClient.shared.fetchDailyBriefing()
            dailyBriefing = briefing
            dailyBriefingDate = today
            save()
            return
        } catch {
            // Fall through to local AI fallback.
        }

        guard BriefingAIService.isConfigured else { return }
        do {
            let summary = DailyBriefingSummary.fromSessions(
                sessions: sessions,
                core: todayCoreMission,
                option: todayOptionMission
            )
            let result = try await BriefingAIService().generateBriefing(summary: summary, today: today)
            dailyBriefing = result
            dailyBriefingDate = today
            save()
        } catch {
            dailyBriefing = nil
            dailyBriefingDate = nil
        }
    }

    func generatePatternAnalysis(force: Bool = false) async {
        let today = Calendar.current.startOfDay(for: Date())
        let isSameDay = patternAnalysisDate.map { Calendar.current.isDate($0, inSameDayAs: today) } ?? false
        guard force || !isSameDay else { return }

        guard PatternAIService.isConfigured else { return }
        do {
            let recent14 = recentSessions(days: 14)
            let result = try await PatternAIService().analyze(sessions: recent14, today: today)
            patternAnalysis = result
            patternAnalysisDate = today
            save()
        } catch {
            patternAnalysis = nil
            patternAnalysisDate = nil
        }
    }

    private func recentSessions(days: Int) -> [StudySession] {
        let from = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        return sessions.filter { $0.startedAt >= from }
    }

    private func generateDailyMissionsAI(today: Date) async {
        guard MissionAIService.isConfigured else { return }
        do {
            let payload = ExportPayload(
                exportedAt: Date(),
                sessions: Array(sessions.prefix(30)),
                tagConfig: tagConfig
            )
            let result = try await MissionAIService().generateMissions(payload: payload, today: today)
            todayCoreMission = result.core.toMission()
            todayOptionMission = result.option.toMission()
            todayGeneratedDate = today
            save()
        } catch {
            // Keep fallback values.
        }
    }

    private func uploadSessionIfPossible(_ session: StudySession) async {
        do {
            try await NetworkClient.shared.uploadSessions([session])
        } catch {
            // No-op: keep local session even if upload fails.
        }
    }

    func exportJSONData() throws -> Data {
        let payload = ExportPayload(
            exportedAt: Date(),
            sessions: sessions,
            tagConfig: tagConfig
        )
        return try JSONEncoder.pretty.encode(payload)
    }

    func importJSONData(_ data: Data) throws {
        let payload = try JSONDecoder.iso.decode(ExportPayload.self, from: data)
        sessions = payload.sessions
        tagConfig = payload.tagConfig
        save()
        refreshDailyMissionsIfNeeded(force: true)
    }
}

struct ExportPayload: Codable {
    var exportedAt: Date
    var sessions: [StudySession]
    var tagConfig: TagConfig
}

final class Storage {
    enum Key: String {
        case sessions
        case tagConfig
        case todayCoreMission
        case todayOptionMission
        case todayGeneratedDate
        case dailyBriefing
        case dailyBriefingDate
        case patternAnalysis
        case patternAnalysisDate
    }

    func save<T: Codable>(_ value: T, key: Key) {
        do {
            let data = try JSONEncoder().encode(value)
            UserDefaults.standard.set(data, forKey: key.rawValue)
        } catch {
            print("Save error:", error)
        }
    }

    func load<T: Codable>(key: Key) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key.rawValue) else { return nil }
        do {
            return try JSONDecoder.iso.decode(T.self, from: data)
        } catch {
            print("Load error:", error)
            return nil
        }
    }
}

extension JSONEncoder {
    static var pretty: JSONEncoder {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        enc.dateEncodingStrategy = .iso8601
        return enc
    }
}

extension JSONDecoder {
    static var iso: JSONDecoder {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        return dec
    }
}

// MARK: - Daily Mission Engine

struct DailyMissionEngine {
    struct Result {
        let core: Mission
        let option: Mission
    }

    func generate(sessions: [StudySession], today: Date) -> Result {
        let recent = sessions.prefix(30)
        let last14 = filterLastDays(Array(recent), days: 14)
        let last3 = filterLastDays(Array(recent), days: 3)

        let successRate14 = rate(last14)
        let topStruggle = topStruggleTag(last14)

        let collapse = rate(last3) < 0.5 && last3.count >= 2

        var core = Mission.placeholderCore()
        var option = Mission.placeholderOption()

        if collapse {
            core = Mission(
                title: "구조 스케치 ‘최소 버전’ 1지문",
                amount: "지문 1개",
                timeLimitMinutes: 20,
                successCriteria: ["주제 1문장", "대립축 1개", "결론/함의 1문장"],
                isCore: true
            )
        }

        if let s = topStruggle {
            switch s {
            case "조건누락":
                option = Mission(
                    title: "조건문 표지어 체크 훈련",
                    amount: "문항 10개",
                    timeLimitMinutes: 15,
                    successCriteria: ["표지어 밑줄", "조건/결과 분리", "대우 2개 작성"],
                    isCore: false
                )
            case "주체혼동":
                option = Mission(
                    title: "주체/대상 추적 훈련",
                    amount: "지문 1개 + 문항 5개",
                    timeLimitMinutes: 20,
                    successCriteria: ["대명사/지시어 표시", "주체 변환 지점 체크", "선지 주체 일치 확인"],
                    isCore: false
                )
            case "시간부족":
                option = Mission(
                    title: "시간배분 리허설",
                    amount: "문항 12개",
                    timeLimitMinutes: 12,
                    successCriteria: ["10초 내 유형 태깅", "정답근거 줄 1개 찾기", "막히면 즉시 패스"],
                    isCore: false
                )
            default:
                break
            }
        }

        if successRate14 >= 0.75 && !collapse {
            core = Mission(
                title: "언어이해 구조 스케치 2지문",
                amount: "지문 2개",
                timeLimitMinutes: 50,
                successCriteria: ["각 지문 주제 1문장", "대립축/관점 1개", "문단 기능 3줄 요약"],
                isCore: true
            )
        }

        return Result(core: core, option: option)
    }

    private func filterLastDays(_ sessions: [StudySession], days: Int) -> [StudySession] {
        let from = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        return sessions.filter { $0.startedAt >= from }
    }

    private func rate(_ sessions: [StudySession]) -> Double {
        guard !sessions.isEmpty else { return 0.0 }
        let wins = sessions.filter { $0.success }.count
        return Double(wins) / Double(sessions.count)
    }

    private func topStruggleTag(_ sessions: [StudySession]) -> String? {
        var freq: [String: Int] = [:]
        for s in sessions {
            let key = s.reflection.struggle.rawValue
            freq[key, default: 0] += 1
        }
        return freq.sorted { $0.value > $1.value }.first?.key
    }
}

// MARK: - Home

struct HomeView: View {
    @EnvironmentObject var store: AppStore
    @State private var goStudy = false
    @State private var useOption = false
    @State private var isBriefingLoading = false
    @State private var briefingError: String? = nil
    private var briefingAvailable: Bool { APIConfiguration.baseURL != nil || BriefingAIService.isConfigured }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if briefingAvailable {
                        briefingSection
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("오늘의 미션")
                            .font(.title2).bold()

                        MissionCard(mission: store.todayCoreMission, badge: "핵심")
                        MissionCard(mission: store.todayOptionMission, badge: "옵션")
                    }

                    Toggle("옵션 미션으로 시작", isOn: $useOption)
                        .padding()
                        .background(.thinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))

                    Button {
                        store.activeMission = useOption ? store.todayOptionMission : store.todayCoreMission
                        goStudy = true
                    } label: {
                        Text("오늘 시작")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.borderedProminent)

                    Button("미션 새로 생성(강제)") {
                        store.refreshDailyMissionsIfNeeded(force: true)
                    }
                    .buttonStyle(.bordered)
                }
                .padding()
            }
            .navigationTitle("LEET Core")
            .navigationDestination(isPresented: $goStudy) {
                StudyView(preselectedMission: useOption ? store.todayOptionMission : store.todayCoreMission)
            }
            .task {
                await refreshBriefingIfNeeded()
            }
        }
    }

    private var briefingSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Daily Briefing")
                    .font(.headline)
                Spacer()
                Button("새로고침") {
                    Task { await refreshBriefing(force: true) }
                }
                .buttonStyle(.bordered)
            }

            if isBriefingLoading {
                ProgressView("브리핑 생성 중...")
            } else if let briefing = store.dailyBriefing {
                DailyBriefingCard(briefing: briefing)
            } else if let briefingError {
                Text(briefingError)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Button("AI 브리핑 생성") {
                    Task { await refreshBriefing(force: true) }
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func refreshBriefingIfNeeded() async {
        guard store.dailyBriefing == nil else { return }
        await refreshBriefing(force: false)
    }

    private func refreshBriefing(force: Bool) async {
        isBriefingLoading = true
        briefingError = nil
        await store.generateDailyBriefing(force: force)
        if store.dailyBriefing == nil {
            briefingError = "브리핑을 생성할 수 없습니다."
        }
        isBriefingLoading = false
    }
}

private struct DailyBriefingCard: View {
    let briefing: DailyBriefing

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("핵심: \(briefing.brief)")
            Text("금지: \(briefing.dont)")
            Text("무너지는 날: \(briefing.ifCollapse)")
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
    }
}

private struct MissionCard: View {
    let mission: Mission
    let badge: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(badge)
                    .font(.caption).bold()
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())

                Spacer()

                Text("\(mission.timeLimitMinutes)분")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(mission.title)
                .font(.headline)

            Text(mission.amount)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 6) {
                ForEach(mission.successCriteria, id: \.self) { item in
                    HStack(alignment: .top) {
                        Text("•")
                        Text(item)
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Study

struct StudyView: View {
    @EnvironmentObject var store: AppStore
    var preselectedMission: Mission? = nil

    @State private var phase: Phase = .precheck
    @State private var selectedMinutes: Int = 25
    @State private var remaining: Int = 25 * 60
    @State private var isRunning = false
    @State private var timer: Timer? = nil
    @State private var isPreCheckLoading = false
    @State private var preCheckError: String? = nil

    @State private var preCheck = PreCheck()
    @State private var mission: Mission = .placeholderCore()

    @State private var startedAt: Date? = nil
    @State private var goReflection = false

    enum Phase { case precheck, timer }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                if phase == .precheck {
                    PreCheckCard(preCheck: $preCheck)

                    MissionPickCard(selected: $mission, core: store.todayCoreMission, option: store.todayOptionMission)

                    if PreCheckAIService.isConfigured {
                        Button {
                            Task { await fillPreCheckAI() }
                        } label: {
                            if isPreCheckLoading {
                                ProgressView()
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            } else {
                                Text("AI로 추천 채우기")
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }
                        }
                        .buttonStyle(.bordered)

                        if let preCheckError {
                            Text(preCheckError)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Button {
                        startedAt = Date()
                        selectedMinutes = mission.timeLimitMinutes
                        remaining = selectedMinutes * 60
                        phase = .timer
                    } label: {
                        Text("타이머 시작")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.borderedProminent)

                } else {
                    TimerCard(remaining: remaining, minutesPreset: selectedMinutes)

                    HStack(spacing: 10) {
                        Button(isRunning ? "일시정지" : "시작") {
                            toggleTimer()
                        }
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .buttonStyle(.borderedProminent)

                        Button("리셋") {
                            stopTimer()
                            remaining = selectedMinutes * 60
                        }
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .buttonStyle(.bordered)
                    }

                    Button("세션 종료 → 회고") {
                        finishSession()
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .buttonStyle(.bordered)
                }

                Spacer(minLength: 0)
            }
            .padding()
            .navigationTitle("학습")
            .navigationDestination(isPresented: $goReflection) {
                ReflectionView(
                    startedAt: startedAt ?? Date(),
                    durationSeconds: durationSoFar(),
                    mission: mission,
                    preCheck: preCheck
                )
            }
            .onAppear {
                mission = preselectedMission ?? store.activeMission ?? store.todayCoreMission
                selectedMinutes = mission.timeLimitMinutes
                remaining = selectedMinutes * 60
            }
            .onDisappear {
                stopTimer()
            }
        }
    }

    private func toggleTimer() {
        if isRunning { stopTimer(); return }
        isRunning = true
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if remaining > 0 {
                remaining -= 1
            } else {
                stopTimer()
            }
        }
    }

    private func stopTimer() {
        isRunning = false
        timer?.invalidate()
        timer = nil
    }

    private func durationSoFar() -> Int {
        guard let startedAt else { return 0 }
        return max(0, Int(Date().timeIntervalSince(startedAt)))
    }

    private func finishSession() {
        stopTimer()
        goReflection = true
    }

    private func fillPreCheckAI() async {
        isPreCheckLoading = true
        preCheckError = nil
        do {
            let recent = Array(store.sessions.prefix(10))
            let rec = try await PreCheckAIService().recommend(sessions: recent, today: Date())
            if let condition = ConditionLevel(rawValue: rec.condition) {
                preCheck.condition = condition
            }
            preCheck.distractor = rec.distractor
            preCheck.goalOneLine = rec.goalOneLine
        } catch {
            preCheckError = "AI 추천을 불러오지 못했습니다."
        }
        isPreCheckLoading = false
    }
}

private struct PreCheckCard: View {
    @Binding var preCheck: PreCheck

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Pre-check")
                .font(.headline)

            Picker("컨디션", selection: $preCheck.condition) {
                ForEach(ConditionLevel.allCases) { c in
                    Text(c.rawValue).tag(c)
                }
            }
            .pickerStyle(.segmented)

            TextField("오늘 목표(1줄)", text: $preCheck.goalOneLine)
                .textFieldStyle(.roundedBorder)

            Picker("방해요인", selection: $preCheck.distractor) {
                ForEach(PreCheck.distractorOptions, id: \.self) { v in
                    Text(v).tag(v)
                }
            }
        }
        .padding()
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

private struct MissionPickCard: View {
    @Binding var selected: Mission
    let core: Mission
    let option: Mission

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("미션 선택")
                .font(.headline)

            Picker("미션", selection: Binding(
                get: { selected.id },
                set: { newID in
                    if newID == core.id { selected = core }
                    else if newID == option.id { selected = option }
                }
            )) {
                Text("핵심: \(core.title)").tag(core.id)
                Text("옵션: \(option.title)").tag(option.id)
            }
            .pickerStyle(.menu)

            Text("시간: \(selected.timeLimitMinutes)분 · \(selected.amount)")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

private struct TimerCard: View {
    let remaining: Int
    let minutesPreset: Int

    var body: some View {
        VStack(spacing: 12) {
            Text("남은 시간")
                .font(.headline)

            Text(format(remaining))
                .font(.system(size: 46, weight: .bold, design: .rounded))
                .monospacedDigit()

            Text("프리셋 \(minutesPreset)분")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func format(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%02d:%02d", m, s)
    }
}

// MARK: - Reflection

struct ReflectionView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss

    let startedAt: Date
    let durationSeconds: Int
    let mission: Mission
    let preCheck: PreCheck

    @State private var reflection = Reflection()
    @State private var success = true
    @State private var coachResult: ReflectionCoachResponse? = nil
    @State private var isCoachLoading = false
    @State private var coachError: String? = nil
    @State private var appendCoachToNote = true
    @State private var coachAvailable = (APIConfiguration.baseURL != nil || ReflectionAIService.isConfigured)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    summaryCard

                    VStack(alignment: .leading, spacing: 10) {
                        Text("회고(30초)")
                            .font(.headline)

                        Picker("실수/난관", selection: $reflection.struggle) {
                            ForEach(StruggleTag.allCases) { t in
                                Text(t.rawValue).tag(t)
                            }
                        }

                        Picker("원인", selection: $reflection.cause) {
                            ForEach(CauseTag.allCases) { t in
                                Text(t.rawValue).tag(t)
                            }
                        }

                        Toggle("미션 성공", isOn: $success)

                        TextField("한 줄 메모", text: $reflection.note, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                    }
                    .padding()
                    .background(.thinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    if coachAvailable {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("AI 코치")
                                    .font(.headline)
                                Spacer()
                                if isCoachLoading {
                                    ProgressView()
                                }
                            }

                            if let coachResult {
                                ReflectionCoachCard(result: coachResult)
                                Toggle("코치 내용을 메모에 첨부", isOn: $appendCoachToNote)
                            } else if let coachError {
                                Text(coachError)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            } else {
                                Button("AI 코치 생성") {
                                    Task { await generateCoach() }
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .padding()
                        .background(.thinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }

                    Button {
                        if appendCoachToNote, let coachResult {
                            let coachNote = "AI 코치: \(coachResult.nextAction) / 금지: \(coachResult.avoidAction)"
                            if reflection.note.isEmpty {
                                reflection.note = coachNote
                            } else {
                                reflection.note += "\n" + coachNote
                            }
                        }
                        let session = StudySession(
                            startedAt: startedAt,
                            durationSeconds: durationSeconds,
                            mission: mission,
                            preCheck: preCheck,
                            reflection: reflection,
                            success: success
                        )
                        store.addSession(session)
                        dismiss()
                    } label: {
                        Text("저장")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonStyle(PressableScaleButtonStyle())
                }
                .padding()
            }
            .navigationTitle("회고")
        }
    }

    private func generateCoach() async {
        isCoachLoading = true
        coachError = nil
        do {
            let recent = Array(store.sessions.prefix(7))
            let struggleFrequency = Dictionary(grouping: recent, by: { $0.reflection.struggle.rawValue })
                .mapValues { $0.count }
            let causeFrequency = Dictionary(grouping: recent, by: { $0.reflection.cause.rawValue })
                .mapValues { $0.count }

            let input = ReflectionCoachInput(
                missionTitle: mission.title,
                durationSeconds: durationSeconds,
                success: success,
                struggleTag: reflection.struggle.rawValue,
                causeTag: reflection.cause.rawValue,
                note: reflection.note,
                struggleFrequency: struggleFrequency,
                causeFrequency: causeFrequency
            )
            do {
                coachResult = try await NetworkClient.shared.generateReflectionCoach(input: input)
            } catch {
                if ReflectionAIService.isConfigured {
                    coachResult = try await ReflectionAIService().generateCoach(input: input)
                } else {
                    throw error
                }
            }
        } catch {
            coachError = "AI 코치를 생성할 수 없습니다."
            coachAvailable = false
        }
        isCoachLoading = false
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("세션 요약")
                .font(.headline)

            Text(mission.title)
                .font(.subheadline)
            Text("공부시간: \(durationSeconds/60)분 \(durationSeconds%60)초")
                .font(.footnote)
                .foregroundStyle(.secondary)

            if !preCheck.goalOneLine.isEmpty {
                Text("목표: \(preCheck.goalOneLine)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Button Motion

struct PressableScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(
                .spring(response: 0.3, dampingFraction: 0.6, blendDuration: 0.0),
                value: configuration.isPressed
            )
    }
}

private struct ReflectionCoachCard: View {
    let result: ReflectionCoachResponse

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("다음 행동: \(result.nextAction)")
            Text("금지 행동: \(result.avoidAction)")

            Text("마이크로 드릴 · \(result.microDrill.minutes)분")
                .font(.footnote)
                .foregroundStyle(.secondary)

            ForEach(result.microDrill.steps, id: \.self) { step in
                Text("• \(step)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .font(.footnote)
    }
}

// MARK: - Log

struct LogView: View {
    @EnvironmentObject var store: AppStore
    @State private var onlyFailed = false

    private var filteredSessions: [StudySession] {
        onlyFailed ? store.sessions.filter { !$0.success } : store.sessions
    }

    var body: some View {
        let sessions: [StudySession] = filteredSessions

        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    Toggle("실패만 보기", isOn: $onlyFailed)
                        .padding(.horizontal)

                    LazyVStack(spacing: 12) {
                        ForEach(sessions, id: \.id) { session in
                            SessionRow(session: session)
                        }
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("기록")
        }
    }
}

private struct SessionRow: View {
    let session: StudySession

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(session.mission.isCore ? "핵심" : "옵션")
                    .font(.caption).bold()
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.thinMaterial)
                    .clipShape(Capsule())

                Text(session.success ? "성공" : "실패")
                    .font(.caption)
                    .foregroundColor(session.success ? .secondary : .red)

                Spacer()

                Text(session.startedAt, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(session.mission.title)
                .font(.headline)

            Text("시간 \(session.durationSeconds/60)분 · \(session.reflection.struggle.rawValue) / \(session.reflection.cause.rawValue)")
                .font(.footnote)
                .foregroundStyle(.secondary)

            if !session.reflection.note.isEmpty {
                Text("메모: \(session.reflection.note)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
    }
}

// MARK: - Structure Sketch

struct SketchView: View {
    @EnvironmentObject var store: AppStore
    @State private var topic = ""
    @State private var axis = ""
    @State private var paragraphRolesText = ""
    @State private var evidenceLine = ""
    @State private var isLoading = false
    @State private var result: SketchResult? = nil
    @State private var errorMessage: String? = nil
    @State private var attachToSession = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    inputCard

                    Button {
                        Task { await submitSketch() }
                    } label: {
                        if isLoading {
                            ProgressView()
                                .frame(maxWidth: .infinity, minHeight: 48)
                        } else {
                            Text("제출")
                                .frame(maxWidth: .infinity, minHeight: 48)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!SketchAIService.isConfigured || isLoading)

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }

                    if let result {
                        SketchResultCard(result: result)

                        Toggle("최근 세션에 기록 첨부", isOn: $attachToSession)
                        if attachToSession {
                            Button("최근 세션에 붙이기") {
                                store.appendAINoteToLatestSession(sketchNote(from: result))
                            }
                            .buttonStyle(.bordered)
                        }
                    } else if !SketchAIService.isConfigured {
                        Text("AI 설정이 없어 스케치를 채점할 수 없습니다.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
            }
            .navigationTitle("구조 스케치")
        }
    }

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("구조 스케치 입력")
                .font(.headline)

            TextField("주제 1문장", text: $topic)
                .textFieldStyle(.roundedBorder)

            TextField("대립축", text: $axis)
                .textFieldStyle(.roundedBorder)

            TextField("문단별 역할 요약 (줄바꿈)", text: $paragraphRolesText, axis: .vertical)
                .textFieldStyle(.roundedBorder)

            TextField("근거 한 줄", text: $evidenceLine)
                .textFieldStyle(.roundedBorder)
        }
        .padding()
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func submitSketch() async {
        isLoading = true
        errorMessage = nil
        do {
            let roles = paragraphRolesText.split(separator: "\n").map { String($0) }.filter { !$0.isEmpty }
            let input = SketchInput(topic: topic, axis: axis, paragraphRoles: roles, evidenceLine: evidenceLine)
            result = try await SketchAIService().grade(input: input)
        } catch {
            errorMessage = "스케치 채점을 불러오지 못했습니다."
        }
        isLoading = false
    }

    private func sketchNote(from result: SketchResult) -> String {
        let missing = result.missing.joined(separator: ", ")
        return "스케치 점수 \(result.score)점 · 누락: \(missing)"
    }
}

private struct SketchResultCard: View {
    let result: SketchResult

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("점수: \(result.score)")
                .font(.headline)

            if !result.missing.isEmpty {
                Text("누락: \(result.missing.joined(separator: \", \"))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if !result.fix.isEmpty {
                Text("수정 지시")
                    .font(.subheadline).bold()
                ForEach(result.fix, id: \.self) { fix in
                    Text("• \(fix)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Divider()

            Text("더 나은 예시")
                .font(.subheadline).bold()
            Text("주제: \(result.betterExample.topic)")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text("대립축: \(result.betterExample.axis)")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text("문단 역할: \(result.betterExample.paragraphRoles.joined(separator: \", \"))")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text("근거: \(result.betterExample.evidenceLine)")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Insights

struct Stats {
    var days: Int
    var totalSeconds: Int
    var successRate: Double
    var preCheckRate: Double
    var reflectionRate: Double
    var topStruggle: [(String, Int)]
    var topCause: [(String, Int)]
    var note: String
}

struct StatsCalculator {
    func compute(sessions: [StudySession], days: Int) -> Stats {
        let from = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        let recent = sessions.filter { $0.startedAt >= from }

        let totalSeconds = recent.reduce(0) { $0 + $1.durationSeconds }
        let successRate = rate(recent)
        let preCheckRate = recent.isEmpty ? 0 : 1.0
        let reflectionRate = recent.isEmpty ? 0 : 1.0

        let topStruggle = topCount(recent.map { $0.reflection.struggle.rawValue })
        let topCause = topCount(recent.map { $0.reflection.cause.rawValue })

        let note = buildNote(successRate: successRate, topStruggle: topStruggle.first?.0)

        return Stats(
            days: days,
            totalSeconds: totalSeconds,
            successRate: successRate,
            preCheckRate: preCheckRate,
            reflectionRate: reflectionRate,
            topStruggle: topStruggle,
            topCause: topCause,
            note: note
        )
    }

    private func rate(_ sessions: [StudySession]) -> Double {
        guard !sessions.isEmpty else { return 0 }
        let wins = sessions.filter { $0.success }.count
        return Double(wins) / Double(sessions.count)
    }

    private func topCount(_ items: [String]) -> [(String, Int)] {
        var dict: [String: Int] = [:]
        for i in items { dict[i, default: 0] += 1 }
        return dict.sorted { $0.value > $1.value }.prefix(5).map { ($0.key, $0.value) }
    }

    private func buildNote(successRate: Double, topStruggle: String?) -> String {
        if successRate < 0.5 {
            return "내일은 분량을 줄이고 ‘성공 기준’을 단순화하세요."
        }
        if let s = topStruggle {
            return "내일의 주의점: \(s) 패턴을 먼저 끊는 미션을 우선하세요."
        }
        return "내일의 주의점: ‘정답근거 1줄 고정’ 루틴을 유지하세요."
    }
}

struct InsightsView: View {
    @EnvironmentObject var store: AppStore
    private let calc = StatsCalculator()
    @State private var isPatternLoading = false
    @State private var patternError: String? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if PatternAIService.isConfigured {
                        aiPatternSection
                    }

                    StatsCard(stats: calc.compute(sessions: store.sessions, days: 7))
                    StatsCard(stats: calc.compute(sessions: store.sessions, days: 14))
                }
                .padding()
            }
            .navigationTitle("분석")
            .task {
                await refreshPatternIfNeeded()
            }
        }
    }

    private var aiPatternSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("AI 패턴 분석")
                    .font(.headline)
                Spacer()
                Button("분석 생성") {
                    Task { await refreshPattern(force: true) }
                }
                .buttonStyle(.bordered)
            }

            if isPatternLoading {
                ProgressView("분석 생성 중...")
            } else if let analysis = store.patternAnalysis {
                PatternAnalysisCard(analysis: analysis)
            } else if let patternError {
                Text(patternError)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Text("AI 분석을 생성해 패턴을 확인하세요.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func refreshPatternIfNeeded() async {
        guard store.patternAnalysis == nil else { return }
        await refreshPattern(force: false)
    }

    private func refreshPattern(force: Bool) async {
        isPatternLoading = true
        patternError = nil
        await store.generatePatternAnalysis(force: force)
        if store.patternAnalysis == nil {
            patternError = "분석을 생성할 수 없습니다."
        }
        isPatternLoading = false
    }
}

private struct PatternAnalysisCard: View {
    let analysis: PatternAnalysis

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(analysis.headline)
                .font(.subheadline)

            ForEach(analysis.topPatterns.indices, id: \.self) { index in
                let item = analysis.topPatterns[index]
                Text("• \(item.pattern) — \(item.evidence)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if !analysis.next7DaysPlan.isEmpty {
                Divider()
                ForEach(analysis.next7DaysPlan.indices, id: \.self) { index in
                    let plan = analysis.next7DaysPlan[index]
                    Text("\(plan.day): \(plan.focus) · \(plan.drill)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

private struct StatsCard: View {
    let stats: Stats

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("최근 \(stats.days)일")
                .font(.headline)

            Text("총 공부시간: \(stats.totalSeconds/3600)시간 \((stats.totalSeconds%3600)/60)분")
                .font(.subheadline)

            Text("미션 성공률: \(percent(stats.successRate))")
                .font(.subheadline)

            Text("Pre-check/회고 수행률: \(percent(stats.preCheckRate)) / \(percent(stats.reflectionRate))")
                .font(.footnote)
                .foregroundStyle(.secondary)

            Divider()

            if !stats.topStruggle.isEmpty {
                Text("실수 태그 Top")
                    .font(.subheadline).bold()
                ForEach(stats.topStruggle, id: \.0) { item in
                    Text("• \(item.0) (\(item.1))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            if !stats.topCause.isEmpty {
                Text("원인 태그 Top")
                    .font(.subheadline).bold()
                    .padding(.top, 6)
                ForEach(stats.topCause, id: \.0) { item in
                    Text("• \(item.0) (\(item.1))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Divider()
            Text(stats.note)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func percent(_ v: Double) -> String {
        "\(Int((v * 100).rounded()))%"
    }
}

// MARK: - Tags

struct TagsView: View {
    @EnvironmentObject var store: AppStore
    @State private var newStruggle = ""
    @State private var newCause = ""

    var body: some View {
        NavigationStack {
            List {
                Section("실수 태그") {
                    HStack {
                        TextField("추가", text: $newStruggle)
                        Button("추가") {
                            let t = newStruggle.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !t.isEmpty else { return }
                            store.tagConfig.struggleTags.append(t)
                            store.save()
                            newStruggle = ""
                        }
                    }

                    ForEach(store.tagConfig.struggleTags, id: \.self) { t in
                        Text(t)
                    }
                    .onDelete { idx in
                        store.tagConfig.struggleTags.remove(atOffsets: idx)
                        store.save()
                    }
                }

                Section("원인 태그") {
                    HStack {
                        TextField("추가", text: $newCause)
                        Button("추가") {
                            let t = newCause.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !t.isEmpty else { return }
                            store.tagConfig.causeTags.append(t)
                            store.save()
                            newCause = ""
                        }
                    }

                    ForEach(store.tagConfig.causeTags, id: \.self) { t in
                        Text(t)
                    }
                    .onDelete { idx in
                        store.tagConfig.causeTags.remove(atOffsets: idx)
                        store.save()
                    }
                }
            }
            .navigationTitle("태그")
        }
    }
}

// MARK: - Export/Import

struct ExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

#if canImport(UIKit)
struct ImportPicker: UIViewControllerRepresentable {
    let onPick: (Data) -> Void

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.json], asCopy: true)
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: (Data) -> Void
        init(onPick: @escaping (Data) -> Void) { self.onPick = onPick }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { return }
            do {
                let data = try Data(contentsOf: url)
                onPick(data)
            } catch {
                print("Import read error:", error)
            }
        }
    }
}
#endif

// MARK: - Placeholder About

struct AboutView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Text("LEET Core")
                    .font(.title2).bold()
                Text("학습 루틴을 단순하게 유지하고, 성과를 기록하세요.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .navigationTitle("도움말")
        }
    }
}
