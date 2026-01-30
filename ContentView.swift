//
//  ContentView.swift
//  Leet_OS
//
//  Created by 배진우 on 1/30/26.
//

import SwiftUI
import Charts
#if canImport(Combine)
import Combine
#endif

// MARK: - App Entry

@main
struct LEETOSApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

// MARK: - Root Tabs

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("홈", systemImage: "house.fill")
                }

            StudyView()
                .tabItem {
                    Label("공부", systemImage: "zap.fill")
                }

            ProgressDashboardView()
                .tabItem {
                    Label("성과", systemImage: "chart.bar.fill")
                }

            HistoryView()
                .tabItem {
                    Label("기록", systemImage: "list.bullet.rectangle.fill")
                }
        }
        .tint(StudyTheme.accent)
    }
}

// MARK: - HomeView

struct HomeView: View {
    @StateObject private var networkManager = NetworkManager.shared
    @State private var mission: AIMission?
    @State private var todos: [TodoItem] = []
    @State private var newTodo: String = ""
    @State private var isLoadingMission = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    missionCard

                    VStack(alignment: .leading, spacing: 15) {
                        Text("📋 오늘의 할 일")
                            .font(.title2)
                            .bold()
                            .foregroundColor(StudyTheme.primaryText)

                        TextField("할 일을 입력하세요", text: $newTodo, onCommit: addTodo)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(StudyTheme.surface)
                            .cornerRadius(12)
                            .foregroundColor(StudyTheme.primaryText)

                        ForEach(todos) { todo in
                            TodoRow(todo: todo,
                                    toggleAction: { toggleTodo(todo) },
                                    deleteAction: { deleteTodo(todo) })
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.top, 8)
            }
            .background(StudyTheme.background.ignoresSafeArea())
            .navigationTitle("LEET OS")
            .refreshable {
                await loadData()
            }
            .onAppear {
                Task {
                    await loadData()
                }
            }
        }
    }

    private var missionCard: some View {
        ZStack(alignment: .top) {
            LinearGradient(gradient: Gradient(colors: [StudyTheme.accent, StudyTheme.accentDark]),
                           startPoint: .topLeading,
                           endPoint: .bottomTrailing)
                .cornerRadius(22)

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("🤖 AI의 오늘 추천")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.white.opacity(0.8))

                        if isLoadingMission {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text(mission?.mission ?? "로딩 중...")
                                .font(.headline)
                                .foregroundColor(.white)
                                .lineLimit(2)
                        }
                    }

                    Spacer()

                    Button(action: { refreshMission() }) {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(.white)
                            .padding(8)
                            .background(Color.white.opacity(0.2))
                            .clipShape(Circle())
                    }
                }

                Text(mission?.reason ?? "분석 중...")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.9))

                HStack {
                    Label("\(mission?.durationMinutes ?? 0)분", systemImage: "clock")
                    Spacer()
                    Text(mission?.mode.uppercased() ?? "REPAIR")
                        .fontWeight(.black)
                }
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white.opacity(0.8))
            }
            .padding()
        }
        .frame(height: 150)
        .padding(.horizontal)
    }

    private func loadData() async {
        do {
            mission = try await networkManager.fetchRecommendation()
            todos = try await networkManager.fetchTodos()
        } catch {
            print("Load error: \(error)")
        }
    }

    private func refreshMission() {
        isLoadingMission = true
        Task {
            do {
                mission = try await networkManager.fetchRecommendation()
            } catch {
                print("Refresh error: \(error)")
            }
            isLoadingMission = false
        }
    }

    private func addTodo() {
        guard !newTodo.isEmpty else { return }
        let content = newTodo
        newTodo = ""
        Task {
            do {
                let item = try await networkManager.createTodo(content: content)
                todos.append(item)
            } catch {
                print("Add error: \(error)")
            }
        }
    }

    private func toggleTodo(_ todo: TodoItem) {
        guard let id = todo.id else { return }
        Task {
            do {
                _ = try await networkManager.toggleTodo(id: id)
                if let index = todos.firstIndex(where: { $0.id == id }) {
                    todos[index].completed.toggle()
                }
            } catch {
                print("Toggle error: \(error)")
            }
        }
    }

    private func deleteTodo(_ todo: TodoItem) {
        guard let id = todo.id else { return }
        Task {
            do {
                try await networkManager.deleteTodo(id: id)
                todos.removeAll(where: { $0.id == id })
            } catch {
                print("Delete error: \(error)")
            }
        }
    }
}

