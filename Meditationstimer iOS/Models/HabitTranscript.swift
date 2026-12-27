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

    /// Hoechstens 50 Gewohnheiten: von Claude, dann Ziele der `plans`, dann NoAlc, dann der Rest, je Gruppe in Anzeigereihenfolge.
    /// `window` = Tage einschliesslich heute; 0 = `progress.days` ist leer. `minutes` fuer selbstfuellende Karten, nil = nicht lesbar.
    static func items(_ trackers: [Tracker], plans: [ClaudeStoredChallenge] = [], minutes: HabitSourceLoader.Minutes? = nil,
                      now: Date, calendar: Calendar, window: Int) -> [[String: Any]] {
        let goalIds = Set(plans.flatMap(\.impulses).compactMap(\.goal?.trackerId))
        let goals = Set(goalIds.compactMap { HabitSourceLoader.goalTracker($0, in: trackers)?.id })
        let ranked = trackers.filter { $0.isActive && $0.challengeItemId == nil }.map { t in
            let origin = t.claudeOrigin
            return (tracker: t, origin: origin, rank: origin != nil ? 0 : goals.contains(t.id) ? 1 : TrackerDayEntries.isNoAlc(t) ? 2 : 3)
        }
        let sorted = ranked.sorted {
            $0.rank != $1.rank ? $0.rank < $1.rank : TrackerDayEntries.isOrderedBefore($0.tracker, $1.tracker)
        }
        let items = sorted.compactMap { entry -> Item? in
            var built = item(entry.tracker, entry.origin, now: now, calendar: calendar, window: window)
            if let origin = entry.origin, let goal = autoGoal(origin) {
                built?["progress"] = autoProgress(entry.tracker, origin, goal, trackers, minutes, now: now, calendar: calendar, window: window)
            }
            return built
        }
        return Array(Rules.unique(items).prefix(maxItems))
    }

    /// D4: Fruehester Tag, ab dem selbstfuellende Karten Minuten brauchen: Wochenbeginn ihres ersten gezeigten Tages; nil = kein Minuten-Ziel.
    static func firstMinuteDay(_ trackers: [Tracker], now: Date, calendar: Calendar) -> Date? {
        trackers.filter { $0.isActive && $0.challengeItemId == nil }.compactMap { t in
            guard let origin = t.claudeOrigin, let goal = autoGoal(origin), goal.source != .tracker else { return nil }
            return WeekRhythm.weekDays(today: firstAutoDay(t, origin, now: now, calendar: calendar), calendar: calendar).first
        }.min()
    }

    // MARK: - Stufenplaene von Claude (D3)

    /// Gemeldete Plaene nach Starttag und Kennung: gueltig (AC-11), letzter Tag hoechstens 90 Tage her, hoechstens 20 mit dem spaetesten Starttag.
    static func reportable(_ plans: [ClaudeStoredChallenge], now: Date, calendar: Calendar) -> [ClaudeStoredChallenge] {
        var seen = Set<String>()
        let current = plans.filter { plan in
            guard frame(plan) != nil, let start = ChallengeProgress.startDay(from: plan.startDate, calendar: calendar),
                  let limit = calendar.date(byAdding: .day, value: plan.impulses.count - 1 + 90, to: start) else { return false }
            return limit >= calendar.startOfDay(for: now)
        }
        return current.sorted { ($0.startDate, $0.claude.itemId) < ($1.startDate, $1.claude.itemId) }   // JJJJ-MM-TT
            .filter { seen.insert($0.claude.itemId).inserted }.suffix(20)
    }

    /// D5: Beendete Plaene stehen mit `ended` und eingefroren auf den Tag des Beendens da; laufender Plan gleicher Kennung hat Vorrang,
    /// von zwei beendeten gilt der juengste. Frist und Hoechstzahl gelten fuer laufende und beendete zusammen.
    static func challenges(_ plans: [ClaudeStoredChallenge], ended: [ClaudeEndedChallenge] = [], trackers: [Tracker],
                           minutes: HabitSourceLoader.Minutes?, now: Date, calendar: Calendar) -> [[String: Any]] {
        let running = Set(plans.map(\.claude.itemId))
        let oldest = HabitSourceLoader.oldestDiaryDay(today: now, calendar: calendar)   // #337: auch fuer beendete Plaene ab heute gerechnet
        var latest: [String: ClaudeEndedChallenge] = [:]
        for entry in ended where !running.contains(entry.challenge.claude.itemId) {
            let id = entry.challenge.claude.itemId
            if latest[id].map({ $0.ended < entry.ended }) ?? true { latest[id] = entry }
        }
        return reportable(plans + latest.values.map(\.challenge), now: now, calendar: calendar).compactMap { plan in
            let stop = latest[plan.claude.itemId]
            let today = stop.flatMap { ChallengeProgress.startDay(from: $0.ended, calendar: calendar) } ?? now
            let goals = HabitSourceLoader.stageSums(plan, minutes: minutes, trackers: trackers, today: today, calendar: calendar, oldest: oldest)
                .map { ["stage": $0.stage, "met": $0.met, "of": $0.of] }
            var item = frame(plan)
            item?["ended"] = stop?.ended
            item?["progress"] = Rules.compact(["days": days(plan, trackers, now: today, calendar: calendar),
                                               "goals": goals.isEmpty ? nil : goals, "extendedBy": plan.extendedBy ?? 0])   // #380
            return item
        }
    }

    /// Plan ohne Fortschritt; nil = dieser Plan entfaellt (AC-11).
    private static func frame(_ plan: ClaudeStoredChallenge) -> Item? {
        let ranges = HabitSourceLoader.stages(plan), stages = ranges.compactMap { stage(plan.impulses[$0]) }
        guard (1...6).contains(ranges.count), stages.count == ranges.count, let title = Rules.clean(plan.title, 40),
              var item = Rules.meta(UUID(), plan.claude, adapted: false) else { return nil }
        item["why"] = nil
        item.merge(Rules.compact(["title": title, "symbol": symbol(plan.symbol), "description": Rules.clean(plan.description, 500, lines: true),
                                  "startDate": plan.startDate, "stages": stages])) { $1 }
        return item
    }

    /// Stufe nur aus Impulsen und Fragen oder nur aus demselben Ziel; sonst nil.
    private static func stage(_ days: ArraySlice<ClaudeChallenge.Impulse>) -> Item? {
        let impulses = days.compactMap(impulse), goals = days.compactMap(goal)
        if impulses.count == days.count { return ["days": days.count, "content": ["type": "impulses", "impulses": impulses] as Item] }
        guard goals.count == days.count, Set(goals).count == 1 else { return nil }
        return ["days": days.count, "content": ["type": "goal", "goal": goals[0]] as Item]
    }

    private static func impulse(_ i: ClaudeChallenge.Impulse) -> Item? {
        guard i.kind != .goal, let text = Rules.clean(i.text, 300, lines: true) else { return nil }
        return Rules.compact(["text": text, "moment": i.moment.rawValue, "kind": i.kind == .question ? "question" : nil,
                              "question": i.kind == .question ? nil : Rules.clean(i.question, 120)])
    }

    /// Ziel ohne den Namen der Gewohnheit (AC-10).
    private static func goal(_ i: ClaudeChallenge.Impulse) -> [String: AnyHashable]? {
        i.kind == .goal ? i.goal.flatMap(goal) : nil
    }

    private static func goal(_ g: ClaudeChallenge.Impulse.Goal) -> [String: AnyHashable]? {
        if g.source == .tracker { return g.trackerId.flatMap(Rules.validId).map { ["type": "tracker", "trackerId": $0] } }
        return g.minutes.map { ["type": g.source.rawValue, "minutes": Rules.clamp($0, 1, 180)] }
    }

    /// Begonnene Tage der Impuls-Stufen aus den Antworten im versteckten Tracker; Notiz nur an erledigten Tagen.
    private static func days(_ plan: ClaudeStoredChallenge, _ trackers: [Tracker], now: Date, calendar: Calendar) -> [Item] {
        let logs = trackers.filter { $0.challengeItemId == plan.claude.itemId }.flatMap(\.logs).sorted { $0.timestamp < $1.timestamp }
        let answers = Dictionary(grouping: logs) { calendar.startOfDay(for: $0.timestamp) }
        let progress = ChallengeProgress.compute(startDate: plan.startDate, days: plan.impulses.count, impulseCount: 0,
                                                 entryDays: Set(answers.keys), today: now, calendar: calendar)
        return zip(progress?.dayList ?? [], plan.impulses).filter { $1.kind != .goal }.map { day, _ in
            let note = Rules.clean(ChallengeProgress.normalizedNote(answers[day.date]?.last?.note), 300)
            return Rules.compact(["date": dayText(day.date, calendar), "status": day.status.rawValue, "note": note])
        }
    }

    // MARK: - Baustein

    /// nil = dieser Eintrag entfaellt (AC-11); `progress` einer selbstfuellenden Karte setzt `items`.
    private static func item(_ t: Tracker, _ origin: ClaudeOrigin?, now: Date, calendar: Calendar, window: Int) -> Item? {
        guard let name = Rules.clean(t.name, 40), var item = identity(t, origin) else { return nil }
        item.merge(["name": name, "symbol": symbol(t.icon), "type": t.type.rawValue]) { $1 }
        if let card = origin?.card {
            guard let described = describe(card) else { return nil }
            item["card"] = described
        } else {
            guard let settings = settings(t, fromClaude: origin != nil) else { return nil }
            item.merge(settings) { $1 }
        }
        if let origin, autoGoal(origin) == nil { item["progress"] = progress(t, origin, now: now, calendar: calendar, window: window) }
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
        if card.answer.type == .auto {   // ohne Text: gespeichert ist dort nur der Name
            guard let goal = card.answer.goal.flatMap(goal), let rhythm = card.rhythm else { return nil }
            return ["answer": ["type": "auto", "goal": goal] as Item, "rhythm": describe(rhythm)]
        }
        guard let text = Rules.clean(card.text, 300, lines: true) else { return nil }
        let isScale = card.answer.type == .scale
        var item: Item = ["text": text, "answer": Rules.compact(["type": card.answer.type.rawValue,
                                                                 "note": isScale ? card.answer.note : nil])]
        if let rhythm = card.rhythm { item["rhythm"] = describe(rhythm) }
        if let fulfilled = card.fulfilled {
            let limit = fulfilled.rule == .entered ? nil : fulfilled.value.map { Rules.clamp($0, 1, 5) }
            if fulfilled.rule == .entered || limit != nil {
                item["fulfilled"] = Rules.compact(["rule": fulfilled.rule.rawValue, "value": limit])
            }
        }
        return item
    }

    private static func describe(_ rhythm: ClaudeCard.Rhythm) -> Item { ["unit": "week", "times": Rules.clamp(rhythm.times, 1, 7)] }

    // MARK: - Selbstfuellende Karten (D4)

    /// Ziel einer selbstfuellenden Karte, sonst nil.
    private static func autoGoal(_ origin: ClaudeOrigin) -> ClaudeChallenge.Impulse.Goal? {
        origin.card.flatMap { $0.answer.type == .auto ? $0.answer.goal : nil }
    }

    /// Erster gezeigter Tag: Ankunft, hoechstens heute minus 89 und nie nach heute.
    private static func firstAutoDay(_ t: Tracker, _ origin: ClaudeOrigin, now: Date, calendar: Calendar) -> Date {
        let today = calendar.startOfDay(for: now), arrival = calendar.startOfDay(for: min(origin.deliveredAt, t.createdAt))
        return min(max(arrival, lastDays(90, until: today, calendar: calendar).first ?? today), today)
    }

    /// Erfuellte Tage ab Ankunft und Stand der ganzen Woche, beides nach der Regel des Reiters (`WeekRhythm.sourceDays`);
    /// nil = unbekannt (AC-16): Minuten nicht lesbar oder Ziel-Gewohnheit nicht mehr da.
    private static func autoProgress(_ t: Tracker, _ origin: ClaudeOrigin, _ goal: ClaudeChallenge.Impulse.Goal, _ trackers: [Tracker],
                                     _ minutes: HabitSourceLoader.Minutes?, now: Date, calendar: Calendar, window: Int) -> Item? {
        let target = goal.trackerId.flatMap { HabitSourceLoader.goalTracker($0, in: trackers) }
        let today = calendar.startOfDay(for: now), first = firstAutoDay(t, origin, now: now, calendar: calendar)
        guard goal.source == .tracker ? target != nil : minutes != nil, let rhythm = origin.card?.rhythm,
              let from = WeekRhythm.weekDays(today: first, calendar: calendar).first else { return nil }
        let success = target?.successDays(from: from, to: today, calendar: calendar) ?? []
        func fulfilled(until day: Date) -> Set<Date> {
            WeekRhythm.sourceDays(goal: goal, minutes: minutes ?? [:], trackerSuccessDays: success, today: day, calendar: calendar)
        }
        let days = lastDays(window, until: today, calendar: calendar).filter { $0 >= first && fulfilled(until: $0).contains($0) }
        return Rules.compact(["days": days.map { ["date": dayText($0, calendar), "fulfilled": true] as Item },
                              "week": week(fulfilled(until: today), times: Rules.clamp(rhythm.times, 1, 7), today: today, calendar: calendar)])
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
    static func dayText(_ day: Date, _ calendar: Calendar) -> String {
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
