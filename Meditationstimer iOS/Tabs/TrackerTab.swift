//
//  TrackerTab.swift
//  Meditationstimer iOS
//
//  Created by Claude Code on 15.12.2025.
//  Updated: 19.12.2025 - Phase 2.1 + 2.2 TrackerTab UI
//
//  Main tab for custom trackers including NoAlc and user-defined trackers.
//

import SwiftUI
import SwiftData

#if os(iOS)

struct TrackerTab: View {
    @EnvironmentObject var streakManager: StreakManager
    @Environment(\.modelContext) private var modelContext

    // SwiftData Query for ALL active trackers
    // FEAT-tracker-drag-drop: Sort by displayOrder for user-defined ordering
    @Query(filter: ChallengeTrackerFilter.visible, sort: \Tracker.displayOrder)
    private var allTrackers: [Tracker]

    // Edit mode for drag & drop reordering
    @State private var editMode: EditMode = .inactive

    // Sheet states
    @State private var showingAddTracker = false
    @State private var trackerToEdit: Tracker?

    // #155: Karte "Heute" fuer Challenges (Rahmen aus UserDefaults, Eintraege aus den Challenge-Trackern)
    @Query(filter: #Predicate<Tracker> { $0.challengeItemId != nil }) private var challengeTrackers: [Tracker]
    @State private var challengeFrames: [ClaudeStoredChallenge] = []
    @State private var challengeToday = AppClock.now
    @State private var challengeSheetItem: ChallengeTodayItem?
    @State private var challengeCompletions = 0
    // #213: aus der Quelle erfuellte Ziel-Tage je itemId; neu geladen beim Oeffnen und bei Rueckkehr in den Vordergrund
    @Environment(\.scenePhase) private var scenePhase
    @State private var sourceDays: [String: Set<Date>] = [:]
    @State private var sourceReload = 0
    @State private var weekSourceDays: [String: Set<Date>] = [:]   // #177: erfuellte Tage der auto-Wochenkarten je itemId

    var body: some View {
        NavigationStack {
            // BUG 1 FIX: Explicit .vertical axis prevents horizontal wobble
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 20) {
                    ChallengeTodaySection(items: challengeItems + cardItems) { challengeSheetItem = $0 }

                    // Unified Trackers Section (NoAlc + Custom Trackers)
                    trackersSection

                    // Add Tracker Card
                    addTrackerCard
                }
                .padding(.horizontal)
                .padding(.bottom, 100)
            }
            .scrollBounceBehavior(.basedOnSize)
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // FEAT-tracker-drag-drop: EditButton for reordering (only with >1 trackers)
                ToolbarItem(placement: .topBarTrailing) {
                    if listTrackers.count > 1 {
                        EditButton()
                            .environment(\.editMode, $editMode)
                    }
                }
            }
            .sheet(isPresented: $showingAddTracker) {
                AddTrackerSheet()
            }
            .sheet(item: $trackerToEdit) { tracker in
                TrackerEditorSheet(tracker: tracker)
            }
            .sheet(item: $challengeSheetItem) { item in
                if let frame = challengeFrames.first(where: { $0.claude.itemId == item.itemId }) {
                    ChallengeCompleteSheet(frame: frame, item: item, today: challengeToday) { challengeCompletions += 1 }
                }
            }
            .sensoryFeedback(.success, trigger: challengeCompletions)
            .onAppear(perform: reloadChallenges)
            .onReceive(NotificationCenter.default.publisher(for: .claudeStoreDidChange)) { _ in reloadChallenges() }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in reloadChallenges() }
            .onChange(of: scenePhase) { _, phase in if phase == .active { reloadChallenges() } }
            .task(id: sourceReload) { await reloadSources(); await reloadWeekSources() }
        }
    }

    // MARK: - Trackers Section

    private var trackersSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(NSLocalizedString("Trackers", comment: "Trackers section header"))
                .font(.title3)
                .foregroundStyle(.secondary)
                .textCase(nil)
                .padding(.horizontal, 4)

            // All Trackers (including NoAlc) - sortable via drag & drop
            if !listTrackers.isEmpty {
                List {
                    ForEach(listTrackers) { tracker in
                        TrackerRow(tracker: tracker) {
                            trackerToEdit = tracker
                        }
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                    }
                    .onMove(perform: moveTrackers)
                }
                .listStyle(.plain)
                .environment(\.editMode, $editMode)
                .scrollDisabled(true)
                // Calculate height based on tracker types
                // Level-based trackers (3 rows: header, buttons, status) need ~200pt
                // Counter trackers (1 row) need ~130pt
                .frame(height: calculateListHeight())
            }
        }
    }

    private func reloadChallenges() {
        challengeFrames = ClaudeStore.loadChallenges(from: .standard)
        challengeToday = AppClock.now
        sourceReload += 1
    }

    /// #213: Minuten (app-eigene Sitzungen, Kalendertag) und Tagesregel der Ziel-Tracker; Lesefehler = Tag bleibt offen.
    private func reloadSources() async {
        let cal = Calendar.current, today = challengeToday
        let frames = challengeFrames.filter { $0.impulses.contains { $0.kind == .goal } }
        guard let from = frames.compactMap({ ChallengeProgress.startDay(from: $0.startDate, calendar: cal) }).min(),
              let end = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: today)) else { sourceDays = [:]; return }
        var minutes = [Date: ChallengeSource.DayMinutes]()
        if let raw = try? await HealthKitManager.shared.fetchDailyMinutesFiltered(from: from, to: end) {
            minutes = raw.mapValues { .init(meditation: ChallengeSource.wholeMinutes($0.mindfulnessMinutes),
                                            workout: ChallengeSource.wholeMinutes($0.workoutMinutes)) }
        }
        guard !Task.isCancelled else { return }
        var result = [String: Set<Date>]()
        for f in frames {
            var days = ChallengeSource.fulfilledDays(startDate: f.startDate, impulses: f.impulses, minutes: minutes,
                                                     trackerSuccessDays: [], today: today, calendar: cal)
            for id in Set(f.impulses.compactMap(\.goal?.trackerId)) {
                guard let tracker = goalTracker(id) else { continue }
                let only = f.impulses.map { $0.goal?.trackerId == id ? $0 : .init(text: "", moment: .day, question: nil) }
                days.formUnion(ChallengeSource.fulfilledDays(
                    startDate: f.startDate, impulses: only, minutes: [:],
                    trackerSuccessDays: tracker.successDays(from: from, to: today, calendar: cal), today: today, calendar: cal))
            }
            result[f.claude.itemId] = days
        }
        sourceDays = result
    }

    /// #177: Wochenkarten mit `auto`: Minuten ab Wochenbeginn bis heute bzw. gelungene Tage des Ziel-Trackers;
    /// Lesefehler oder unbekannter Tracker = Tag bleibt offen.
    private func reloadWeekSources() async {
        let cal = Calendar.current, today = challengeToday
        let cards = allTrackers.compactMap { t -> (id: String, goal: ChallengeTodayItem.Goal)? in
            guard let origin = t.claudeOrigin, origin.card?.rhythm != nil, let goal = origin.card?.answer.goal else { return nil }
            return (origin.itemId, goal)
        }
        guard !cards.isEmpty, let from = cal.dateInterval(of: .weekOfYear, for: today)?.start,
              let end = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: today)) else { weekSourceDays = [:]; return }
        var minutes = [Date: ChallengeSource.DayMinutes]()
        if let raw = try? await HealthKitManager.shared.fetchDailyMinutesFiltered(from: from, to: end) {
            minutes = raw.mapValues { .init(meditation: ChallengeSource.wholeMinutes($0.mindfulnessMinutes),
                                            workout: ChallengeSource.wholeMinutes($0.workoutMinutes)) }
        }
        guard !Task.isCancelled else { return }
        var result = [String: Set<Date>]()
        for card in cards {
            let success = card.goal.trackerId.flatMap(goalTracker)?.successDays(from: from, to: today, calendar: cal) ?? []
            result[card.id] = WeekRhythm.sourceDays(goal: card.goal, minutes: minutes, trackerSuccessDays: success,
                                                    today: today, calendar: cal)
        }
        weekSourceDays = result
    }

    /// #213: Ziel-Tracker zur Kennung der Lieferung (`builtin.noalc`, `own.<uuid>`, `claude.<id>`).
    private func goalTracker(_ id: String) -> Tracker? {
        allTrackers.first { t in
            id == "builtin.noalc" ? TrackerDayEntries.isNoAlc(t)
                : id.hasPrefix("own.") ? "own.\(t.id.uuidString)".lowercased() == id.lowercased() : t.claudeOrigin?.itemId == id
        }
    }

    private var listTrackers: [Tracker] { ChallengeTodayState.listTrackers(from: allTrackers) }

    private var cardItems: [ChallengeTodayItem] {
        ChallengeTodayState.cardItems(trackers: allTrackers, sourceDays: weekSourceDays, today: challengeToday, calendar: .current)
    }

    private var challengeItems: [ChallengeTodayItem] {
        var entries = [String: Set<Date>](), notes = [String: [Date: String]]()
        for tracker in challengeTrackers {
            guard let id = tracker.challengeItemId else { continue }
            for log in tracker.logs {
                entries[id, default: []].insert(log.timestamp)
                if let note = log.note { notes[id, default: [:]][log.timestamp] = note }
            }
        }
        return ChallengeTodayState.items(frames: challengeFrames, entryDaysByItemId: entries, notesByItemId: notes,
                                         sourceDaysByItemId: sourceDays, today: challengeToday, calendar: .current,
                                         locale: .current).map { item in
            var item = item   // #213: Name eines Claude-Trackers, der beim Annehmen noch nicht bekannt war
            if let id = item.goal?.trackerId, item.goal?.trackerName?.isEmpty ?? true { item.goal?.trackerName = goalTracker(id)?.name }
            return item
        }
    }

    // MARK: - List Height Calculation

    /// Calculate the total height needed for the trackers list
    /// Level-based trackers need more height (3 rows) than counter trackers (1 row)
    private func calculateListHeight() -> CGFloat {
        var totalHeight: CGFloat = 0
        for tracker in listTrackers {
            // Check if tracker is level-based (has levels array)
            if tracker.levels != nil && !(tracker.levels?.isEmpty ?? true) {
                // Level-based: header + buttons + status + GlassCard padding + list row insets
                totalHeight += 200
            } else {
                // Counter: single row + GlassCard padding + list row insets
                totalHeight += 130
            }
        }
        return totalHeight
    }

    // MARK: - Drag & Drop Handler

    private func moveTrackers(from source: IndexSet, to destination: Int) {
        // Create mutable copy of current order
        var trackers = listTrackers

        // Perform the move
        trackers.move(fromOffsets: source, toOffset: destination)

        // Update displayOrder for all trackers
        for (index, tracker) in trackers.enumerated() {
            tracker.displayOrder = index
        }

        // Persist changes
        try? modelContext.save()
    }

    // MARK: - Add Tracker Card

    private var addTrackerCard: some View {
        Button(action: { showingAddTracker = true }) {
            GlassCard {
                HStack {
                    Spacer()
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(.blue)
                    Text(NSLocalizedString("Add Tracker", comment: "Add tracker button"))
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Spacer()
                }
                .frame(minHeight: 60)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("addTrackerButton")
    }
}

#if DEBUG
#Preview {
    TrackerTab()
        .environmentObject(StreakManager())
        .modelContainer(for: [Tracker.self, TrackerLog.self], inMemory: true)
}
#endif

#endif // os(iOS)