struct TodoRow: View {
    let todo: TodoItem
    let toggleAction: () -> Void
    let deleteAction: () -> Void

    var body: some View {
        HStack {
            Button(action: toggleAction) {
                Image(systemName: todo.completed ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(todo.completed ? StudyTheme.success : StudyTheme.secondaryText)
                    .font(.title2)
            }

            Text(todo.content)
                .foregroundColor(todo.completed ? .gray : StudyTheme.primaryText)
                .strikethrough(todo.completed)

            Spacer()

            Button(action: deleteAction) {
                Image(systemName: "xmark")
                    .foregroundColor(StudyTheme.danger.opacity(0.7))
                    .font(.caption)
            }
        }
        .padding()
        .background(StudyTheme.surface)
        .cornerRadius(14)
    }
}

// MARK: - StudyView

struct StudyView: View {
    @State private var phase: StudyPhase = .none
    @State private var selectedMinutes: Int = 25
    @State private var timeRemaining: Int = 25 * 60
    @State private var timer: Timer?
    @State private var focusBreaks: Int = 0
    @State private var reflection = ReflectionData()

    enum StudyPhase {
        case none, preCheck, timer, reflection
    }

    struct ReflectionData {
        var struggleTag: String = ""
        var causeTag: String = ""
        var note: String = ""
    }

    var body: some View {
        NavigationStack {
            ZStack {
                StudyTheme.background
                    .ignoresSafeArea()

                VStack(spacing: 16) {
                    header

                    switch phase {
                    case .none:
                        startScreen
                    case .preCheck:
                        preCheckScreen
                    case .timer:
                        timerScreen
                    case .reflection:
                        reflectionScreen
                    }
                }
                .padding(.vertical, 12)
            }
            .navigationTitle("공부하기")
        }
        .onDisappear {
            timer?.invalidate()
            timer = nil
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Text("LEET 연구실")
                .font(.system(.title, design: .serif))
                .fontWeight(.semibold)
                .foregroundColor(StudyTheme.primaryText)

            Text("법학적성시험 집중 세션")
                .font(.system(.subheadline, design: .serif))
                .foregroundColor(StudyTheme.secondaryText)
        }
        .padding(.horizontal, 20)
    }

    private var startScreen: some View {
        VStack(spacing: 26) {
            Image(systemName: "books.vertical.fill")
                .font(.system(size: 68))
                .foregroundStyle(StudyTheme.accentGradient)

            Text("집중 루틴을 시작해볼까요?")
                .font(.system(.headline, design: .serif))
                .foregroundColor(StudyTheme.primaryText)

            VStack(spacing: 12) {
                timeButton(25, label: "25분 • 뽀모도로")
                timeButton(40, label: "40분 • 언어 논증")
                timeButton(75, label: "75분 • 추리 논증")
            }

            Button {
                phase = .preCheck
            } label: {
                Text("학습 세션 시작")
                    .font(.system(.headline, design: .serif))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(StudyTheme.accentGradient)
                    .cornerRadius(16)
                    .shadow(color: StudyTheme.shadow, radius: 12, x: 0, y: 8)
            }
            .padding(.horizontal, 32)

            Spacer()
        }
    }

    private func timeButton(_ mins: Int, label: String) -> some View {
        Button {
            selectedMinutes = mins
            timeRemaining = mins * 60
        } label: {
            HStack {
                Text(label)
                    .font(.system(.subheadline, design: .serif))
                Spacer()
                if selectedMinutes == mins {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundColor(StudyTheme.accent)
                }
            }
            .padding()
            .background(StudyTheme.cardBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(selectedMinutes == mins ? StudyTheme.accent : StudyTheme.cardStroke, lineWidth: 1)
            )
            .cornerRadius(14)
            .foregroundColor(StudyTheme.primaryText)
            .shadow(color: StudyTheme.shadow, radius: 6, x: 0, y: 4)
        }
        .padding(.horizontal, 32)
    }

