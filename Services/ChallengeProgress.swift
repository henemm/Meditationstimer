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

        init(extendedBy: Int = 0, madeUp: Set<Date> = []) {
            self.extendedBy = extendedBy
            self.madeUp = madeUp
        }
    }

    /// Stufe des Tages: `index` 0-basiert, `dayInStage` 1-basiert.
    struct StagePosition: Equatable {
        let index: Int
        let count: Int
        let dayInStage: Int
    }

    let day: Int
    let totalDays: Int
    let startDay: Date
    let lastDay: Date
    let isFinished: Bool
    let stage: StagePosition?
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

    /// nil bei ungueltigem startDate, leerer Stufenliste oder Stufe mit weniger als 1 Tag
    static func compute(startDate: String, stageDays: [Int],
                        decisions: Decisions = Decisions(), entryDays: Set<Date>,
                        today: Date, calendar: Calendar) -> ChallengeProgress? {
        guard !stageDays.isEmpty, !stageDays.contains(where: { $0 < 1 }),
              let start = startDay(from: startDate, calendar: calendar) else { return nil }
        let days = stageDays.reduce(0, +)
        let total = days + max(0, decisions.extendedBy)
        guard let last = calendar.date(byAdding: .day, value: total - 1, to: start) else { return nil }
        let todayKey = calendar.startOfDay(for: today)
        let sinceStart = calendar.dateComponents([.day], from: start, to: todayKey).day ?? 0
        let day = todayKey < start ? 0 : min(sinceStart + 1, total)
        let finished = todayKey > last
        let stage = (day >= 1 && day <= days && !finished) ? stagePosition(day: day, stageDays: stageDays) : nil

        let entries = Set(entryDays.map { calendar.startOfDay(for: $0) })
        let madeUp = Set(decisions.madeUp.map { calendar.startOfDay(for: $0) })
        let list: [Day] = (0..<day).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            if entries.contains(date) { return Day(date: date, status: madeUp.contains(date) ? .madeUp : .done) }
            return Day(date: date, status: date == todayKey ? .open : .skipped)
        }
        return ChallengeProgress(day: day, totalDays: total, startDay: start, lastDay: last,
                                 isFinished: finished, stage: stage, dayList: list)
    }

    private static func stagePosition(day: Int, stageDays: [Int]) -> StagePosition? {
        var before = 0
        for (i, length) in stageDays.enumerated() {
            if day <= before + length { return StagePosition(index: i, count: stageDays.count, dayInStage: day - before) }
            before += length
        }
        return nil
    }

    /// Trimmt, macht einzeilig (\n, \r\n, \r -> ein Leerzeichen), kuerzt auf 300 Zeichen; leer -> nil.
    static func normalizedNote(_ note: String?) -> String? {
        guard let note else { return nil }
        let oneLine = note.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).joined(separator: " ")
        let trimmed = oneLine.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : String(trimmed.prefix(300))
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
    func complete(itemId: String, title: String, symbol: String, startDate: String, stageDays: [Int],
                  decisions: ChallengeProgress.Decisions = ChallengeProgress.Decisions(),
                  day: Date, note: String?, today: Date, calendar: Calendar) -> Bool {
        guard let frame = ChallengeProgress.compute(startDate: startDate, stageDays: stageDays,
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
