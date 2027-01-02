//
//  MeditationTab.swift
//  Meditationstimer iOS
//
//  Created by Claude Code on 15.12.2025.
//
//  Combines OffenView (Free Meditation) and AtemView (Breathing Presets) into a unified tab.
//  Phase 1.1: Flat card structure - all cards visible in a single ScrollView.
//
//  Layout:
//  - ScrollView containing:
//    - OpenMeditationCard (Timer setup at top)
//    - Breathing Preset Rows (all presets visible)
//    - AddPresetCard (create new preset)

import SwiftUI

#if os(iOS)

struct MeditationTab: View {
    @EnvironmentObject var engine: TwoPhaseTimerEngine
    @EnvironmentObject var streakManager: StreakManager
    @EnvironmentObject var liveActivity: LiveActivityController

    // Breathing preset state (from AtemView)
    @State private var presets: [AtemView.Preset] = []
    @State private var showingEditor: AtemView.Preset? = nil
    @State private var newDraftId: UUID? = nil
    @State private var showingInfo: AtemView.Preset? = nil
    @State private var runningPreset: AtemView.Preset? = nil
    @State private var editMode: EditMode = .inactive   // #402: Reihenfolge der Uebungen ziehen
    @State private var showSettings = false

    // Open Meditation state (from OffenView)
    @AppStorage("phase1Minutes") private var phase1Minutes: Int = 10
    @AppStorage("phase2Minutes") private var phase2Minutes: Int = 5
    @AppStorage("bellEveryMinutes") private var bellEveryMinutes: Int = 0   // #167: 0 = aus
    // #167: beim Start festgehalten (Brücke FlowSpec), Änderung wirkt erst bei der nächsten Meditation
    @State private var bellEverySnapshot = 0
    @State private var bellOffsets: [Int] = []
    @State private var bellLastIndex: Int? = nil
    @AppStorage("introText") private var introText: String = ""   // #168: leer = kein Einstiegstext
    @FocusState private var introFocused: Bool
    @State private var introSelection: TextSelection? = nil
    @State private var introSnapshot: String? = nil
    @State private var reflection: ReflectionTarget? = nil   // #395: Sitzung mit Satz, deren Rueckblick das Blatt erfragt
    @State private var sessionStart = Date()
    @State private var showOffenInfo = false

    // Session-related states
    @State private var showHealthAlert = false
    @State private var showConflictAlert: Bool = false
    @State private var conflictOwnerId: String? = nil
    @State private var conflictTitle: String? = nil
    @State private var showLocalConflictAlert: Bool = false
    @State private var lastState: TwoPhaseTimerEngine.State = .idle

    // Audio players
    @State private var gong = GongPlayer()
    @State private var bgAudio = BackgroundAudioKeeper()
    @State private var ambientPlayer = AmbientSoundPlayer()
    @State private var pendingEndStop: DispatchWorkItem?
    @State private var didPlayPhase2Gong = false

    // AppStorage settings
    @AppStorage("logMeditationAsYogaWorkout") private var logMeditationAsYogaWorkout: Bool = false
    @AppStorage("askAfterMeditation") private var askAfterMeditation: Bool = true   // #421
    @AppStorage("ambientSound") private var ambientSoundRaw: String = AmbientSound.none.rawValue
    @AppStorage("ambientSoundOffenEnabled") private var ambientSoundOffenEnabled: Bool = false
    @AppStorage("ambientSoundVolume") private var ambientSoundVolume: Int = 45
    @AppStorage("countdownBeforeStart") private var countdownBeforeStart: Int = 0
    @State private var showCountdown = false

    private var ambientSound: AmbientSound {
        AmbientSound(rawValue: ambientSoundRaw) ?? .none
    }

    private let presetsKey = "atemPresets"
    private let emojiChoices: [String] = ["🧘","🪷","🌬️","🫁","🌿","🌀","✨","🔷","🔶","💠"]