    private var preCheckScreen: some View {
        VStack(spacing: 20) {
            Text("✅ Pre-Check")
                .font(.system(.title2, design: .serif))
                .bold()
                .foregroundColor(StudyTheme.primaryText)

            VStack(alignment: .leading, spacing: 14) {
                checkItem("지문 구조도 준비 완료")
                checkItem("방해 금지 모드 활성화")
                checkItem("타이머 집중 준비")
            }
            .padding()
            .background(StudyTheme.cardBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(StudyTheme.cardStroke, lineWidth: 1)
            )
            .cornerRadius(16)
            .padding(.horizontal, 32)

            Button {
                startTimer()
            } label: {
                Text("집중 시작")
                    .font(.system(.headline, design: .serif))
                    .bold()
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(StudyTheme.success)
                    .cornerRadius(14)
                    .foregroundColor(.white)
                    .shadow(color: StudyTheme.shadow, radius: 10, x: 0, y: 6)
            }
            .padding(.horizontal, 32)

            Button {
                resetToStart()
            } label: {
                Text("취소")
                    .font(.system(.subheadline, design: .serif))
                    .foregroundColor(StudyTheme.secondaryText)
            }
            .padding(.top, 6)

            Spacer()
        }
    }

    private func checkItem(_ title: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.seal.fill")
                .foregroundColor(StudyTheme.accent)
            Text(title)
                .font(.system(.body, design: .serif))
                .foregroundColor(StudyTheme.primaryText)
        }
    }

    private var timerScreen: some View {
        VStack(spacing: 32) {
            Text(timeString(timeRemaining))
                .font(.system(size: 76, weight: .semibold, design: .monospaced))
                .foregroundColor(StudyTheme.primaryText)
                .shadow(color: StudyTheme.shadow, radius: 8, x: 0, y: 4)

            HStack(spacing: 16) {
                Button {
                    focusBreaks += 1
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: "pause.circle.fill")
                        Text("Pause (\(focusBreaks))")
                            .font(.system(.subheadline, design: .serif))
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(StudyTheme.cardBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(StudyTheme.cardStroke, lineWidth: 1)
                    )
                    .cornerRadius(16)
                }

                Button {
                    endTimer()
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: "stop.fill")
                        Text("Finish")
                            .font(.system(.subheadline, design: .serif))
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(StudyTheme.danger)
                    .cornerRadius(16)
                }
            }
            .foregroundColor(StudyTheme.primaryText)
            .padding(.horizontal, 32)

            Text("현재 루틴: \(selectedMinutes)분 집중")
                .font(.system(.footnote, design: .serif))
                .foregroundColor(StudyTheme.secondaryText)

            Spacer()
        }
    }

    private var reflectionScreen: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("📝 Reflection")
                    .font(.system(.title2, design: .serif))
                    .bold()
                    .foregroundColor(StudyTheme.primaryText)

                Text("어떤 점이 가장 힘드셨나요?")
                    .font(.system(.subheadline, design: .serif))
                    .foregroundColor(StudyTheme.primaryText)
                TagPicker(selected: $reflection.struggleTag,
                          tags: ["조건누락", "주체혼동", "범위놓침", "과잉해석", "근거오류", "시간부족"])

                Text("원인이 무엇이었나요?")
                    .font(.system(.subheadline, design: .serif))
                    .foregroundColor(StudyTheme.primaryText)
                TagPicker(selected: $reflection.causeTag,
                          tags: ["집중이탈", "개념부족", "독해실수", "시간압박"])

                Text("노트 (선택사항)")
                    .font(.system(.subheadline, design: .serif))
                    .foregroundColor(StudyTheme.primaryText)

                TextEditor(text: $reflection.note)
                    .frame(height: 110)
                    .scrollContentBackground(.hidden)
                    .padding(10)
                    .background(StudyTheme.cardBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(StudyTheme.cardStroke, lineWidth: 1)
                    )
                    .cornerRadius(12)
                    .foregroundColor(StudyTheme.primaryText)

                Button {
                    saveSession()
                } label: {
                    Text("저장 및 완료")
                        .font(.system(.headline, design: .serif))
                        .bold()
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(StudyTheme.accentGradient)
                        .cornerRadius(14)
                        .foregroundColor(.white)
                        .shadow(color: StudyTheme.shadow, radius: 12, x: 0, y: 8)
                }
            }
            .padding()
        }
    }

    private func startTimer() {
        phase = .timer
        timer?.invalidate()
        timer = nil

        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if timeRemaining > 0 {
                timeRemaining -= 1
            } else {
                endTimer()
            }
        }
    }

    private func endTimer() {
        timer?.invalidate()
        timer = nil
        phase = .reflection
    }

    private func resetToStart() {
        timer?.invalidate()
        timer = nil
        phase = .none
        selectedMinutes = 25
        timeRemaining = 25 * 60
        focusBreaks = 0
        reflection = ReflectionData()
    }

    private func saveSession() {
        let sessionData: [String: Any] = [
            "duration_minutes": selectedMinutes,
            "precheck_passed": true,
            "reflection_done": true,
            "struggle_tag": reflection.struggleTag,
            "cause_tag": reflection.causeTag,
            "error_tags": [],
            "focus_break_count": focusBreaks,
            "note": reflection.note
        ]

        Task {
            do {
                _ = try await NetworkManager.shared.saveSession(session: sessionData)
                resetToStart()
            } catch {
                print("Save error: \(error)")
            }
        }
    }

    private func timeString(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%02d:%02d", m, s)
    }
}

