//
//  HabitSourceLoader.swift — #267 D3: Minuten und Ziel-Gewohnheiten laden und auswerten, gemeinsam fuer Reiter und Abschrift.
//

import Foundation

struct HabitSourceLoader {
    typealias Minutes = [Date: ChallengeSource.DayMinutes]   // Schluessel = Tagesbeginn
    typealias Fetch = (_ from: Date, _ to: Date) async throws -> Minutes   // [from, to)
    struct StageSum: Equatable { let stage: Int; let met: Int; let of: Int }

    private let fetch: (_ from: Date, _ to: Date, Calendar) async throws -> Minutes
    init(fetch: @escaping Fetch) { self.fetch = { from, to, _ in try await fetch(from, to) } }
    private init(dated: @escaping (Date, Date, Calendar) async throws -> Minutes) { fetch = dated }

    #if DEBUG
    /// #337: Zahl der Health-Abfragen, nur fuer Tests.
    nonisolated(unsafe) static var healthFetchCount = 0
    #endif

    /// App-eigene Sitzungen aus Health je Kalendertag.
    init() {
        self.init { from, to in
            #if DEBUG
            Self.healthFetchCount += 1
            #endif
            return try await HealthKitManager.shared.fetchDailyMinutesFiltered(from: from, to: to).mapValues {
                .init(meditation: ChallengeSource.wholeMinutes($0.mindfulnessMinutes), workout: ChallengeSource.wholeMinutes($0.workoutMinutes))
            }
        }
    }

    // MARK: - Tagebuch der App (#337), Quelle der Abschrift

    private struct DiaryIncomplete: Error {}

    /// Minuten aus dem Tagebuch; unlesbar oder voll (aeltere Tage koennen fehlen) = nicht lesbar.
    static func diary(_ defaults: UserDefaults) -> HabitSourceLoader {
        HabitSourceLoader(dated: { from, to, calendar in
            guard let entries = diaryEntries(defaults), entries.count < 1000,
                  let today = calendar.date(byAdding: .day, value: -1, to: to) else { throw DiaryIncomplete() }
            return diarySeconds(entries, today: today, calendar: calendar).filter { $0.key >= from }.mapValues {
                .init(meditation: ChallengeSource.wholeMinutes(Double($0.meditation) / 60),
                      workout: ChallengeSource.wholeMinutes(Double($0.workout) / 60))
            }
        })
    }

    /// Eintraege des Tagebuchs; Schluessel fehlt = leer, unlesbar = nil (`SessionDiary.entries()` unterscheidet das nicht).
    static func diaryEntries(_ defaults: UserDefaults) -> [SessionDiaryEntry]? {
        guard defaults.object(forKey: SessionDiary.key) != nil else { return [] }
        return defaults.data(forKey: SessionDiary.key).flatMap { try? JSONDecoder().decode([SessionDiaryEntry].self, from: $0) }
    }

    /// Aeltester Tag, der aus dem Tagebuch zaehlt: heute und die 89 Tage davor.
    static func oldestDiaryDay(today: Date, calendar: Calendar) -> Date {
        let start = calendar.startOfDay(for: today)
        return calendar.date(byAdding: .day, value: -89, to: start) ?? start
    }

    /// Sekunden je Kalendertag des Beginns, nur die 90 Tage bis heute; Atemuebungen zaehlen als Meditation.
    static func diarySeconds(_ entries: [SessionDiaryEntry], today: Date, calendar: Calendar) -> [Date: (meditation: Int, workout: Int)] {
        let days = oldestDiaryDay(today: today, calendar: calendar)...calendar.startOfDay(for: today)
        var sums: [Date: (meditation: Int, workout: Int)] = [:]
        for entry in entries {
            let day = calendar.startOfDay(for: entry.startedAt)
            guard days.contains(day) else { continue }
            switch entry.kind {
            case .meditation, .breath: sums[day, default: (0, 0)].meditation += entry.durationSeconds
            case .workout: sums[day, default: (0, 0)].workout += entry.durationSeconds
            }
        }
        return sums
    }

