//
//  ChallengeProgress.swift
//  Meditationstimer
//
//  #63 Runde 63-3: Fortschritt einer Impuls-Challenge aus Rahmen und Eintraegen berechnen (Kern nur Foundation),
//  Eintrag schreiben (Bruecke mit SwiftData) und Challenge-Tracker aus Liste und Auswahl filtern.
//  Spec: DOCS/specs/features/feature-63-3-challenge-fortschritt.md
//

import Foundation
import SwiftData

struct ChallengeProgress: Equatable {
    enum DayStatus: String, Equatable { case done, madeUp = "made_up", skipped, open }

    struct Day: Equatable {
        let date: Date
        let status: DayStatus
    }

    struct Decisions: Equatable {
        var extendedBy: Int = 0
        var madeUp: Set<Date> = []
        var asked: Set<Date> = []   // #380: schon gefragte ausgelassene Tage

        init(extendedBy: Int = 0, madeUp: Set<Date> = [], asked: Set<Date> = []) {
            self.extendedBy = extendedBy
            self.madeUp = madeUp
            self.asked = asked
        }
    }

    /// #380: Aeltester ausgelassener Tag (`skipped`), der nicht in `asked` steht; heute ist nie ausgelassen.
    func oldestUnaskedMissedDay(asked: Set<Date>) -> Date? {
        dayList.first { $0.status == .skipped && !asked.contains($0.date) }?.date
    }

    let day: Int
    let totalDays: Int
    let startDay: Date
    let lastDay: Date
    let isFinished: Bool
    let impulseIndex: Int?
    let dayList: [Day]

    /// Startdatum `JJJJ-MM-TT` als lokaler Kalendertag; nil bei ungueltigem Text oder nicht existierendem Tag.
    static func startDay(from text: String, calendar: Calendar) -> Date? {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]),
              let date = calendar.date(from: DateComponents(year: y, month: m, day: d)) else { return nil }
        let check = calendar.dateComponents([.year, .month, .day], from: date)
        guard check.year == y, check.month == m, check.day == d else { return nil }
        return calendar.startOfDay(for: date)
    }

    /// nil bei ungueltigem startDate oder days < 1; #213: `sourceDays` (aus der Quelle erfuellte Ziel-Tage) zaehlen wie Eintraege.
    static func compute(startDate: String, days: Int, impulseCount: Int,
                        decisions: Decisions = Decisions(), entryDays: Set<Date>, sourceDays: Set<Date> = [],
                        today: Date, calendar: Calendar) -> ChallengeProgress? {
        guard days >= 1, let start = startDay(from: startDate, calendar: calendar) else { return nil }
        let total = days + max(0, decisions.extendedBy)
        guard let last = calendar.date(byAdding: .day, value: total - 1, to: start) else { return nil }
        let todayKey = calendar.startOfDay(for: today)
        let sinceStart = calendar.dateComponents([.day], from: start, to: todayKey).day ?? 0
        let day = todayKey < start ? 0 : min(sinceStart + 1, total)
        let finished = todayKey > last
        let impulse: Int? = (day >= 1 && day <= days && !finished && day <= impulseCount) ? day - 1 : nil

        let entries = Set(entryDays.union(sourceDays).map { calendar.startOfDay(for: $0) })
        let madeUp = Set(decisions.madeUp.map { calendar.startOfDay(for: $0) })
        let list: [Day] = (0..<day).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            if entries.contains(date) { return Day(date: date, status: madeUp.contains(date) ? .madeUp : .done) }
            return Day(date: date, status: date == todayKey ? .open : .skipped)
        }
        return ChallengeProgress(day: day, totalDays: total, startDay: start, lastDay: last,
                                 isFinished: finished, impulseIndex: impulse, dayList: list)
    }

    /// Trimmt, macht einzeilig (\n, \r\n, \r -> ein Leerzeichen), kuerzt auf 300 Zeichen; leer -> nil.
    static func normalizedNote(_ note: String?) -> String? {
        guard let note else { return nil }
        let oneLine = note.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).joined(separator: " ")
        let trimmed = oneLine.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : String(trimmed.prefix(300))
    }
}