    // Default presets (same as AtemView)
    // Feste Kennungen (#117) — nie ändern, Claude erkennt Vorgaben daran wieder.
    static let defaultPresets: [AtemView.Preset] = [
        .init(id: UUID(uuidString: "e1d5a3c9-6f28-47b0-9d14-b5a07e8c2f65")!, name: "Box Breathing", emoji: "🧘", inhale: 4, holdIn: 4, exhale: 4, holdOut: 4, repetitions: 10,
              description: NSLocalizedString("Navy SEAL technique for stress reduction. Proven effective at lowering cortisol levels.", comment: "")),
        .init(id: UUID(uuidString: "73c9b0f4-8a2e-4e61-bf05-1d6c4a97e836")!, name: "Calming Breath", emoji: "🌬️", inhale: 4, holdIn: 0, exhale: 6, holdOut: 0, repetitions: 10,
              description: NSLocalizedString("Activates the parasympathetic nervous system through extended exhalation. Ideal for relaxation.", comment: "")),
        .init(id: UUID(uuidString: "a8f24d61-3b97-4c0a-8e72-f40b6d1359c7")!, name: "Coherent Breathing", emoji: "💠", inhale: 5, holdIn: 0, exhale: 5, holdOut: 0, repetitions: 12,
              description: NSLocalizedString("Optimizes heart coherence (HRV). Most scientifically studied for cardiovascular health. 6 breaths/min.", comment: "")),
        .init(id: UUID(uuidString: "0d6e9b35-c7a1-4f83-a248-8b9e31f5d078")!, name: "Deep Calm", emoji: "🪷", inhale: 7, holdIn: 0, exhale: 5, holdOut: 0, repetitions: 8,
              description: NSLocalizedString("Deep calming through gentle rhythm. Promotes mental clarity.", comment: "")),
        .init(id: UUID(uuidString: "4f91c7e8-52d0-4b3a-9c86-a2e7d0481b59")!, name: "Relaxing Breath", emoji: "🌿", inhale: 4, holdIn: 7, exhale: 8, holdOut: 0, repetitions: 10,
              description: NSLocalizedString("Dr. Andrew Weil's sleep technique. Based on Pranayama, calming for stress and anxiety.", comment: "")),
        .init(id: UUID(uuidString: "b3a07f52-9e64-4d1c-85f9-3c5d82e6a41a")!, name: "Rhythmic Breath", emoji: "🫁", inhale: 6, holdIn: 3, exhale: 6, holdOut: 3, repetitions: 8,
              description: NSLocalizedString("Balanced rhythm with brief holds. Balance between activation and relaxation.", comment: ""))
    ]

    // #61 Runde 61-2: Erinnerung angetippt → Zeile ins Bild
    @ObservedObject private var router = ReminderRouter.shared
    @State private var reminderScroll = ScrollPosition(idType: String.self)

    private func scrollToReminderHighlight() {
        guard let h = router.highlight, h.tab == .meditation else { return }
        withAnimation(.smooth) { reminderScroll.scrollTo(id: h.rowId, anchor: .center) }
    }

    private var isSessionActive: Bool {
        if case .phase1 = engine.state { return true }
        if case .phase2 = engine.state { return true }
        return false
    }

    // MARK: - Breathing Presets
    @ViewBuilder
    private var presetRows: some View {
        if editMode.isEditing && presets.count > 1 { reorderList } else { presetCards }
    }