// MARK: - Progress Dashboard

struct ProgressDashboardView: View {
    enum Period: String, CaseIterable {
        case day = "Day"
        case week = "Week"
        case month = "Month"
    }

    struct WeeklyEffort: Identifiable {
        let id = UUID()
        let day: String
        let hours: Double
        let status: MissionStatus
        let detail: WeeklyDetail
    }

    struct WeeklyDetail {
        let mission: Bool
        let precheck: Bool
        let reflection: Bool
        let errorTag: String
        let focusBreaks: Int
    }

    struct DailySession: Identifiable {
        let id = UUID()
        let time: String
        let duration: String
        let success: Bool
        let note: String
    }

    struct MonthlyHeatDay: Identifiable {
        let id = UUID()
        let weekday: String
        let intensity: Int
    }

    enum MissionStatus {
        case success
        case partial
        case fail

        var color: Color {
            switch self {
            case .success:
                return Color.green
            case .partial:
                return Color.yellow
            case .fail:
                return Color.red
            }
        }
    }

    @State private var selectedPeriod: Period = .week
    @State private var selectedWeeklyDetail: WeeklyEffort?

    private let weeklyEfforts: [WeeklyEffort] = [
        WeeklyEffort(day: "Mon", hours: 3.5, status: .success,
                     detail: WeeklyDetail(mission: true, precheck: true, reflection: true, errorTag: "조건누락", focusBreaks: 0)),
        WeeklyEffort(day: "Tue", hours: 2.0, status: .partial,
                     detail: WeeklyDetail(mission: true, precheck: false, reflection: true, errorTag: "주체혼동", focusBreaks: 1)),
        WeeklyEffort(day: "Wed", hours: 4.5, status: .success,
                     detail: WeeklyDetail(mission: true, precheck: true, reflection: true, errorTag: "시간부족", focusBreaks: 0)),
        WeeklyEffort(day: "Thu", hours: 1.5, status: .fail,
                     detail: WeeklyDetail(mission: false, precheck: true, reflection: true, errorTag: "조건누락", focusBreaks: 1)),
        WeeklyEffort(day: "Fri", hours: 3.0, status: .success,
                     detail: WeeklyDetail(mission: true, precheck: true, reflection: true, errorTag: "과잉해석", focusBreaks: 0)),
        WeeklyEffort(day: "Sat", hours: 5.0, status: .success,
                     detail: WeeklyDetail(mission: true, precheck: true, reflection: false, errorTag: "근거오류", focusBreaks: 0)),
        WeeklyEffort(day: "Sun", hours: 1.0, status: .partial,
                     detail: WeeklyDetail(mission: true, precheck: false, reflection: false, errorTag: "시간부족", focusBreaks: 1))
    ]

    private let dailySessions: [DailySession] = [
        DailySession(time: "09:30", duration: "25m", success: true, note: "정상 완료"),
        DailySession(time: "11:10", duration: "35m", success: true, note: "정상 완료"),
        DailySession(time: "15:00", duration: "75m", success: false, note: "Focus break"),
        DailySession(time: "18:40", duration: "25m", success: true, note: "정상 완료")
    ]

