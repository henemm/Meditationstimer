//
//  HabitTranscript.swift
//  Meditationstimer iOS
//
//  #267: Gewohnheiten in der Abschrift fuer Claude (rein, ohne Uhr, ohne Seiteneffekt).
//  Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md
//  Antworten nur bei Gewohnheiten von Claude; Auslöser, Ort, Uhrzeit und Notizen an Nicht-Karten gehen nie hinaus.
//

import Foundation

enum HabitTranscript {
    private typealias Item = [String: Any]
    private typealias Rules = TranscriptBuilder

    private static let maxItems = 50
    private static let neutralSymbol = "⭐️"

    /// Hoechstens 50 Gewohnheiten: von Claude, dann NoAlc, dann der Rest, je Gruppe in Anzeigereihenfolge.
    /// `window` = Tage einschliesslich heute; 0 = `progress.days` ist leer.
    static func items(_ trackers: [Tracker], now: Date, calendar: Calendar, window: Int) -> [[String: Any]] {
        let ranked = trackers.filter { $0.isActive && $0.challengeItemId == nil }.map { t in
            let origin = t.claudeOrigin
            return (tracker: t, origin: origin, rank: origin != nil ? 0 : TrackerDayEntries.isNoAlc(t) ? 1 : 2)
        }
        let sorted = ranked.sorted {
            $0.rank != $1.rank ? $0.rank < $1.rank : TrackerDayEntries.isOrderedBefore($0.tracker, $1.tracker)
        }
        let items = sorted.compactMap { item($0.tracker, $0.origin, now: now, calendar: calendar, window: window) }
        return Array(Rules.unique(items).prefix(maxItems))
    }

    // MARK: - Baustein

    /// nil = dieser Eintrag entfaellt (AC-11); selbstfuellende Karten folgen erst in D3.
    private static func item(_ t: Tracker, _ origin: ClaudeOrigin?, now: Date, calendar: Calendar, window: Int) -> Item? {
        guard origin?.card?.answer.type != .auto, let name = Rules.clean(t.name, 40),
              var item = identity(t, origin) else { return nil }
        item.merge(["name": name, "symbol": symbol(t.icon), "type": t.type.rawValue]) { $1 }
        if let card = origin?.card {
            guard let described = describe(card) else { return nil }
            item["card"] = described
        } else {
            guard let settings = settings(t, fromClaude: origin != nil) else { return nil }
            item.merge(settings) { $1 }
        }
        if let origin { item["progress"] = progress(t, origin, now: now, calendar: calendar, window: window) }
        return item
    }

    private static func identity(_ t: Tracker, _ origin: ClaudeOrigin?) -> Item? {
        if origin == nil, TrackerDayEntries.isNoAlc(t) { return ["id": "builtin.noalc", "origin": "builtin"] }
        var item = Rules.meta(t.id, origin, adapted: false)
        item?["why"] = nil
        return item
    }

    private static func symbol(_ s: String) -> String { Rules.validSymbol(s) ? s : neutralSymbol }

    /// Art und Einstellungen einer Gewohnheit ohne Karte; nil bei unzulaessigen Stufen.
    private static func settings(_ t: Tracker, fromClaude: Bool) -> Item? {
        var item: Item = ["mode": t.trackingMode.rawValue]
        if t.trackingMode == .counter, let goal = t.dailyGoal { item["dailyGoal"] = Rules.clamp(goal, 1, 100) }
        if t.trackingMode == .levels {
            guard let levels = t.levels, (2...5).contains(levels.count) else { return nil }
            let described = levels.compactMap { level -> Item? in
                levelName(level, fromClaude: fromClaude).map {
                    ["name": $0, "icon": symbol(level.icon), "effect": level.streakEffect.rawValue]
                }
            }
            guard described.count == levels.count else { return nil }
            item["levels"] = described
        }
        if let joker = t.rewardConfig {
            item["joker"] = ["earnEveryDays": Rules.clamp(joker.earnEveryDays, 1, 30), "maxOnHand": Rules.clamp(joker.maxOnHand, 1, 10)]
        }
        if case .cutoffHour(let hour) = t.effectiveDayAssignment { item["dayStartHour"] = Rules.clamp(hour, 0, 23) }
        return item
    }

    /// Stufen von Claude tragen den gelieferten Namen, nie eine Uebersetzung davon.
    private static func levelName(_ level: TrackerLevel, fromClaude: Bool) -> String? {
        Rules.clean(fromClaude ? level.labelKey : level.localizedLabel, 20)
    }

    private static func describe(_ card: ClaudeCard) -> Item? {
        guard let text = Rules.clean(card.text, 300, lines: true) else { return nil }
        let isScale = card.answer.type == .scale
        var item: Item = ["text": text, "answer": Rules.compact(["type": card.answer.type.rawValue,
                                                                 "note": isScale ? card.answer.note : nil])]
        if let rhythm = card.rhythm { item["rhythm"] = ["unit": "week", "times": Rules.clamp(rhythm.times, 1, 7)] }
        if let fulfilled = card.fulfilled {
            let limit = fulfilled.rule == .entered ? nil : fulfilled.value.map { Rules.clamp($0, 1, 5) }
            if fulfilled.rule == .entered || limit != nil {
                item["fulfilled"] = Rules.compact(["rule": fulfilled.rule.rawValue, "value": limit])
            }
        }
        return item
    }