    /// #402: Umsortieren wie bei den Workouts (#403); die freie Meditation steht ausserhalb dieser Liste.
    private var reorderList: some View {
        List {
            ForEach(presets) { preset in
                HStack(spacing: 12) {
                    Text(preset.emoji).font(.title2)
                    Text(preset.name).font(.headline)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("atem.reorder.\(preset.name)")
                .listRowBackground(Color.clear)
            }
            .onMove { from, to in
                presets.move(fromOffsets: from, toOffset: to)
                savePresets()
            }
        }
        .listStyle(.plain)
        .environment(\.editMode, $editMode)
        .scrollDisabled(true)
        .reorderListHeight(estimate: CGFloat(presets.count) * 56 + 8)
        .padding(.horizontal, 16)
    }

    private var presetCards: some View {
        ForEach(presets) { preset in
            AtemView.Row(
                preset: preset,
                play: { runningPreset = preset },
                edit: { showingEditor = preset },
                showInfo: { showingInfo = preset }
            )
            .reminderHighlight(rowId: SessionDiary.programId(claudeItemId: preset.claude?.itemId, uuid: preset.id), tab: .meditation)
            .padding(.horizontal, 16)
            .id(SessionDiary.programId(claudeItemId: preset.claude?.itemId, uuid: preset.id))
        }
    }

    var body: some View {
        ZStack {
            NavigationStack {
                ScrollView {
                    VStack(spacing: 16) {
                        // MARK: - Open Meditation Section Header (outside card)
                        HStack(spacing: 8) {
                            Text(NSLocalizedString("Open Meditation", comment: "Section title"))
                                .font(.headline)
                                .foregroundStyle(.secondary)
                            InfoButton { showOffenInfo = true }
                            Spacer()
                        }
                        .padding(.horizontal, 20)

                        // MARK: - Open Meditation Card
                        openMeditationCard
                            .padding(.horizontal, 16)

                        // MARK: - Breathing Exercises Section Header
                        HStack {
                            Text(NSLocalizedString("Breathing Exercises", comment: "Section title"))
                                .font(.headline)
                                .foregroundStyle(.secondary)
                                .accessibilityIdentifier("atem.list.heading")
                            Spacer()
                            if presets.count > 1 {
                                Button(LocalizedStringKey(editMode.isEditing ? "Done" : "Edit")) {
                                    withAnimation(.smooth) { editMode = editMode.isEditing ? .inactive : .active }
                                }
                                .font(.body)
                                .accessibilityIdentifier("atem.list.editToggle")
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 8)

                        // MARK: - Breathing Presets
                        presetRows
                        if TestProbe.isActive {
                            Color.clear.frame(width: 1, height: 1).accessibilityElement()
                                .accessibilityIdentifier("atem.list.order")
                                .testProbe(presets.map(\.name).joined(separator: "|")).probeOnly()
                        }

                        // MARK: - Add Preset Card
                        AtemView.AddPresetCard {
                            let fresh = AtemView.Preset(
                                name: "New Preset",
                                emoji: emojiChoices.randomElement() ?? "🧘",
                                inhale: 4, holdIn: 0, exhale: 4, holdOut: 0, repetitions: 10
                            )
                            newDraftId = fresh.id
                            showingEditor = fresh
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 100) // Space for tab bar
                    }
                    .padding(.top, 8)
                }
                .scrollPosition($reminderScroll)
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: router.highlight) { _, _ in scrollToReminderHighlight() }
                .onChange(of: isSessionActive || runningPreset != nil) { _, running in router.sessionRunning = running }
                .toolbar {
                    if !isSessionActive && runningPreset == nil {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(action: { showSettings = true }) {
                                Image(systemName: "gearshape")
                                    .accessibilityLabel("Settings")
                            }
                        }
                    }
                }
                .toolbar(isSessionActive || runningPreset != nil ? .hidden : .visible, for: .tabBar)
                .fullScreenCover(isPresented: $showSettings) {
                    SettingsSheet()
                }
                .sheet(item: $reflection) { target in
                    ReflectionSheet(intention: target.intention) { carried, note in
                        SessionDiary().setReflection(id: target.id, carried: carried, note: note)
                    }
                }
                .sheet(isPresented: $showOffenInfo) {
                    InfoSheet(
                        title: "Open Meditation",
                        description: "The two-phase timer helps you practice meditation with a structured approach. Set your meditation duration and an optional closing phase.",
                        usageTips: [
                            "Duration: Main meditation session",
                            "Closing: Wind-down and reflection (optional)",
                            "Gong sounds mark phase transitions",
                            "Sessions are automatically logged in Apple Health",
                            "Timer runs in foreground only"
                        ]
                    )
                }
                .sheet(item: $showingEditor) { preset in
                    AtemView.EditorView(
                        preset: preset,
                        isNew: !presets.contains(where: { $0.id == preset.id }),
                        onSave: { edited in
                            guard let updated = ClaudeStore.savingEdit(edited, original: preset, in: presets,
                                                                       modifiedAt: \.modifiedAt, now: Date(),
                                                                       isNew: preset.id == newDraftId) else { return }
                            presets = updated
                            savePresets()
                        },
                        onDelete: { id in
                            if let i = presets.firstIndex(where: { $0.id == id }) {
                                presets.remove(at: i)
                            }
                            savePresets()
                            SmartReminderEngine.shared.scheduleNotifications()   // #178: Ziel weg -> neu planen
                        }
                    )
                }
                .sheet(item: $showingInfo) { preset in
                    AtemView.PresetInfoSheet(preset: preset)
                }
                .onAppear {
                    loadPresets()
                    lastState = engine.state
                    DispatchQueue.main.async { scrollToReminderHighlight() }
                    // Fix invalid stored values
                    if phase1Minutes < 1 { phase1Minutes = 10 }
                    if phase2Minutes < 1 { phase2Minutes = 5 }
                }
                .onReceive(NotificationCenter.default.publisher(for: .claudeStoreDidChange)) { _ in
                    loadPresets()
                }
                .onChange(of: engine.state) { _, newValue in
                    handleEngineStateChange(newValue)
                }
                .alert(NSLocalizedString("Health Access", comment: "Alert title"), isPresented: $showHealthAlert) {
                    Button(NSLocalizedString("Cancel", comment: "Alert button"), role: .cancel) {}
                        .accessibilityIdentifier("health.alert.cancel")
                    Button(NSLocalizedString("Allow", comment: "Alert button")) {
                        Task {
                            do {
                                try await HealthKitManager.shared.requestAuthorization()
                                beginSessionAfterCountdown()
                            } catch {
                                print("HealthKit authorization failed: \(error)")
                            }
                        }
                    }
                    .accessibilityIdentifier("health.alert.allow")
                } message: {
                    Text(NSLocalizedString("This app can record your meditations in Apple Health to track your progress. Do you want to allow this?", comment: ""))
                }
                .fullScreenCover(isPresented: $showCountdown) {
                    CountdownOverlayView(
                        totalSeconds: countdownBeforeStart,
                        onComplete: {
                            showCountdown = false
                            beginSessionAfterCountdown()
                        },
                        onCancel: {
                            showCountdown = false
                            ambientPlayer.stop()
                        }
                    )
                }
            }
            .modifier(OverlayBackgroundEffect(isDimmed: isSessionActive || runningPreset != nil))

            // MARK: - Open Meditation Session Overlay
            if case .phase1 = engine.state {
                RunCard(title: "Meditation", intro: introSnapshot, endDate: engine.phase1EndDate ?? Date(), totalSeconds: phase1Minutes * 60, phase: 1,
                        bellMarks: bellOffsets.map { Double($0) / Double(phase1Minutes * 60) },
                        bellLabel: bellRunningLabel) {
                    Task { await endSession(manual: true) }
                }
                .padding(.horizontal, 20)
                .transition(.scale.combined(with: .opacity))
                .animation(.smooth(duration: 0.3), value: engine.state)
                .zIndex(2)
            } else if case .phase2 = engine.state {
                RunCard(title: NSLocalizedString("Closing", comment: "Phase 2 session title"), intro: introSnapshot, endDate: engine.endDate ?? Date(), totalSeconds: phase2Minutes * 60, phase: 2) {
                    Task { await endSession(manual: true) }
                }
                .padding(.horizontal, 20)
                .transition(.scale.combined(with: .opacity))
                .animation(.smooth(duration: 0.3), value: engine.state)
                .zIndex(2)
            }

            // MARK: - Breathing Session Overlay
            if let preset = runningPreset {
                AtemView.SessionCard(preset: preset) { runningPreset = nil }
                    .environmentObject(liveActivity)
                    .transition(.scale.combined(with: .opacity))
                    .zIndex(2)
            }
        }
    }