/// #213: Welche Ziel-Tage einer Challenge die Quelle erfuellt (Minuten des Kalendertags oder Tag gelungen beim Tracker).
enum ChallengeSource {
    /// Minuten eines Kalendertags aus app-eigenen Sitzungen (Summe aller Sitzungen des Tages).
    struct DayMinutes: Equatable {
        var meditation: Int
        var workout: Int
        init(meditation: Int = 0, workout: Int = 0) { self.meditation = meditation; self.workout = workout }
    }

    /// Ganze Minuten aus Health-Minuten: abgerundet, eine Sekunde Toleranz (599,x s zaehlen als 10 Minuten).
    static func wholeMinutes(_ minutes: Double) -> Int { Int(((minutes * 60 + 1) / 60).rounded(.down)) }

    /// Kalendertage von Start bis einschliesslich `today`, deren Ziel erreicht ist; Impuls-Tage nie.
    /// `trackerSuccessDays` sind bereits ueber `DayAssignment` des Trackers zugeordnet.
    static func fulfilledDays(startDate: String, impulses: [ClaudeChallenge.Impulse],
                              minutes: [Date: DayMinutes], trackerSuccessDays: Set<Date>,
                              today: Date, calendar: Calendar) -> Set<Date> {
        guard let start = ChallengeProgress.startDay(from: startDate, calendar: calendar) else { return [] }
        let todayKey = calendar.startOfDay(for: today)
        var result = Set<Date>()
        for (offset, impulse) in impulses.enumerated() {
            guard impulse.kind == .goal, let goal = impulse.goal,
                  let day = calendar.date(byAdding: .day, value: offset, to: start), day <= todayKey else { continue }
            let m = minutes[day] ?? DayMinutes()
            let reached: Bool
            switch goal.source {
            case .meditation: reached = m.meditation >= (goal.minutes ?? .max)
            case .workout: reached = m.workout >= (goal.minutes ?? .max)
            case .tracker: reached = trackerSuccessDays.contains(day)
            }
            if reached { result.insert(day) }
        }
        return result
    }
}

/// #177: Wochenrhythmus einer Karte ("times-mal pro Woche"): erfuellte Tage der laufenden Woche bis heute,
/// hoechstens bis zum Soll. Kein "verfehlt", keine Serie; ausgelassene und kuenftige Tage sind neutral.
enum WeekRhythm {
    enum Mark: Equatable { case fulfilled, todayOpen, neutral }

    struct Progress: Equatable {
        let done: Int
        let times: Int
        let reached: Bool
        let marks: [Mark]
    }