    private let monthlyHeatmap: [MonthlyHeatDay] = [
        MonthlyHeatDay(weekday: "Mon", intensity: 3),
        MonthlyHeatDay(weekday: "Tue", intensity: 2),
        MonthlyHeatDay(weekday: "Wed", intensity: 4),
        MonthlyHeatDay(weekday: "Thu", intensity: 1),
        MonthlyHeatDay(weekday: "Fri", intensity: 4),
        MonthlyHeatDay(weekday: "Sat", intensity: 2),
        MonthlyHeatDay(weekday: "Sun", intensity: 0)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    SegmentedPillPicker(
                        options: Period.allCases,
                        selection: $selectedPeriod,
                        title: { $0.rawValue }
                    )
                    .padding(.horizontal)

                    switch selectedPeriod {
                    case .week:
                        weeklySummary
                        weeklyEffort
                        weeklyDetail
                        protocolIntegrity
                        weeklyErrorProfile
                    case .day:
                        todayCompliance
                        todayEffort
                        sessionTimeline
                    case .month:
                        monthlyHeatmapSection
                        monthlyAggregate
                        monthlyErrorRanking
                    }
                }
                .padding(.bottom, 20)
            }
            .background(StudyTheme.background.ignoresSafeArea())
            .navigationTitle("Progress")
        }
    }

    private var weeklySummary: some View {
        StudyCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("이번 주 수행률")
                    .font(.subheadline)
                    .foregroundColor(StudyTheme.secondaryText)

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("82%")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(StudyTheme.primaryText)
                    Text("규율 준수")
                        .font(.caption)
                        .foregroundColor(StudyTheme.secondaryText)
                }

                ProgressView(value: 0.82)
                    .tint(StudyTheme.accent)
                    .scaleEffect(x: 1, y: 2, anchor: .center)
                    .padding(.vertical, 6)

                HStack {
                    Label("14h 20m", systemImage: "clock")
                        .foregroundColor(StudyTheme.primaryText)
                    Text("▲ +2h")
                        .font(.caption)
                        .foregroundColor(StudyTheme.secondaryText)
                    Spacer()
                    Text("🎯 Mission 6 / 7")
                        .font(.caption)
                        .foregroundColor(StudyTheme.primaryText)
                }
            }
        }
        .padding(.horizontal)
    }

    private var weeklyEffort: some View {
        StudyCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("이번 주 학습 흐름")
                    .font(.subheadline)
                    .foregroundColor(StudyTheme.secondaryText)

                Chart(weeklyEfforts) { effort in
                    BarMark(
                        x: .value("Day", effort.day),
                        y: .value("Hours", effort.hours)
                    )
                    .foregroundStyle(effort.status.color.gradient)
                    .annotation(position: .top) {
                        Text(String(format: "%.1fh", effort.hours))
                            .font(.caption2)
                            .foregroundColor(StudyTheme.secondaryText)
                    }
                }
                .frame(height: 180)
            }
        }
        .padding(.horizontal)
        .onTapGesture {
            selectedWeeklyDetail = weeklyEfforts.first { $0.day == "Thu" }
        }
    }

    private var weeklyDetail: some View {
        StudyCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("선택된 요일 상세")
                    .font(.caption)
                    .foregroundColor(StudyTheme.secondaryText)

                if let selected = selectedWeeklyDetail {
                    detailRow(label: "Mission", value: selected.detail.mission ? "✅" : "❌")
                    detailRow(label: "Pre-check", value: selected.detail.precheck ? "✅" : "❌")
                    detailRow(label: "Reflection", value: selected.detail.reflection ? "✅" : "❌")
                    detailRow(label: "Error", value: selected.detail.errorTag)
                    detailRow(label: "Focus break", value: "\(selected.detail.focusBreaks)")
                } else {
                    Text("막대를 눌러 상세 정보를 확인하세요.")
                        .font(.caption)
                        .foregroundColor(StudyTheme.secondaryText)
                }
            }
        }
        .padding(.horizontal)
    }

    private var protocolIntegrity: some View {
        StudyCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Protocol Integrity")
                    .font(.subheadline)
                    .foregroundColor(StudyTheme.secondaryText)

                protocolRow(title: "Pre-check", value: "85%")
                protocolRow(title: "Reflection", value: "100%")
                protocolRow(title: "Focus Lock", value: "79%")
            }
        }
        .padding(.horizontal)
    }

    private var weeklyErrorProfile: some View {
        StudyCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Error Pattern (This Week)")
                    .font(.subheadline)
                    .foregroundColor(StudyTheme.secondaryText)

                Chart {
                    BarMark(x: .value("Tag", "조건누락"), y: .value("Count", 8))
                        .foregroundStyle(Color.red.gradient)
                    BarMark(x: .value("Tag", "주체혼동"), y: .value("Count", 4))
                        .foregroundStyle(Color.orange.gradient)
                    BarMark(x: .value("Tag", "시간부족"), y: .value("Count", 3))
                        .foregroundStyle(Color.yellow.gradient)
                }
                .frame(height: 160)
            }
        }
        .padding(.horizontal)
    }

    private var todayCompliance: some View {
        StudyCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("오늘 수행률 78%")
                    .font(.headline)
                    .foregroundColor(StudyTheme.primaryText)

                complianceRow(title: "Mission", passed: true)
                complianceRow(title: "Pre-check", passed: true)
                complianceRow(title: "Reflection", passed: true)
                complianceRow(title: "Focus Lock (1회)", passed: false)
            }
        }
        .padding(.horizontal)
    }

    private var todayEffort: some View {
        StudyCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("오늘의 노력")
                    .font(.subheadline)
                    .foregroundColor(StudyTheme.secondaryText)

                detailRow(label: "총 시간", value: "2h 35m")
                detailRow(label: "세션 수", value: "4")
                detailRow(label: "Error Tag", value: "조건누락")
                detailRow(label: "집중도", value: "3.8 / 5")
            }
        }
        .padding(.horizontal)
    }

    private var sessionTimeline: some View {
        StudyCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Session Timeline")
                    .font(.subheadline)
                    .foregroundColor(StudyTheme.secondaryText)

                ForEach(dailySessions) { session in
                    HStack {
                        Text(session.time)
                            .font(.subheadline)
                            .foregroundColor(StudyTheme.primaryText)
                        Text("— \(session.duration)")
                            .font(.caption)
                            .foregroundColor(StudyTheme.secondaryText)
                        Spacer()
                        Text(session.success ? "✔" : "✖")
                            .foregroundColor(session.success ? StudyTheme.success : StudyTheme.danger)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding(.horizontal)
    }

    private var monthlyHeatmapSection: some View {
        StudyCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Monthly Heatmap")
                    .font(.subheadline)
                    .foregroundColor(StudyTheme.secondaryText)

                HStack(spacing: 8) {
                    ForEach(monthlyHeatmap) { day in
                        VStack(spacing: 6) {
                            Rectangle()
                                .fill(heatmapColor(level: day.intensity))
                                .frame(width: 24, height: 24)
                                .cornerRadius(6)
                            Text(day.weekday)
                                .font(.caption2)
                                .foregroundColor(StudyTheme.secondaryText)
                        }
                    }
                }
            }
        }
        .padding(.horizontal)
    }

    private var monthlyAggregate: some View {
        StudyCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("This Month")
                    .font(.subheadline)
                    .foregroundColor(StudyTheme.secondaryText)

                detailRow(label: "총 공부시간", value: "56h 10m")
                detailRow(label: "Mission 성공률", value: "81%")
                detailRow(label: "평균 수행률", value: "76%")
            }
        }
        .padding(.horizontal)
    }

    private var monthlyErrorRanking: some View {
        StudyCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Top Errors (Month)")
                    .font(.subheadline)
                    .foregroundColor(StudyTheme.secondaryText)

                errorRankingRow(rank: 1, tag: "조건누락", count: 24)
                errorRankingRow(rank: 2, tag: "주체혼동", count: 15)
                errorRankingRow(rank: 3, tag: "시간부족", count: 11)
            }
        }
        .padding(.horizontal)
    }

    private func protocolRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundColor(StudyTheme.primaryText)
            Spacer()
            Text(value)
                .foregroundColor(StudyTheme.secondaryText)
        }
    }

    private func complianceRow(title: String, passed: Bool) -> some View {
        HStack {
            Text(title)
                .foregroundColor(StudyTheme.primaryText)
            Spacer()
            Text(passed ? "✔" : "✖")
                .foregroundColor(passed ? .green : .red)
        }
    }

    private func detailRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .foregroundColor(StudyTheme.secondaryText)
            Spacer()
            Text(value)
                .foregroundColor(StudyTheme.primaryText)
        }
        .font(.subheadline)
    }

    private func errorRankingRow(rank: Int, tag: String, count: Int) -> some View {
        HStack {
            Text("\(rank). \(tag)")
                .foregroundColor(StudyTheme.primaryText)
            Spacer()
            Text("\(count)")
                .foregroundColor(StudyTheme.secondaryText)
        }
    }

    private func heatmapColor(level: Int) -> Color {
        switch level {
        case 0:
            return Color.gray.opacity(0.2)
        case 1:
            return StudyTheme.accent.opacity(0.4)
        case 2:
            return StudyTheme.accent.opacity(0.7)
        default:
            return StudyTheme.accent
        }
    }
}