    /// Starttag des fruehesten begonnenen Plans mit Minuten-Ziel; nil = keine Abfrage noetig.
    static func firstMinuteDay(_ plans: [ClaudeStoredChallenge], today: Date, calendar: Calendar) -> Date? {
        plans.filter { $0.impulses.contains { $0.kind == .goal && [.meditation, .workout].contains($0.goal?.source) } }
            .compactMap { ChallengeProgress.startDay(from: $0.startDate, calendar: calendar) }
            .filter { $0 <= today }.min()
    }

    /// Minuten von `from` bis einschliesslich heute; nil = nicht lesbar, leer = nichts getan.
    func minutes(from: Date, today: Date, calendar: Calendar) async -> Minutes? {
        guard let next = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: today)) else { return nil }
        return try? await fetch(from, calendar.startOfDay(for: next), calendar)
    }

    /// #213: Ziel-Gewohnheit zur Kennung der Lieferung (`builtin.noalc`, `own.<uuid>`, `claude.<id>`), nur was der Reiter zeigt.
    static func goalTracker(_ id: String, in trackers: [Tracker]) -> Tracker? {
        trackers.filter { t in
            guard t.isActive, t.challengeItemId == nil else { return false }
            return id == "builtin.noalc" ? TrackerDayEntries.isNoAlc(t)
                : id.hasPrefix("own.") ? "own.\(t.id.uuidString)".lowercased() == id.lowercased() : t.claudeOrigin?.itemId == id
        }.min(by: TrackerDayEntries.isOrderedBefore)
    }

    /// #213: alle erfuellten Ziel-Tage eines Plans; nicht Lesbares und geloeschte Ziele bleiben offen.
    static func fulfilledDays(_ plan: ClaudeStoredChallenge, minutes: Minutes?, trackers: [Tracker], today: Date, calendar: Calendar) -> Set<Date> {
        guard let start = ChallengeProgress.startDay(from: plan.startDate, calendar: calendar) else { return [] }
        var days = Set<Date>()
        for id in Set(plan.impulses.map(\.goal?.trackerId)) {   // nil = Minuten-Ziele, sonst je Ziel-Gewohnheit
            let success = id.flatMap { goalTracker($0, in: trackers) }?.successDays(from: start, to: today, calendar: calendar) ?? []
            let own = plan.impulses.map { $0.goal?.trackerId == id ? $0 : .init(text: "", moment: .day, question: nil) }
            days.formUnion(ChallengeSource.fulfilledDays(startDate: plan.startDate, impulses: own, minutes: minutes ?? [:],
                                                         trackerSuccessDays: success, today: today, calendar: calendar))
        }
        return days
    }

    /// Tage je Stufe als Bereiche in `impulses`; leer, wenn die Dauern nicht zur Zahl der Tage passen.
    static func stages(_ plan: ClaudeStoredChallenge) -> [Range<Int>] {
        let lengths = plan.stageDays ?? [plan.days]
        guard lengths.allSatisfy({ (1...90).contains($0) }), lengths.reduce(0, +) == plan.impulses.count else { return [] }
        var first = 0
        return lengths.map { length in defer { first += length }; return first..<(first + length) }
    }

    /// Je begonnener Ziel-Stufe erfuellte und vergangene Tage (mit heute); nicht lesbar oder Ziel geloescht = kein Eintrag, nie 0.
    /// #337: Minuten-Stufen, die vor `oldest` beginnen, entfallen ebenso.
    static func stageSums(_ plan: ClaudeStoredChallenge, minutes: Minutes?, trackers: [Tracker], today: Date, calendar: Calendar,
                          oldest: Date? = nil) -> [StageSum] {
        guard let start = ChallengeProgress.startDay(from: plan.startDate, calendar: calendar) else { return [] }
        let fulfilled = fulfilledDays(plan, minutes: minutes, trackers: trackers, today: today, calendar: calendar)
        return stages(plan).enumerated().compactMap { index, range in
            guard plan.impulses[range.lowerBound].kind == .goal, let goal = plan.impulses[range.lowerBound].goal,
                  goal.source == .tracker ? goal.trackerId.flatMap({ goalTracker($0, in: trackers) }) != nil : minutes != nil else { return nil }
            let past = range.compactMap { calendar.date(byAdding: .day, value: $0, to: start) }.filter { $0 <= today }
            if goal.source != .tracker, let oldest, let first = past.first, first < oldest { return nil }
            return past.isEmpty ? nil : StageSum(stage: index, met: past.filter(fulfilled.contains).count, of: past.count)
        }
    }
}