    /// Die sieben Kalendertage der laufenden Woche, Wochenbeginn nach `calendar`.
    static func weekDays(today: Date, calendar: Calendar) -> [Date] {
        let start = calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? calendar.startOfDay(for: today)
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start).map(calendar.startOfDay(for:)) }
    }

    static func progress(fulfilledDays: Set<Date>, times: Int, today: Date, calendar: Calendar) -> Progress {
        let todayKey = calendar.startOfDay(for: today)
        let fulfilled = Set(fulfilledDays.map { calendar.startOfDay(for: $0) })
        let marks: [Mark] = weekDays(today: today, calendar: calendar).map { day in
            day <= todayKey && fulfilled.contains(day) ? .fulfilled : day == todayKey ? .todayOpen : .neutral
        }
        let done = min(marks.filter { $0 == .fulfilled }.count, times)
        return Progress(done: done, times: times, reached: done >= times, marks: marks)
    }

    /// Erfuellt-Regel fuer Skala und Notiz: `entryValue` ist der Skalenwert des Eintrags (Notiz: nil).
    static func isFulfilled(rule: ClaudeCard.Fulfilled.Rule, value: Int?, entryValue: Int?) -> Bool {
        switch rule {
        case .entered: return true
        case .atLeast: return entryValue.map { $0 >= (value ?? .max) } ?? false
        case .atMost: return entryValue.map { $0 <= (value ?? .min) } ?? false
        }
    }

    /// Tage der laufenden Woche bis heute, die die Quelle erfuellt (Minuten der Art bzw. Tag gelungen beim Tracker).
    static func sourceDays(goal: ClaudeChallenge.Impulse.Goal, minutes: [Date: ChallengeSource.DayMinutes],
                           trackerSuccessDays: Set<Date>, today: Date, calendar: Calendar) -> Set<Date> {
        let todayKey = calendar.startOfDay(for: today)
        return Set(weekDays(today: today, calendar: calendar).filter { day in
            guard day <= todayKey else { return false }
            let m = minutes[day] ?? ChallengeSource.DayMinutes()
            switch goal.source {
            case .meditation: return m.meditation >= (goal.minutes ?? .max)
            case .workout: return m.workout >= (goal.minutes ?? .max)
            case .tracker: return trackerSuccessDays.contains(day)
            }
        })
    }
}

enum ChallengeTrackerFilter {
    /// Aktive Tracker ohne Challenge; dasselbe Predicate nutzen TrackerTab und SmartRemindersView in @Query.
    static var visible: Predicate<Tracker> {
        #Predicate<Tracker> { $0.isActive && $0.challengeItemId == nil }
    }
}

/// Schreibt den Abschluss eines Impulses als Eintrag in den verknuepften Challenge-Tracker.
@MainActor
struct ChallengeEntryWriter {
    let context: ModelContext
    let save: (ModelContext) throws -> Void

    init(context: ModelContext, save: @escaping (ModelContext) throws -> Void = { try $0.save() }) {
        self.context = context
        self.save = save
    }

    /// Der Challenge-Tracker zu itemId oder nil
    func tracker(itemId: String) -> Tracker? {
        let descriptor = FetchDescriptor<Tracker>(predicate: #Predicate<Tracker> { $0.challengeItemId == itemId })
        return (try? context.fetch(descriptor))?.first
    }

    @discardableResult
    func complete(itemId: String, title: String, symbol: String, startDate: String, days: Int,
                  decisions: ChallengeProgress.Decisions = ChallengeProgress.Decisions(),
                  day: Date, note: String?, today: Date, calendar: Calendar) -> Bool {
        guard let frame = ChallengeProgress.compute(startDate: startDate, days: days, impulseCount: 0,
                                                    decisions: decisions, entryDays: [],
                                                    today: today, calendar: calendar) else { return false }
        let key = calendar.startOfDay(for: day)
        guard key >= frame.startDay, key <= frame.lastDay, key <= calendar.startOfDay(for: today),
              let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: key) else { return false }
        let text = ChallengeProgress.normalizedNote(note)
        let t = tracker(itemId: itemId) ?? makeTracker(itemId: itemId, title: title, symbol: symbol)
        t.name = title
        t.icon = symbol
        if let log = t.logs.first(where: { calendar.isDate($0.timestamp, inSameDayAs: key) }) {
            log.note = text
        } else {
            let log = TrackerLog(timestamp: noon, note: text, tracker: t)
            context.insert(log)
            t.logs.append(log)
        }
        do {
            try save(context)
            return true
        } catch {
            context.rollback()
            return false
        }
    }

    private func makeTracker(itemId: String, title: String, symbol: String) -> Tracker {
        let t = Tracker(name: title, icon: symbol, type: .good, trackingMode: .yesNo,
                        saveToHealthKit: false, showInCalendar: false)
        t.dayAssignmentRaw = nil
        t.challengeItemId = itemId
        context.insert(t)
        return t
    }
}