    // MARK: - Open Meditation Card
    private var openMeditationCard: some View {
        // Card only - header is now in body (like "Breathing Exercises" pattern)
        GlassCard {
            VStack(spacing: 16) {
                // Picker Section
                HStack(alignment: .center, spacing: 20) {
                    // Left column: Emojis + Labels
                    VStack(spacing: 28) {
                        VStack(spacing: 6) {
                            Text("🧘")
                                .font(.system(size: 56))
                            Text(NSLocalizedString("Duration", comment: "Phase 1 label"))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        VStack(spacing: 6) {
                            Text("🪷")
                                .font(.system(size: 56))
                            Text(NSLocalizedString("Closing", comment: "Phase 2 label"))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(minWidth: 110, alignment: .center)

                    // Right column: Wheel pickers
                    VStack(spacing: 24) {
                        Picker("Duration (min)", selection: $phase1Minutes) {
                            ForEach(1..<61) { value in
                                Text("\(value)").tag(value)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.wheel)
                        .frame(width: 160, height: 130)
                        .clipped()

                        Picker("Closing (min)", selection: $phase2Minutes) {
                            ForEach(1..<61) { value in
                                Text("\(value)").tag(value)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.wheel)
                        .frame(width: 160, height: 130)
                        .clipped()
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }

                bellRow

                introField

                // Start Button
                Button(action: startOpenMeditation) {
                    Image(systemName: "play.circle.fill")
                        .resizable()
                        .frame(width: 96, height: 96)
                        .foregroundStyle(.tint)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Actions

    private func startOpenMeditation() {
        introFocused = false
        Task { @MainActor in
            if !(await HealthKitManager.shared.isAuthorized()) {
                showHealthAlert = true
                return
            }
            guard engine.state == .idle else {
                showLocalConflictAlert = true
                return
            }
            if countdownBeforeStart > 0 {
                if ambientSoundOffenEnabled {
                    ambientPlayer.setVolume(percent: ambientSoundVolume)
                    ambientPlayer.start(sound: ambientSound)
                }
                showCountdown = true
            } else {
                beginSessionAfterCountdown()
            }
        }
    }

    // MARK: - Einstiegstext (#168)
    private var introHint: String { "✎ " + NSLocalizedString("Add a phrase or mantra", comment: "Intro text hint") }
    private var introName: String { NSLocalizedString("Phrase or mantra", comment: "Intro text field label") }

    private var introField: some View {
        TextField(text: $introText, selection: $introSelection,
                  prompt: Text(introHint).foregroundStyle(.tint), axis: .vertical) {
            Text(introName)
        }
        .lineLimit(1...6)
        .font(.callout.italic())
        .foregroundStyle(.secondary)
        .focused($introFocused)
        .accessibilityLabel(introText.isEmpty ? introHint : introName)
        .accessibilityIdentifier("meditation.introText")
        .onChange(of: introText) { _, new in
            let clamped = IntroText.clamped(new)
            if clamped != new { introText = clamped }
        }
        .onChange(of: introFocused) { _, focused in
            guard focused else { introText = IntroText.normalized(introText) ?? ""; return }
            // Antippen zum Ändern: Cursor ans Ende des gespeicherten Satzes
            DispatchQueue.main.async { introSelection = TextSelection(insertionPoint: introText.endIndex) }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(NSLocalizedString("Done", comment: "Keyboard done button")) { introFocused = false }
            }
        }
    }

    // MARK: - Intervallglocken (#167)
    private static let bellChoices = [0, 1, 2, 3, 5, 10, 15, 20, 30]

    private func bellChoiceTitle(_ minutes: Int) -> String {
        minutes == 0 ? NSLocalizedString("Off", comment: "Bell interval off")
            : String(format: NSLocalizedString("%lld Min", comment: "Bell interval choice"), minutes)
    }

    private var bellValueText: String {
        switch bellEveryMinutes {
        case 0: return NSLocalizedString("Off", comment: "Bell interval off")
        case 1: return NSLocalizedString("every min", comment: "Bell interval every minute")
        default: return String(format: NSLocalizedString("every %lld min", comment: "Bell interval value"), bellEveryMinutes)
        }
    }

    private var bellRow: some View {
        Menu {
            ForEach(Self.bellChoices, id: \.self) { minutes in
                Button(bellChoiceTitle(minutes)) { bellEveryMinutes = minutes }
            }
        } label: {
            HStack {
                Text("🔔 " + NSLocalizedString("Bell", comment: "Interval bell row title"))
                Spacer()
                Text(bellValueText).foregroundStyle(.secondary)
            }
            .font(.callout)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("meditation.bellInterval")
    }

    private var bellRunningLabel: String? {
        guard !bellOffsets.isEmpty else { return nil }
        return bellEverySnapshot == 1
            ? NSLocalizedString("Bell every minute", comment: "Bell label while running")
            : String(format: NSLocalizedString("Bell every %lld minutes", comment: "Bell label while running"), bellEverySnapshot)
    }

    private func playDueBell() {
        guard let start = engine.startDate else { return }
        let r = IntervalBells.bellToPlay(elapsed: Date().timeIntervalSince(start), offsets: bellOffsets, lastIndex: bellLastIndex)
        bellLastIndex = r.lastIndex
        if r.play != nil { gong.play(named: IntervalBells.sound) }
    }

    private func beginSessionAfterCountdown() {
        let now = Date()
        engine.start(phase1Minutes: phase1Minutes, phase2Minutes: phase2Minutes)
        bellEverySnapshot = bellEveryMinutes
        introSnapshot = IntroText.normalized(introText)
        bellOffsets = FlowSpec(meditationMinutes: phase1Minutes, bellEveryMinutes: bellEveryMinutes).bellOffsets
        bellLastIndex = nil
        guard let phase1End = engine.phase1EndDate else { return }

        let result = liveActivity.requestStart(title: "Meditation", phase: 1, endDate: phase1End, ownerId: "OffenTab")
        switch result {
        case .started, .failed:
            sessionStart = now
            setIdleTimer(true)
            bgAudio.start()
            if ambientSoundOffenEnabled {
                ambientPlayer.setVolume(percent: ambientSoundVolume)
                ambientPlayer.start(sound: ambientSound)
            }
            gong.play(named: "gong-ende")
        case .conflict(let existingOwner, let existingTitle):
            conflictOwnerId = existingOwner
            conflictTitle = existingTitle.isEmpty ? "Another Timer" : existingTitle
            showConflictAlert = true
        }
    }

    private func handleEngineStateChange(_ newValue: TwoPhaseTimerEngine.State) {
        var gongPlayed = false
        // Phase 1 → Phase 2 transition
        if case .phase1 = lastState, case .phase2 = newValue {
            gong.play(named: "gong-dreimal")
            gongPlayed = true
            didPlayPhase2Gong = true
            if let phase2End = engine.endDate {
                Task { await liveActivity.update(phase: 2, endDate: phase2End, isPaused: false) }
            }
        }
        // Direct Phase 2 entry
        else if case .phase2 = newValue, didPlayPhase2Gong == false {
            gong.play(named: "gong-dreimal")
            gongPlayed = true
            didPlayPhase2Gong = true
            if let phase2End = engine.endDate {
                Task { await liveActivity.update(phase: 2, endDate: phase2End, isPaused: false) }
            }
        }
        // Natural end
        if newValue == .finished {
            Task { await endSession(manual: false) }
        }
        // Manual end/cancel
        if case .idle = newValue, lastState != .idle, lastState != .finished {
            pendingEndStop?.cancel()
            pendingEndStop = nil
            didPlayPhase2Gong = false
        }
        if case .phase1 = newValue,
           IntervalBells.shouldCheckBell(inPhase1: true, gongPlayedThisPass: gongPlayed) { playDueBell() }
        lastState = newValue
    }

    private func endSession(manual: Bool) async {
        // #49: Tagebuch, tatsaechlich gelaufene Phase 1, unabhaengig vom Health-Ergebnis
        if let phase1End = engine.phase1EndDate {
            let ran = sessionStart.distance(to: min(Date(), phase1End))
            if ran > 5 {
                let id = SessionDiary().record(kind: .meditation, programId: nil, startedAt: sessionStart,
                                               durationSeconds: Int(ran.rounded()), completed: !manual, intention: introSnapshot)
                // #395: Rueckblick nur mit Satz; ohne Satz endet die Meditation still. #421: abschaltbar
                if askAfterMeditation, let intention = introSnapshot { reflection = ReflectionTarget(id: id, intention: intention) }
            }
        }
        // Log to HealthKit
        if let phase1End = engine.phase1EndDate, sessionStart.distance(to: phase1End) > 5 {
            do {
                if logMeditationAsYogaWorkout {
                    try await HealthKitManager.shared.logWorkout(start: sessionStart, end: phase1End, activity: .yoga)
                } else {
                    try await HealthKitManager.shared.logMindfulness(start: sessionStart, end: phase1End)
                }
            } catch {
                print("HealthKit logging failed: \(error)")
            }
        }

        if !manual {
            gong.play(named: "gong-ende") {
                self.pendingEndStop?.cancel()
                let work = DispatchWorkItem { [bgAudio = self.bgAudio, ambientPlayer = self.ambientPlayer] in
                    bgAudio.stop()
                    ambientPlayer.stop()
                }
                self.pendingEndStop = work
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
            }
            resetSession(stopAudio: false)
        } else {
            bgAudio.stop()
            ambientPlayer.stop()
            resetSession(stopAudio: false)
        }
    }

    private func resetSession(stopAudio: Bool = true) {
        engine.cancel()
        pendingEndStop?.cancel()
        pendingEndStop = nil
        didPlayPhase2Gong = false
        bellLastIndex = nil
        bellOffsets = []
        sessionStart = Date()
        showConflictAlert = false
        conflictOwnerId = nil
        conflictTitle = nil
        showLocalConflictAlert = false
        if stopAudio {
            bgAudio.stop()
            ambientPlayer.stop()
        }
        setIdleTimer(false)
        Task { await liveActivity.end() }
        lastState = .idle
    }

    private func setIdleTimer(_ disabled: Bool) {
        #if canImport(UIKit)
        UIApplication.shared.isIdleTimerDisabled = disabled
        #endif
    }

    // MARK: - Preset Persistence

    private func loadPresets() {
        let loaded = ClaudeStore.loadPresets(from: .standard)
        presets = loaded.list
        if loaded.state == .stored,
           let data = UserDefaults.standard.data(forKey: presetsKey),
           let stored = try? JSONDecoder().decode([AtemView.Preset].self, from: data),
           stored != presets {
            savePresets()
        }
    }

    /// Pure migration: back-fills missing descriptions of default presets, appends missing defaults (by name).
    static func migratingPresets(_ stored: [AtemView.Preset]) -> [AtemView.Preset] {
        var result = stored
        for i in result.indices where result[i].description == nil {
            if let d = defaultPresets.first(where: { $0.name == result[i].name }), d.description != nil {
                result[i].description = d.description
            }
        }
        for d in defaultPresets where !result.contains(where: { $0.name == d.name || $0.id == d.id }) { result.append(d) }
        return result
    }

    private func savePresets() {
        if let data = try? JSONEncoder().encode(presets) {
            UserDefaults.standard.set(data, forKey: presetsKey)
        }
    }
}

// MARK: - RunCard (from OffenView)
private struct RunCard: View {
    let title: String
    var intro: String? = nil   // #168/#191: Satz ersetzt in Phase 1 und Ausklang den Titel
    let endDate: Date
    let totalSeconds: Int
    let phase: Int
    var bellMarks: [Double] = []
    var bellLabel: String? = nil
    var onEnd: () -> Void

    @State private var currentTime = Date()
    @State private var timer: Timer?

    /// #191: Schrift nach Laenge des Satzes (IntroText.size).
    static func font(for text: String) -> Font {
        switch IntroText.size(for: text) {
        case .large: return .title
        case .medium: return .title3
        case .small: return .body
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            if let intro {
                Text(intro)
                    .font(Self.font(for: intro).italic())
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(6)
                    .minimumScaleFactor(0.5)
                    .accessibilityIdentifier("meditation.runIntro")
                if phase == 2 {
                    Text(NSLocalizedString("Closing", comment: "Phase 2 label"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("meditation.runPhase")
                }
            } else {
                Text(title)
                    .font(.title3.weight(.semibold))
                    .textCase(.uppercase)
            }

            let progress = max(0, min(1, (endDate.timeIntervalSince(currentTime)) / Double(totalSeconds)))
            ZStack {
                CircularRing(progress: progress, lineWidth: 30, bellMarks: bellMarks)
                    .aspectRatio(1, contentMode: .fit)
                    .frame(width: 320, height: 320)
                Text(phase == 1 ? "🧘" : "🪷")
                    .font(.system(size: 64, weight: .semibold))
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("meditation.ring")

            if let bellLabel {
                Text(bellLabel)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("meditation.bellLabel")
            }

            Button(NSLocalizedString("End", comment: "Button to end session")) {
                onEnd()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(.red)
        }
        .frame(maxWidth: 420)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemBackground))
        #if DEBUG
        .liveHeldProbe()  // #247 AC-3: was ActivityKit haelt, nur UI-Test
        #endif
        .onAppear {
            timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
                currentTime = Date()
            }
        }
        .onDisappear {
            timer?.invalidate()
            timer = nil
        }
    }
}

// MARK: - Rueckblick zum Satz (#395, ersetzt "Thema danach" aus #191)
private struct ReflectionTarget: Identifiable {
    let id: UUID
    let intention: String
}

private struct ReflectionSheet: View {
    let intention: String
    /// Antwort und Notiz; Ueberspringen und Wegwischen speichern nichts.
    var onSave: (SessionDiaryEntry.Carried?, String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var carried: SessionDiaryEntry.Carried?
    @State private var note = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text(NSLocalizedString("Your sentence for this meditation", comment: "Reflection: sentence header"))
                    .font(.subheadline).foregroundStyle(.secondary)
                Text(intention)
                    .font(.title3.weight(.semibold))
                    .accessibilityIdentifier("meditation.reflection.intention")
                Text(NSLocalizedString("Did it carry you?", comment: "Reflection question"))
                    .font(.headline)
                    .padding(.top, 4)
                HStack(spacing: 8) {
                    ForEach(SessionDiaryEntry.Carried.allCases, id: \.self) { option in
                        answerButton(option)
                    }
                }
                TextField(NSLocalizedString("A note (optional)", comment: "Reflection note field"), text: $note)
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: note) { _, value in if value.count > 200 { note = String(value.prefix(200)) } }
                    .accessibilityIdentifier("meditation.reflection.note")
                Spacer()
            }
            .padding()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("meditation.reflection.sheet")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(NSLocalizedString("Skip", comment: "Skip button")) { dismiss() }
                        .accessibilityIdentifier("meditation.reflection.skip")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(NSLocalizedString("Done", comment: "Done button")) { onSave(carried, note); dismiss() }
                        .accessibilityIdentifier("meditation.reflection.done")
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func answerButton(_ option: SessionDiaryEntry.Carried) -> some View {
        Button { carried = carried == option ? nil : option } label: {
            Text(Self.title(option))
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(carried == option ? Color.accentColor : Color.secondary.opacity(0.15))
                .foregroundStyle(carried == option ? Color.white : Color.primary)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: carried)
        .accessibilityIdentifier("meditation.reflection.carried.\(option.rawValue)")
        .accessibilityAddTraits(carried == option ? .isSelected : [])
    }

    private static func title(_ option: SessionDiaryEntry.Carried) -> String {
        switch option {
        case .yes: return NSLocalizedString("Yes", comment: "Reflection answer: carried")
        case .partly: return NSLocalizedString("Partly", comment: "Reflection answer: partly carried")
        case .barely: return NSLocalizedString("Barely", comment: "Reflection answer: barely carried")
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

#if DEBUG
#Preview {
    MeditationTab()
        .environmentObject(TwoPhaseTimerEngine())
        .environmentObject(StreakManager())
        .environmentObject(LiveActivityController())
}
#endif

#endif // os(iOS)