    // MARK: - Antworten (nur Gewohnheiten von Claude)

    private static func progress(_ t: Tracker, _ origin: ClaudeOrigin, now: Date, calendar: Calendar, window: Int) -> Item {
        let card = origin.card
        let assignment = card == nil ? t.effectiveDayAssignment : .timestamp
        func day(_ date: Date) -> Date { calendar.startOfDay(for: assignment.assignedDay(for: date, calendar: calendar)) }
        let today = day(now)
        let logs = Dictionary(grouping: t.logs.sorted { $0.timestamp < $1.timestamp }) { day($0.timestamp) }
        let earliest = Rules.iso(now.addingTimeInterval(-90 * 86_400)).prefix(10)   // Grenze des Dienstes: UTC-Tag - 90
        // Eine Aenderung durch Claude erneuert `deliveredAt`; die Ankunft bleibt der fruehere Zeitpunkt.
        let arrival = day(min(origin.deliveredAt, t.createdAt))
        let shown = lastDays(window, until: today, calendar: calendar).filter { day in
            guard dayText(day, calendar) >= earliest else { return false }
            return card == nil && t.trackingMode == .avoidance ? day >= arrival : logs[day] != nil
        }
        let succeeded = card == nil && !shown.isEmpty ? t.successDays(from: shown[0], to: today, calendar: calendar) : []
        let days = shown.compactMap { day -> Item? in
            let entries = logs[day] ?? []
            let content = if let card { answer(card, entries.last) } else { values(t, entries) }
            guard var item = content else { return nil }
            item["date"] = dayText(day, calendar)
            item["fulfilled"] = card.map { isFulfilled($0, entries.last) } ?? succeeded.contains(day)
            return item
        }
        var item: Item = ["days": days]
        if let card, let rhythm = card.rhythm {
            let done = Set(logs.filter { isFulfilled(card, $0.value.last) }.keys)
            item["week"] = week(done, times: Rules.clamp(rhythm.times, 1, 7), today: today, calendar: calendar)
        }
        return item
    }

    /// Die letzten `count` Tage bis `today`, aufsteigend.
    private static func lastDays(_ count: Int, until today: Date, calendar: Calendar) -> [Date] {
        (0..<max(count, 0)).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
            .map { calendar.startOfDay(for: $0) }
    }

    /// Kalendertag im Gregorianischen Kalender, unabhaengig vom Kalender des iPhones.
    private static func dayText(_ day: Date, _ calendar: Calendar) -> String {
        Date.ISO8601FormatStyle(timeZone: calendar.timeZone).year().month().day().format(day)
    }

    /// Karte mit Rhythmus: Regel der Karte; ohne Rhythmus zaehlt jede Antwort.
    private static func isFulfilled(_ card: ClaudeCard, _ entry: TrackerLog?) -> Bool {
        guard card.rhythm != nil else { return true }
        return WeekRhythm.isFulfilled(rule: card.fulfilled?.rule ?? .entered, value: card.fulfilled?.value,
                                      entryValue: card.answer.type == .scale ? entry?.value : nil)
    }

    /// Antwort auf eine Karte; nil, wenn der Skalenwert fehlt oder unzulaessig ist.
    private static func answer(_ card: ClaudeCard, _ entry: TrackerLog?) -> Item? {
        let note = Rules.clean(ChallengeProgress.normalizedNote(entry?.note), 300)
        guard card.answer.type == .scale else { return Rules.compact(["note": note]) }
        guard let value = entry?.value, (1...5).contains(value) else { return nil }
        return Rules.compact(["value": value, "note": note])
    }

    /// Werte je Art ohne Karte, nie Notiz, Auslöser, Ort oder Uhrzeit; nil, wenn die Stufe unbekannt ist.
    private static func values(_ t: Tracker, _ entries: [TrackerLog]) -> Item? {
        switch t.trackingMode {
        case .yesNo: return [:]
        case .counter:
            let sum = entries.compactMap(\.value).reduce(0) { $0 + Rules.clamp($1, -100_000, 100_000) }   // nie Ueberlauf
            return ["value": Rules.clamp(sum, 0, 100_000)]
        case .awareness, .avoidance: return ["value": Rules.clamp(entries.count, 0, 100_000)]
        case .levels:
            guard let level = t.levels?.first(where: { $0.id == entries.last?.value }),
                  let name = levelName(level, fromClaude: true) else { return nil }
            return ["level": name]
        }
    }

    private static func week(_ fulfilled: Set<Date>, times: Int, today: Date, calendar: Calendar) -> Item? {
        guard let start = WeekRhythm.weekDays(today: today, calendar: calendar).first else { return nil }
        let state = WeekRhythm.progress(fulfilledDays: fulfilled, times: times, today: today, calendar: calendar)
        return ["start": dayText(start, calendar), "met": state.done, "of": state.times]
    }
}