// MARK: - HistoryView

struct HistoryView: View {
    @State private var stats: TodoStats?
    @State private var selectedPeriod: HistoryPeriod = .daily

    enum HistoryPeriod: String, CaseIterable {
        case daily = "일간"
        case weekly = "주간"
        case monthly = "월간"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    SegmentedPillPicker(
                        options: HistoryPeriod.allCases,
                        selection: $selectedPeriod,
                        title: { $0.rawValue }
                    )
                    .padding(.horizontal)

                    StudyCard {
                        VStack(alignment: .leading) {
                            Text("\(selectedPeriod.rawValue) Todo Stats")
                                .font(.caption)
                                .bold()
                                .foregroundColor(StudyTheme.secondaryText)
                                .padding(.leading)

                            chartView
                                .frame(height: 200)
                                .padding()
                        }
                    }
                    .padding(.horizontal)

                    VStack(spacing: 1) {
                        if selectedPeriod == .daily {
                            ForEach(stats?.daily ?? []) { stat in
                                StatRow(title: stat.day, date: stat.date, completed: stat.completed, total: stat.total)
                            }
                        } else if selectedPeriod == .weekly {
                            ForEach(stats?.weekly ?? [], id: \.week) { stat in
                                StatRow(title: stat.week,
                                        date: "\(stat.start)~\(stat.end)",
                                        completed: stat.completed,
                                        total: stat.total,
                                        rate: stat.rate)
                            }
                        } else {
                            ForEach(stats?.monthly ?? [], id: \.month) { stat in
                                StatRow(title: stat.month,
                                        date: "",
                                        completed: stat.completed,
                                        total: stat.total,
                                        rate: stat.rate)
                            }
                        }
                    }
                    .cornerRadius(12)
                    .padding(.horizontal)
                }
            }
            .background(StudyTheme.background.ignoresSafeArea())
            .navigationTitle("Todo 통계")
            .onAppear {
                Task {
                    await loadStats()
                }
            }
        }
    }

    @ViewBuilder
    private var chartView: some View {
        if selectedPeriod == .daily {
            Chart(stats?.daily ?? []) { stat in
                BarMark(
                    x: .value("Day", stat.day),
                    y: .value("Count", stat.completed)
                )
                .foregroundStyle(Color.blue.gradient)
                .annotation(position: .top) {
                    Text("\(stat.completed)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        } else if selectedPeriod == .weekly {
            Chart(stats?.weekly ?? [], id: \.week) { stat in
                LineMark(
                    x: .value("Week", stat.week),
                    y: .value("Rate", stat.rate)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(Color.purple.gradient)

                AreaMark(
                    x: .value("Week", stat.week),
                    y: .value("Rate", stat.rate)
                )
                .foregroundStyle(Color.purple.opacity(0.1).gradient)
            }
        } else {
            Chart(stats?.monthly ?? [], id: \.month) { stat in
                BarMark(
                    x: .value("Month", stat.month),
                    y: .value("Rate", stat.rate)
                )
                .foregroundStyle(Color.pink.gradient)
            }
        }
    }

    private func loadStats() async {
        do {
            stats = try await NetworkManager.shared.fetchStats()
        } catch {
            print("Stats error: \(error)")
        }
    }
}

struct StatRow: View {
    let title: String
    let date: String
    let completed: Int
    let total: Int
    var rate: Int? = nil

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(title)
                    .font(.subheadline)
                    .bold()
                if !date.isEmpty {
                    Text(date)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            VStack(alignment: .trailing) {
                Text("\(completed)/\(total)개")
                    .font(.caption)
                if let rate = rate {
                    Text("\(rate)%")
                        .font(.headline)
                        .foregroundColor(.blue)
                }
            }
        }
        .padding()
        .background(StudyTheme.surface)
        .cornerRadius(12)
    }
}

// MARK: - Shared UI

struct StudyCard<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(16)
            .background(StudyTheme.surfaceElevated)
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(StudyTheme.cardStroke, lineWidth: 1)
            )
            .cornerRadius(18)
            .shadow(color: StudyTheme.shadow, radius: 12, x: 0, y: 8)
    }
}

