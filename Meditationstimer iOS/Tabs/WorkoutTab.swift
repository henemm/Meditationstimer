//
//  WorkoutTab.swift
//  Meditationstimer iOS
//
//  Created by Claude Code on 15.12.2025.
//
//  Combines WorkoutsView (Free HIIT) and WorkoutProgramsView into a unified tab.
//  Phase 1.1: Flat card structure - all cards visible in a single ScrollView.
//
//  Layout:
//  - ScrollView containing:
//    - FreeWorkoutCard (HIIT Timer at top)
//    - Workout Program Rows (all programs visible)
//    - AddSetCard (create new program)

import SwiftUI
import HealthKit
import AVFoundation

#if os(iOS)

struct WorkoutTab: View {
    @EnvironmentObject var streakManager: StreakManager
    @EnvironmentObject var liveActivity: LiveActivityController

    // Free Workout state (from WorkoutsView)
    @AppStorage("intervalSec") private var intervalSec: Int = 30
    @AppStorage("restSec") private var restSec: Int = 10
    @AppStorage("repeats") private var repeats: Int = 10
    @State private var showFreeWorkoutRunner = false
    @State private var showHealthAlert = false
    @State private var pendingProgramSet: WorkoutSet? = nil  // #122: Programm wartet auf Health-Freigabe
    @State private var showProgramSettingsHint = false
    @State private var showFreiInfo = false

    // Workout Programs state (from WorkoutProgramsView)
    @State private var sets: [WorkoutSet] = []
    @State private var showingEditor: WorkoutSet? = nil
    @State private var newDraftId: UUID? = nil
    @State private var showingInfo: WorkoutSet? = nil
    @State private var runningSet: WorkoutSet? = nil
    @State private var editMode: EditMode = .inactive   // #403: Reihenfolge der Programme ziehen

    @State private var showSettings = false
    @AppStorage("countdownBeforeStart") private var countdownBeforeStart: Int = 0
    @State private var showCountdown = false

    private let setsKey = "workoutProgramSets"
    private let emojiChoices: [String] = ["💪","🔥","🏃","⚡","🦵","🏃‍♀️","🧘‍♂️","🌱","🤸","🏋️","🚴","⛹️","🤾","🧗"]

    private var totalSeconds: Int {
        max(0, repeats) * max(0, intervalSec) + max(0, repeats - 1) * max(0, restSec)
    }

    private var totalString: String {
        let m = totalSeconds / 60
        let s = totalSeconds % 60
        return String(format: "%d:%02d", m, s)
    }

    // #61 Runde 61-2: Erinnerung angetippt → Zeile ins Bild
    @ObservedObject private var router = ReminderRouter.shared
    @State private var reminderScroll = ScrollPosition(idType: String.self)

    private func scrollToReminderHighlight() {
        guard let h = router.highlight, h.tab == .workout else { return }
        withAnimation(.smooth) { reminderScroll.scrollTo(id: h.rowId, anchor: .center) }
    }

    private var isSessionActive: Bool {
        showFreeWorkoutRunner || runningSet != nil
    }

    var body: some View {
        ZStack {
            navigationContent
            if showFreeWorkoutRunner { freeWorkoutOverlay }
            if let set = runningSet { programSessionOverlay(set) }
            if TestProbe.isActive { IdleTimerProbe() }  // #36: Pruefelement, nur im Testmodus
        }
    }

    // MARK: - Navigation Content
    private var navigationContent: some View {
        NavigationStack {
            scrollRoot
                .fullScreenCover(isPresented: $showSettings) {
                    SettingsSheet()
                }
                .sheet(isPresented: $showFreiInfo) { freiInfoSheet }
                .sheet(item: $showingEditor) { set in editorSheet(for: set) }
                .sheet(item: $showingInfo) { set in
                    WorkoutProgramsView.PresetInfoSheet(set: set)
                }
                .onAppear {
                    loadSets()
                    if repeats < 1 { repeats = 10 }
                    DispatchQueue.main.async { scrollToReminderHighlight() }
                }
                .onReceive(NotificationCenter.default.publisher(for: .claudeStoreDidChange)) { _ in
                    loadSets()
                }
                .alert("Health Access", isPresented: $showHealthAlert) {
                    healthAlertButtons
                } message: {
                    Text("This app can record your workouts in Apple Health to track your progress. Would you like to allow this?")
                }
                .alert("Workout won't be saved", isPresented: $showProgramSettingsHint) {
                    programSettingsHintButtons
                } message: {
                    Text("Health doesn't allow this app to save workouts. You can change this in Settings.")
                }
                .fullScreenCover(isPresented: $showCountdown) { countdownCover }
        }
        .modifier(OverlayBackgroundEffect(isDimmed: isSessionActive))
    }

    private var scrollRoot: some View {
        ScrollView {
            scrollContent
        }
        .scrollPosition($reminderScroll)
        .onChange(of: router.highlight) { _, _ in scrollToReminderHighlight() }
        .onChange(of: isSessionActive) { _, running in router.sessionRunning = running }
        .toolbar { settingsToolbar }
        .toolbar(isSessionActive ? .hidden : .visible, for: .tabBar)
    }

    private var scrollContent: some View {
        VStack(spacing: 16) {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("uitest-diary-readout") { SessionDiaryReadout() }
            #endif
            freeWorkoutHeader
            // MARK: - Free Workout Card
            freeWorkoutCard
                .padding(.horizontal, 16)
            programsHeader
            programRows
            if TestProbe.isActive {
                Color.clear.frame(width: 1, height: 1).accessibilityElement()
                    .accessibilityIdentifier("workout.list.order")
                    .testProbe(sets.map(\.name).joined(separator: "|")).probeOnly()
            }
            addSetCard
        }
        .padding(.top, 8)
    }

    // MARK: - Free Workout Section Header (outside card)
    private var freeWorkoutHeader: some View {
        HStack(spacing: 8) {
            Text(NSLocalizedString("Free Workout", comment: "Section title"))
                .font(.headline)
                .foregroundStyle(.secondary)
            InfoButton { showFreiInfo = true }
            Spacer()
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Workout Programs Section Header
    private var programsHeader: some View {
        HStack {
            Text(NSLocalizedString("Workout Programs", comment: "Section title"))
                .font(.headline)
                .foregroundStyle(.secondary)
            Spacer()
            if sets.count > 1 {
                Button(LocalizedStringKey(editMode.isEditing ? "Done" : "Edit")) {
                    withAnimation(.smooth) { editMode = editMode.isEditing ? .inactive : .active }
                }
                .font(.body)
                .accessibilityIdentifier("workout.list.editToggle")
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    // MARK: - Workout Program Rows
    @ViewBuilder
    private var programRows: some View {
        if editMode.isEditing && sets.count > 1 { reorderList } else { cardRows }
    }

    /// #403: Umsortieren wie bei den Gewohnheiten (`List` + `onMove`); das freie Workout steht ausserhalb dieser Liste.
    private var reorderList: some View {
        List {
            ForEach(sets) { set in
                HStack(spacing: 12) {
                    Text(set.emoji).font(.title2)
                    Text(LocalizedStringKey(set.name)).font(.headline)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("workout.reorder.\(set.name)")
                .listRowBackground(Color.clear)
            }
            .onMove { from, to in
                sets.move(fromOffsets: from, toOffset: to)
                saveSets()
            }
        }
        .listStyle(.plain)
        .environment(\.editMode, $editMode)
        .scrollDisabled(true)
        .reorderListHeight(estimate: CGFloat(sets.count) * 56 + 8)
        .padding(.horizontal, 16)
    }

    private var cardRows: some View {
        ForEach(sets) { set in
            WorkoutProgramsView.WorkoutSetRow(
                set: set,
                play: { startProgram(set) },
                edit: { showingEditor = set },
                showInfo: { showingInfo = set }
            )
            .reminderHighlight(rowId: SessionDiary.programId(claudeItemId: set.claude?.itemId, uuid: set.id), tab: .workout)
            .padding(.horizontal, 16)
            .id(SessionDiary.programId(claudeItemId: set.claude?.itemId, uuid: set.id))
        }
    }

    // MARK: - Add Set Card
    private var addSetCard: some View {
        WorkoutProgramsView.AddSetCard {
            let fresh = WorkoutSet(
                name: NSLocalizedString("New Workout", comment: "Default workout name"),
                emoji: emojiChoices.randomElement() ?? "💪",
                phases: [],
                repetitions: 3
            )
            newDraftId = fresh.id
            showingEditor = fresh
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 100) // Space for tab bar
    }

    @ToolbarContentBuilder
    private var settingsToolbar: some ToolbarContent {
        if !isSessionActive {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: { showSettings = true }) {
                    Image(systemName: "gearshape")
                        .accessibilityLabel("Settings")
                }
            }
        }
    }

    private var freiInfoSheet: some View {
        InfoSheet(
            title: "Free Workout",
            description: "The free workout offers you a flexible HIIT timer with individually adjustable work and rest phases. You determine the intensity and the number of repetitions.",
            usageTips: [
                "Choose work time, rest time, and repetitions",
                "Work phase: Intense training",
                "Rest phase: Active or passive break",
                "Gong signals mark phase transitions",
                "Activity is automatically logged in Apple Health"
            ]
        )
    }

    private func editorSheet(for set: WorkoutSet) -> some View {
        WorkoutProgramsView.SetEditorView(
            set: set,
            isNew: !sets.contains(where: { $0.id == set.id }),
            onSave: { edited in
                guard let updated = ClaudeStore.savingEdit(edited, original: set, in: sets,
                                                           modifiedAt: \.modifiedAt, now: Date(),
                                                           isNew: set.id == newDraftId) else { return }
                sets = updated
                saveSets()
            },
            onDelete: { id in
                if let i = sets.firstIndex(where: { $0.id == id }) {
                    sets.remove(at: i)
                }
                saveSets()
                SmartReminderEngine.shared.scheduleNotifications()   // #178: Ziel weg -> neu planen
            }
        )
    }

    @ViewBuilder
    private var healthAlertButtons: some View {
        Button("Cancel", role: .cancel) { pendingProgramSet = nil }
            .accessibilityIdentifier("health.alert.cancel")
        Button("Allow") { allowHealthAccess() }
            .accessibilityIdentifier("health.alert.allow")
    }

    private func allowHealthAccess() {
        if let set = pendingProgramSet {
            pendingProgramSet = nil
            Task {
                // Programm wird nie gesperrt: Start auch, wenn die Freigabe scheitert
                try? await HealthKitManager.shared.requestAuthorization()
                runningSet = set
            }
            return
        }
        Task {
            do {
                try await HealthKitManager.shared.requestAuthorization()
                if countdownBeforeStart > 0 {
                    showCountdown = true
                } else {
                    showFreeWorkoutRunner = true
                }
            } catch {
                print("HealthKit authorization failed: \(error)")
            }
        }
    }

    @ViewBuilder
    private var programSettingsHintButtons: some View {
        Button("Settings") {
            pendingProgramSet = nil
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        }
        .accessibilityIdentifier("workout.notSaved.settings")
        Button("Start Anyway") {
            if let set = pendingProgramSet { runningSet = set }
            pendingProgramSet = nil
        }
        .accessibilityIdentifier("workout.notSaved.startAnyway")
    }

    private var countdownCover: some View {
        CountdownOverlayView(
            totalSeconds: countdownBeforeStart,
            onComplete: {
                showCountdown = false
                showFreeWorkoutRunner = true
            },
            onCancel: {
                showCountdown = false
            }
        )
    }

    private var dimGradient: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [Color.black.opacity(0.06), Color.black.opacity(0.28)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .ignoresSafeArea()
            .transition(.opacity)
            .zIndex(1)
    }

    // MARK: - Free Workout Runner Overlay
    @ViewBuilder
    private var freeWorkoutOverlay: some View {
        dimGradient

        WorkoutRunnerView(intervalSec: intervalSec, restSec: restSec, repeats: $repeats) {
            showFreeWorkoutRunner = false
        }
        .environmentObject(liveActivity)
        .transition(.scale.combined(with: .opacity))
        .animation(.smooth(duration: 0.3), value: showFreeWorkoutRunner)
        .zIndex(2)
    }

    // MARK: - Workout Program Session Overlay
    @ViewBuilder
    private func programSessionOverlay(_ set: WorkoutSet) -> some View {
        dimGradient

        WorkoutProgramsView.WorkoutProgramSessionCard(set: set) {
            runningSet = nil
        }
        .environmentObject(liveActivity)
        .environmentObject(streakManager)
        .transition(.scale.combined(with: .opacity))
        .zIndex(2)
    }

    // MARK: - Free Workout Card
    private var freeWorkoutCard: some View {
        // Card only - header is now in body (like "Workout Programs" pattern)
        GlassCard {
            VStack(spacing: 16) {
                // Picker Section
                HStack(alignment: .center, spacing: 20) {
                    // Left column: Emojis + Labels
                    VStack(spacing: 28) {
                        VStack(spacing: 6) {
                            Text("🔥").font(.system(size: 50))
                            Text("Work")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                        }
                        .frame(height: 90, alignment: .center)
                        VStack(spacing: 6) {
                            Text("🧊").font(.system(size: 50))
                            Text("Rest")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                        }
                        .frame(height: 90, alignment: .center)
                        VStack(spacing: 6) {
                            Text("↻").font(.system(size: 50))
                            Text("Repetitions")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                        }
                        .frame(height: 90, alignment: .center)
                    }
                    .frame(minWidth: 110, alignment: .center)

                    // Right column: Wheel pickers
                    VStack(spacing: 24) {
                        Picker("Work (s)", selection: $intervalSec) {
                            ForEach(0..<601) { v in Text("\(v)").font(.title3).tag(v) }
                        }
                        .labelsHidden()
                        .pickerStyle(.wheel)
                        .frame(width: 144, height: 90)
                        .clipped()

                        Picker("Rest (s)", selection: $restSec) {
                            ForEach(0..<601) { v in Text("\(v)").font(.title3).tag(v) }
                        }
                        .labelsHidden()
                        .pickerStyle(.wheel)
                        .frame(width: 144, height: 90)
                        .clipped()

                        Picker("Repetitions", selection: $repeats) {
                            ForEach(1..<201) { v in Text("\(v)").font(.title3).tag(v) }
                        }
                        .labelsHidden()
                        .pickerStyle(.wheel)
                        .frame(width: 144, height: 90)
                        .clipped()
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }

                // Total Duration
                HStack {
                    Text("Total Duration")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(totalString)
                        .font(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 2)
                .padding(.trailing, 20)

                // Start Button
                Button(action: startFreeWorkout) {
                    Image(systemName: "play.circle.fill")
                        .resizable()
                        .frame(width: 86, height: 86)
                        .foregroundStyle(.tint)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("workout.free.start")
            }
        }
    }

    // MARK: - Actions

    /// Startet ein Programm erst nach Prüfung der Health-Schreibfreigabe (#122).
    private func startProgram(_ set: WorkoutSet) {
        switch WorkoutHealthGate.startAction(for: HealthKitManager.shared.workoutShareStatus()) {
        case .start:
            runningSet = set
        case .askPermission:
            pendingProgramSet = set
            showHealthAlert = true
        case .showSettingsHint:
            pendingProgramSet = set
            showProgramSettingsHint = true
        }
    }

    private func startFreeWorkout() {
        pendingProgramSet = nil
        Task {
            if await HealthKitManager.shared.isAuthorized() {
                if countdownBeforeStart > 0 {
                    showCountdown = true
                } else {
                    showFreeWorkoutRunner = true
                }
            } else {
                showHealthAlert = true
            }
        }
    }

    // MARK: - Persistence

    private func loadSets() {
        let loaded = ClaudeStore.loadSets(from: .standard)
        sets = loaded.list
        if loaded.state == .stored,
           let data = UserDefaults.standard.data(forKey: setsKey),
           let stored = try? JSONDecoder().decode([WorkoutSet].self, from: data),
           stored != sets {
            saveSets()
        }
    }

    private func saveSets() {
        if let data = try? JSONEncoder().encode(sets) {
            UserDefaults.standard.set(data, forKey: setsKey)
        }
    }
}

// MARK: - Sound: Verwendet WorkoutSoundPlayer (gleich wie WorkoutProgramsView)

// MARK: - WorkoutRunnerView (embedded from WorkoutsView)
private struct WorkoutRunnerView: View {
    let intervalSec: Int
    let restSec: Int
    @Binding var repeats: Int
    let onClose: () -> Void

    @EnvironmentObject private var liveActivity: LiveActivityController
    @StateObject private var sounds = WorkoutSoundPlayer()
    @State private var workoutStart: Date?
    @State private var sessionStart: Date = .now
    @AppStorage("logWorkoutsAsMindfulness") private var logWorkoutsAsMindfulness: Bool = false

    // Effort Score (iOS 18+)
    @State private var showEffortSheet = false
    @State private var effortScore: Double = 7
    @State private var lastWorkout: HKWorkout?
    @State private var diaryEntryId: UUID?  // #49: Tagebuch-Eintrag fuer die Rueckmeldung
    @State private var feedbackRating: SessionDiaryEntry.Rating?
    @State private var feedbackNote = ""

    @State private var phase: IntervalPhase = .work
    @State private var phaseStart: Date? = nil
    @State private var phaseDuration: Double = 1
    @State private var finished = false
    @State private var started = false
    @State private var isPaused = false
    @State private var pausedAt: Date? = nil
    @State private var pausedSessionAccum: TimeInterval = 0
    @State private var pausedPhaseAccum: TimeInterval = 0
    @State private var phaseEndFired = false
    @State private var countdownTriggered = false
    @State private var repIndex: Int = 1
    @State private var plannedRepeats: Int = 0
    @State private var cfgRepeats: Int = 0
    @State private var cfgInterval: Int = 0
    @State private var cfgRest: Int = 0

    private enum IntervalPhase: String { case work, rest }

    private var sessionTotal: TimeInterval {
        let work = intervalSec * repeats
        let rest = max(0, repeats - 1) * restSec
        return TimeInterval(work + rest)
    }

    var body: some View {
        ZStack {
            Color(UIColor.systemGray6).ignoresSafeArea()
            VStack(spacing: 12) {
                Text("\(plannedRepeats) x \(intervalSec)s/\(restSec)s").font(.headline)

                if !finished {
                    TimelineView(.animation) { ctx in
                        let nowRaw = ctx.date
                        let nowEff = pausedAt ?? nowRaw

                        let total = max(0.001, sessionTotal)
                        let elapsedSession = started ? max(0, nowEff.timeIntervalSince(sessionStart) - pausedSessionAccum) : 0
                        let progressTotal = started ? max(0.0, min(1.0, elapsedSession / total)) : 0

                        let dur = max(0.001, phaseDuration)
                        let start = phaseStart ?? nowEff
                        let elapsedInPhase = max(0, nowEff.timeIntervalSince(start) - pausedPhaseAccum)
                        let fractionPhase = max(0.0, min(1.0, elapsedInPhase / dur))

                        VStack(spacing: 8) {
                            ZStack {
                                CircularRing(
                                    progress: progressTotal,
                                    lineWidth: 22,
                                    gradient: LinearGradient(
                                        colors: [Color.workoutViolet.opacity(0.8), Color.workoutViolet],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                CircularRing(
                                    progress: fractionPhase,
                                    lineWidth: 14,
                                    gradient: LinearGradient(
                                        colors: [Color.workoutViolet.opacity(0.5), Color.workoutViolet.opacity(0.7)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .scaleEffect(0.72)
                                Image(systemName: phase == .work ? "flame" : "pause")
                                    .font(.system(size: 64))
                                    .foregroundStyle(Color.workoutViolet)
                            }
                            .frame(width: 320, height: 320)
                            .padding(.top, 6)
                            Text("Set \(repIndex) / \(plannedRepeats) — \(phase == .work ? "Work" : "Rest")")
                                .font(.subheadline)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        .onChange(of: fractionPhase) { _, newVal in
                            // Countdown bei 3 Sekunden vor Ende (nur während Work-Phase, wie WorkoutProgramsView)
                            if phase == .work && !countdownTriggered && !isPaused {
                                let remaining = phaseDuration * (1.0 - newVal)
                                if remaining <= 3.0 && remaining > 0 {
                                    countdownTriggered = true
                                    sounds.play(WorkoutCue.countdownTransition)
                                }
                            }

                            if newVal >= 1.0 && !phaseEndFired {
                                phaseEndFired = true
                                advance()
                            } else if newVal < 1.0 {
                                phaseEndFired = false
                            }
                        }
                    }
                }

                if !finished {
                    Button(isPaused ? "Continue" : "Pause") {
                        togglePause()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .controlSize(.large)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 4)
                }
            }
            .frame(minWidth: 280, maxWidth: 360)
            .padding(16)
        }
        .overlay(alignment: .topTrailing) {
            Button {
                Task { await endSession(completed: false) }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.borderedProminent)
            .tint(.secondary)
            .clipShape(Circle())
            .accessibilityIdentifier("workout.free.close")
            .padding(8)
        }
        .task {
            do { try await HealthKitManager.shared.requestAuthorization() } catch {}

            // Sound vorbereiten und Auftakt spielen
            sounds.prepare()
            sounds.play(WorkoutCue.auftakt)
            let auftaktDuration = sounds.duration(of: WorkoutCue.auftakt)
            let delay = max(0.5, auftaktDuration)

            plannedRepeats = max(1, repeats)
            cfgRepeats = plannedRepeats
            cfgInterval = intervalSec
            cfgRest = restSec
            setIdleTimer(true)

            // Warte auf Auftakt-Ende, dann starte Workout
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))

            started = true
            sessionStart = Date()
            workoutStart = sessionStart
            let endDate = sessionStart.addingTimeInterval(sessionTotal)
            let firstPhaseEnd = sessionStart.addingTimeInterval(Double(max(1, cfgInterval)))
            let _ = liveActivity.requestStart(title: "Workout", phase: 1, endDate: endDate, phaseEndDate: firstPhaseEnd, ownerId: "WorkoutsTab")
            setPhase(.work)
        }
        .onDisappear {
            sounds.stopAll()
            setIdleTimer(false)
        }
        .sheet(isPresented: $showEffortSheet) {
            effortScoreSheet
        }
    }

    // MARK: - Effort Score Sheet (iOS 18+)
    @available(iOS 18.0, *)
    private var effortScoreSheet: some View {
        VStack(spacing: 20) {
            Text(NSLocalizedString("How hard was that?", comment: "Effort score prompt"))
                .font(.headline)
                .foregroundStyle(.secondary)
                .padding(.top, 20)

            Text("\(Int(effortScore))")
                .font(.system(size: 48, weight: .light, design: .rounded))
                .foregroundStyle(effortColor)

            Text(effortLabel)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(effortColor)

            Slider(value: $effortScore, in: 1...10, step: 1)
                .tint(effortColor)
                .padding(.horizontal, 32)

            HStack {
                Text(NSLocalizedString("Light", comment: "Effort light")).font(.caption2).foregroundStyle(.secondary)
                Spacer()
                Text(NSLocalizedString("Very Hard", comment: "Effort very hard")).font(.caption2).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 36)

            SessionFeedbackSection(rating: $feedbackRating, note: $feedbackNote)

            Button(action: saveEffortScore) {
                Text(NSLocalizedString("Save", comment: "Save button"))
                    .font(.body.weight(.medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(effortColor)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .padding(.horizontal, 32)

            Button(NSLocalizedString("Skip", comment: "Skip button")) {
                showEffortSheet = false
                onClose()
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .padding(.bottom, 16)
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private var effortLabel: String {
        let score = Int(effortScore)
        switch score {
        case 1...3: return NSLocalizedString("Light", comment: "Effort light")
        case 4...6: return NSLocalizedString("Moderate", comment: "Effort moderate")
        case 7...8: return NSLocalizedString("Hard", comment: "Effort hard")
        case 9...10: return NSLocalizedString("Very Hard", comment: "Effort very hard")
        default: return NSLocalizedString("Hard", comment: "Effort hard")
        }
    }

    private var effortColor: Color {
        let score = Int(effortScore)
        switch score {
        case 1...3: return .green
        case 4...6: return .yellow
        case 7...8: return .orange
        case 9...10: return .red
        default: return .orange
        }
    }

    private func saveEffortScore() {
        showEffortSheet = false
        SessionDiary.saveFeedback(id: diaryEntryId, rating: feedbackRating, note: feedbackNote)
        if #available(iOS 18.0, *), let workout = lastWorkout {
            Task {
                do {
                    try await HealthKitManager.shared.relateEffortScore(Int(effortScore), to: workout)
                } catch {
                    print("[EffortScore] Fehler: \(error)")
                }
            }
        }
        onClose()
    }

    private func setIdleTimer(_ disabled: Bool) {
        #if canImport(UIKit)
        UIApplication.shared.isIdleTimerDisabled = disabled
        #endif
    }

    private func setPhase(_ p: IntervalPhase) {
        phase = p
        pausedPhaseAccum = 0
        phaseEndFired = false
        countdownTriggered = false  // Reset für nächste Phase
        phaseStart = Date()
        phaseDuration = Double(p == .work ? max(1, cfgInterval) : max(1, cfgRest))

        let phaseNumber = p == .work ? 1 : 2
        let now = Date()
        let elapsedSession = started ? max(0, now.timeIntervalSince(sessionStart) - pausedSessionAccum) : 0
        let remaining = max(0, sessionTotal - elapsedSession)
        let updatedEndDate = now.addingTimeInterval(remaining)
        let phaseEnd = now.addingTimeInterval(phaseDuration)
        Task { await liveActivity.update(phase: phaseNumber, endDate: updatedEndDate, phaseEndDate: phaseEnd, isPaused: isPaused) }
    }

    private func advance() {
        if finished { return }
        switch phase {
        case .work:
            if repIndex >= cfgRepeats {
                finished = true
                Task { await endSession(completed: true) }
                return
            }
            if cfgRest > 0 {
                // TTS-Ansage für nächste Runde (wie WorkoutProgramsView)
                let nextRound = repIndex + 1
                if nextRound == cfgRepeats {
                    sounds.speak(NSLocalizedString("Last round", comment: "TTS for last round"))
                } else {
                    let text = String(format: NSLocalizedString("Round %d of %d", comment: "TTS for round X of Y"), nextRound, cfgRepeats)
                    sounds.speak(text)
                }

                // Auftakt pre-roll am Ende der Rest-Phase planen (wie WorkoutProgramsView)
                let restDuration = Double(cfgRest)
                let auftaktDuration = sounds.duration(of: WorkoutCue.auftakt)
                let delay = max(0, restDuration - auftaktDuration)
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [self] in
                    if !finished && !isPaused {
                        sounds.play(WorkoutCue.auftakt)
                    }
                }

                setPhase(.rest)
            } else {
                repIndex = min(cfgRepeats, repIndex + 1)
                // TTS + Auftakt für nächste Runde (ohne Rest-Phase)
                if repIndex == cfgRepeats {
                    sounds.speak(NSLocalizedString("Last round", comment: "TTS for last round"))
                } else {
                    let text = String(format: NSLocalizedString("Round %d of %d", comment: "TTS for round X of Y"), repIndex, cfgRepeats)
                    sounds.speak(text)
                }
                sounds.play(WorkoutCue.auftakt)
                setPhase(.work)
            }
        case .rest:
            repIndex = min(cfgRepeats, repIndex + 1)
            setPhase(.work)
        }
    }

    private func togglePause() {
        if !isPaused {
            isPaused = true
            pausedAt = Date()
        } else {
            if let p = pausedAt {
                let delta = Date().timeIntervalSince(p)
                pausedSessionAccum += delta
                pausedPhaseAccum += delta
            }
            pausedAt = nil
            isPaused = false
        }
    }

    /// #49: Tagebuch-Eintrag (Wandzeit minus aufgelaufene Pausen, nur ueber 3 s), unabhaengig von Health.
    private func recordDiary(completed: Bool, end: Date) {
        guard let start = workoutStart else { return }
        let seconds = max(0, end.timeIntervalSince(start) - pausedSessionAccum)
        guard seconds > 3 else { return }
        diaryEntryId = SessionDiary().record(kind: .workout, programId: nil, startedAt: start,
                                             durationSeconds: Int(seconds.rounded()), completed: completed)
    }

    @MainActor
    private func endSession(completed: Bool) async {
        setIdleTimer(false)
        let endDate = Date()
        recordDiary(completed: completed, end: endDate)
        await liveActivity.end(immediate: true)

        // Ausklang spielen wenn Session vollständig beendet (wie WorkoutProgramsView)
        if completed {
            let soundDuration = sounds.duration(of: WorkoutCue.ausklang)
            sounds.play(WorkoutCue.ausklang)
            // Kurz warten bis Sound fertig ist
            try? await Task.sleep(nanoseconds: UInt64((soundDuration + 0.3) * 1_000_000_000))
        }

        // Workout speichern
        if let start = workoutStart {
            if logWorkoutsAsMindfulness {
                // Mindfulness hat keinen Effort Score
                Task {
                    try? await HealthKitManager.shared.logMindfulness(start: start, end: endDate)
                }
                onClose()
            } else {
                // HIIT Workout: speichern und Effort Sheet zeigen (iOS 18+)
                do {
                    let workout = try await HealthKitManager.shared.logWorkout(
                        start: start,
                        end: endDate,
                        activity: HKWorkoutActivityType.highIntensityIntervalTraining
                    )
                    // iOS 18+: Effort Score abfragen
                    if #available(iOS 18.0, *), let workout = workout {
                        lastWorkout = workout
                        showEffortSheet = true
                        // onClose() wird von Sheet aufgerufen
                    } else {
                        onClose()
                    }
                } catch {
                    print("[Workout] Fehler beim Speichern: \(error)")
                    onClose()
                }
            }
        } else {
            onClose()
        }
    }
}

// MARK: - OverlayBackgroundEffect
private struct OverlayBackgroundEffect: ViewModifier {
    let isDimmed: Bool
    func body(content: Content) -> some View {
        content
            .blur(radius: isDimmed ? 6 : 0)
            .saturation(isDimmed ? 0.95 : 1)
            .brightness(isDimmed ? -0.02 : 0)
            .animation(.smooth(duration: 0.3), value: isDimmed)
            .allowsHitTesting(!isDimmed)
    }
}

// MARK: - Default Workout Sets (same as WorkoutProgramsView)
// Feste Kennungen (#117) — nie ändern, Claude erkennt Vorgaben daran wieder.
let defaultWorkoutSets: [WorkoutSet] = [
    WorkoutSet(
        id: UUID(uuidString: "5a1e8c32-7b4d-4f19-9c60-2d3e8a41b701")!,
        name: "Tabata Classic",
        emoji: "🔥",
        phases: [
            WorkoutPhase(name: "Burpees", workDuration: 20, restDuration: 10, exerciseId: "builtin.burpees"),
            WorkoutPhase(name: "Burpees", workDuration: 20, restDuration: 10, exerciseId: "builtin.burpees"),
            WorkoutPhase(name: "Burpees", workDuration: 20, restDuration: 10, exerciseId: "builtin.burpees"),
            WorkoutPhase(name: "Burpees", workDuration: 20, restDuration: 10, exerciseId: "builtin.burpees"),
            WorkoutPhase(name: "Burpees", workDuration: 20, restDuration: 10, exerciseId: "builtin.burpees"),
            WorkoutPhase(name: "Burpees", workDuration: 20, restDuration: 10, exerciseId: "builtin.burpees"),
            WorkoutPhase(name: "Burpees", workDuration: 20, restDuration: 10, exerciseId: "builtin.burpees"),
            WorkoutPhase(name: "Burpees", workDuration: 20, restDuration: 0, exerciseId: "builtin.burpees"),
        ],
        repetitions: 1,
        description: NSLocalizedString("Original Tabata protocol (Izumi Tabata, 1996): 8 rounds of 20s maximum intensity / 10s rest.", comment: "")
    ),
    WorkoutSet(
        id: UUID(uuidString: "9f3b72d4-1c85-4a6e-b2f7-6e0d54c8a912")!,
        name: "Core Circuit",
        emoji: "💪",
        phases: [
            WorkoutPhase(name: "Planke", workDuration: 45, restDuration: 15, exerciseId: "builtin.planke"),
            WorkoutPhase(name: "Seitliche Planke links", workDuration: 30, restDuration: 15, exerciseId: "builtin.seitliche-planke-links"),
            WorkoutPhase(name: "Seitliche Planke rechts", workDuration: 30, restDuration: 15, exerciseId: "builtin.seitliche-planke-rechts"),
            WorkoutPhase(name: "Fahrrad-Crunches", workDuration: 40, restDuration: 15, exerciseId: "builtin.fahrrad-crunches"),
            WorkoutPhase(name: "Beinheben", workDuration: 30, restDuration: 15, exerciseId: "builtin.beinheben"),
            WorkoutPhase(name: "Russian Twists", workDuration: 40, restDuration: 10, exerciseId: "builtin.russian-twists"),
        ],
        repetitions: 3,
        description: NSLocalizedString("Focuses on core stability and rotational strength.", comment: "")
    ),
    WorkoutSet(
        id: UUID(uuidString: "c47d09ab-e2f6-4358-8a1b-93b7f5d20c43")!,
        name: "Full Body Burn",
        emoji: "🏃",
        phases: [
            WorkoutPhase(name: "Burpees", workDuration: 30, restDuration: 20, exerciseId: "builtin.burpees"),
            WorkoutPhase(name: "Kniebeugen", workDuration: 40, restDuration: 20, exerciseId: "builtin.kniebeugen"),
            WorkoutPhase(name: "Liegestütze", workDuration: 30, restDuration: 20, exerciseId: "builtin.liegestuetze"),
            WorkoutPhase(name: "Mountain Climbers", workDuration: 30, restDuration: 20, exerciseId: "builtin.mountain-climbers"),
            WorkoutPhase(name: "Ausfallschritte", workDuration: 40, restDuration: 20, exerciseId: "builtin.ausfallschritte"),
            WorkoutPhase(name: "Planke", workDuration: 45, restDuration: 10, exerciseId: "builtin.planke"),
        ],
        repetitions: 3,
        description: NSLocalizedString("Full-body HIIT focused on functional movement patterns.", comment: "")
    ),
    WorkoutSet(
        id: UUID(uuidString: "2b86f1e7-04ca-4d92-a5e3-7c18d9b36f04")!,
        name: "Quick Burn",
        emoji: "🔥",
        phases: [
            WorkoutPhase(name: "Burpees", workDuration: 30, restDuration: 15, exerciseId: "builtin.burpees"),
            WorkoutPhase(name: "Mountain Climbers", workDuration: 30, restDuration: 15, exerciseId: "builtin.mountain-climbers"),
            WorkoutPhase(name: "Hampelmänner", workDuration: 30, restDuration: 15, exerciseId: "builtin.hampelmaenner"),
            WorkoutPhase(name: "Planke", workDuration: 30, restDuration: 0, exerciseId: "builtin.planke"),
        ],
        repetitions: 3,
        description: NSLocalizedString("Compact 6-minute workout for maximum efficiency.", comment: "")
    ),
]

#if DEBUG
#Preview {
    WorkoutTab()
        .environmentObject(StreakManager())
        .environmentObject(LiveActivityController())
}
#endif

#endif // os(iOS)

/// #36: macht die Bildschirmsperre (`isIdleTimerDisabled`) fuer UI-Tests lesbar: `on` = Sperre aus (App haelt wach).
private struct IdleTimerProbe: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { _ in
            Color.clear.frame(width: 1, height: 1)
                .accessibilityElement()
                .accessibilityIdentifier("workout.idleTimer")
                .testProbe(UIApplication.shared.isIdleTimerDisabled ? "on" : "off")
        }
        .allowsHitTesting(false)
        .probeOnly()
    }
}