struct SegmentedPillPicker<Option: Hashable>: View {
    let options: [Option]
    @Binding var selection: Option
    let title: (Option) -> String

    var body: some View {
        HStack(spacing: 8) {
            ForEach(options, id: \.self) { option in
                Button {
                    selection = option
                } label: {
                    Text(title(option))
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(selection == option ? .white : StudyTheme.secondaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(selection == option ? StudyTheme.accent : StudyTheme.surface)
                        .cornerRadius(12)
                }
            }
        }
        .padding(6)
        .background(StudyTheme.surfaceElevated)
        .cornerRadius(14)
    }
}

struct TagPicker: View {
    @Binding var selected: String
    let tags: [String]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(tags, id: \.self) { tag in
                    Button {
                        selected = tag
                    } label: {
                        Text(tag)
                            .font(.system(.subheadline, design: .serif))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(selected == tag ? StudyTheme.accent : StudyTheme.cardBackground)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(selected == tag ? Color.clear : StudyTheme.cardStroke, lineWidth: 1)
                            )
                            .cornerRadius(20)
                            .foregroundColor(selected == tag ? .white : StudyTheme.primaryText)
                    }
                }
            }
        }
    }
}

// MARK: - StudyTheme

enum StudyTheme {
    static let background = LinearGradient(
        colors: [Color(red: 0.95, green: 0.96, blue: 0.99),
                 Color(red: 0.88, green: 0.92, blue: 0.98)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let surface = Color.white.opacity(0.9)
    static let surfaceElevated = Color.white
    static let cardBackground = surfaceElevated
    static let cardStroke = Color.black.opacity(0.06)
    static let primaryText = Color(red: 0.12, green: 0.16, blue: 0.22)
    static let secondaryText = Color(red: 0.35, green: 0.4, blue: 0.5)
    static let accent = Color(red: 0.2, green: 0.45, blue: 0.85)
    static let accentDark = Color(red: 0.12, green: 0.28, blue: 0.68)
    static let accentGradient = LinearGradient(
        colors: [Color(red: 0.25, green: 0.55, blue: 0.92),
                 Color(red: 0.12, green: 0.3, blue: 0.72)],
        startPoint: .leading,
        endPoint: .trailing
    )
    static let success = Color(red: 0.18, green: 0.65, blue: 0.42)
    static let danger = Color(red: 0.9, green: 0.35, blue: 0.36)
    static let shadow = Color.black.opacity(0.08)
}

// MARK: - Models

struct AIMission: Identifiable {
    let id = UUID()
    let mission: String
    let reason: String
    let durationMinutes: Int
    let mode: String
}

struct TodoItem: Identifiable {
    let id: UUID?
    let content: String
    var completed: Bool
}

struct TodoStats {
    let daily: [DailyStat]
    let weekly: [WeeklyStat]
    let monthly: [MonthlyStat]
}

struct DailyStat: Identifiable {
    let id = UUID()
    let day: String
    let date: String
    let completed: Int
    let total: Int
}

struct WeeklyStat {
    let week: String
    let start: String
    let end: String
    let completed: Int
    let total: Int
    let rate: Int
}

struct MonthlyStat {
    let month: String
    let completed: Int
    let total: Int
    let rate: Int
}

// MARK: - NetworkManager (Mock)

final class NetworkManager: ObservableObject {
    static let shared = NetworkManager()
    private init() {}

    func fetchRecommendation() async throws -> AIMission {
        AIMission(mission: "배열 슬라이딩 윈도우 문제 1개 풀기",
                  reason: "문제 풀이 리듬을 유지하는 데 도움이 됩니다.",
                  durationMinutes: 25,
                  mode: "focus")
    }

    func fetchTodos() async throws -> [TodoItem] {
        [
            TodoItem(id: UUID(), content: "오늘 복습 문제 2개", completed: false),
            TodoItem(id: UUID(), content: "오답 노트 10분", completed: true)
        ]
    }

    func createTodo(content: String) async throws -> TodoItem {
        TodoItem(id: UUID(), content: content, completed: false)
    }

    func toggleTodo(id: UUID) async throws -> Bool {
        true
    }

    func deleteTodo(id: UUID) async throws {
    }

    func saveSession(session: [String: Any]) async throws -> Bool {
        print("✅ Mock saved session:", session)
        return true
    }

    func fetchStats() async throws -> TodoStats {
        TodoStats(
            daily: [
                DailyStat(day: "Mon", date: "01/01", completed: 3, total: 5),
                DailyStat(day: "Tue", date: "01/02", completed: 4, total: 6),
                DailyStat(day: "Wed", date: "01/03", completed: 2, total: 4)
            ],
            weekly: [
                WeeklyStat(week: "1주차", start: "01/01", end: "01/07", completed: 18, total: 25, rate: 72),
                WeeklyStat(week: "2주차", start: "01/08", end: "01/14", completed: 20, total: 24, rate: 83)
            ],
            monthly: [
                MonthlyStat(month: "1월", completed: 78, total: 100, rate: 78),
                MonthlyStat(month: "2월", completed: 62, total: 90, rate: 68)
            ]
        )
    }
}
