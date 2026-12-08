//
//  ReminderLeiterTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #243 (S10c, Epic #160): Erinnerung dauerhaft, Leiter von Einmal-Anfragen nach "erledigt".
//  Spec: DOCS/specs/features/feature-243-s10c-erinnerung-dauerhaft.md, Entscheidungen 1 bis 6 und 9, Test Plan AC-1 bis AC-5.
//
//  Regel: Hat `plannedRequests` fuer Erinnerung und Wochentag eine Einmal-Anfrage (`oneShotDate != nil`, heute erledigt oder
//  storniert), entsteht daraus eine Leiter aus K Einmal-Anfragen fuer Woche 1 bis K desselben Wochentags. Woche k hat
//  `oneShotDate = calendar.date(byAdding: .weekOfYear, value: k - 1, to: oneShotDate der Woche 1)`. Wiederholende Anfragen
//  bleiben unveraendert (je eine, `week == 1`).
//  Budget: R = Zahl der wiederholenden Anfragen, n = Zahl der Einmal-Anfragen; K = clamp(floor((budget - R) / n), 1, maxWeeks)
//  mit budget = 60 (4 Reserve bis 64) und maxWeeks = 52; bei n = 0 keine Leiter.
//
//  Alle Tests mit fester Uhr `now` und festem Kalender (gregorianisch, Europe/Berlin), nie mit der Echtzeit.
//
//  Vorgegebene Schnittstelle (der Developer baut genau diese; Namen verbindlich):
//
//    struct PlannedReminderRequest {            // bestehend, ein Feld neu:
//        ...
//        let oneShotDate: Date?                // bestehend (#238)
//        var week: Int = 1                     // NEU: 1 = Woche 1 (Anfrage aus plannedRequests), k >= 2 = Leiterstufe
//    }
//
//    extension SmartReminderEngine {
//        /// Kennung: Woche 1 "activity-reminder-<uuid>-<weekday>" (unveraendert), Woche k >= 2 "...-<weekday>-w<k>".
//        static func notificationIdentifier(reminderId: UUID, weekday: Weekday, week: Int = 1) -> String
//        /// Rein, ohne Seiteneffekte. Ausgabe: zuerst `planned` unveraendert (Woche 1, gleiche Reihenfolge), dann alle
//        /// Leiterstufen der Woche 2 (in der Reihenfolge der Einmal-Anfragen in `planned`), dann Woche 3, ... bis K.
//        static func expandedRequests(_ planned: [PlannedReminderRequest], now: Date, calendar: Calendar,
//                                     budget: Int = 60, maxWeeks: Int = 52) -> [PlannedReminderRequest]
//        /// Unveraendert (#238): nur `activity-reminder-*`-Kennungen aus `pending`, die nicht in `planned` stehen.
//        static func identifiersToRemove(pending: [String], planned: [String]) -> [String]
//    }
//
//    Engine-Seam (Entscheidung 9):
//        var lastPlannedRequests: [PlannedReminderRequest]    // unveraendert: Woche-1-Liste aus plannedRequests
//        var lastScheduledRequests: [PlannedReminderRequest]  // NEU: synchron in scheduleNotifications() gesetzt; genau die
//                                                            // erweiterte Liste aus expandedRequests, die per `add` angemeldet wird
//

import XCTest
@testable import Lean_Health_Timer

final class ReminderLeiterTests: XCTestCase {

    /// Fester Kalender: gregorianisch, Europe/Berlin.
    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        c.locale = Locale(identifier: "de_DE")
        return c
    }()

    private let allDays = Set(Weekday.allCases)
    private let doneContent = "claude.leiter-erledigt"
    private let openContent = "claude.leiter-offen"

    // MARK: - Hilfen

    private func at(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    private func weekday(of date: Date) -> Weekday {
        let n = cal.component(.weekday, from: date)
        return Weekday.allCases.first { $0.calendarWeekday == n }!
    }

    /// Wochentag wie in der Kennung (englisch klein).
    private func dayName(_ day: Weekday) -> String {
        ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"][day.calendarWeekday - 1]
    }

    /// Claude-Erinnerung an einen Atem-Inhalt, Ausloesung hh:mm, Rueckblick 12 h.
    private func reminder(days: Set<Weekday>, content: String, hour: Int = 20, minute: Int = 0) -> SmartReminder {
        let trigger = cal.date(bySettingHour: hour, minute: minute, second: 0, of: at(2026, 12, 1, 12))!
        var r = SmartReminder(id: UUID(), title: "Leiter", message: "Zeit fuer die Leiter.", hoursInactive: 12,
                              triggerTime: trigger, isEnabled: true, selectedDays: days, activityType: .mindfulness)
        r.target = .breath(breathId: content)
        r.claude = ClaudeOrigin(itemId: "claude.leiter-\(r.id.uuidString.prefix(8))", revision: 1, why: "Test",
                                packageId: nil, packageName: nil, deliveredAt: at(2026, 12, 1, 12))
        return r
    }

    /// Eigene Erinnerung (ohne Ziel, ohne Herkunft von Claude), taeglich um hh:mm.
    private func ownReminder(hour: Int = 20) -> SmartReminder {
        let trigger = cal.date(bySettingHour: hour, minute: 0, second: 0, of: at(2026, 12, 1, 12))!
        return SmartReminder(id: UUID(), title: "Eigene", message: "Eigene Erinnerung.", hoursInactive: 12,
                             triggerTime: trigger, isEnabled: true, selectedDays: allDays, activityType: .mindfulness)
    }

    /// Kontext: Sitzung des erledigten Inhalts um `sessionAt`, dazu optionale Stornos.
    private func context(doneAt sessionAt: Date, cancelled: [CancelledNotification] = []) -> ReminderPlanContext {
        var ctx = ReminderPlanContext(diary: [S10.diaryEntry(doneContent, at: sessionAt)])
        ctx.cancelled = cancelled
        return ctx
    }

    private func planned(_ reminders: [SmartReminder], _ ctx: ReminderPlanContext, now: Date) -> [PlannedReminderRequest] {
        SmartReminderEngine.plannedRequests(reminders, context: ctx, now: now, calendar: cal)
    }

    private func expanded(_ p: [PlannedReminderRequest], now: Date, budget: Int = 60, maxWeeks: Int = 52) -> [PlannedReminderRequest] {
        SmartReminderEngine.expandedRequests(p, now: now, calendar: cal, budget: budget, maxWeeks: maxWeeks)
    }

    private func id(_ r: PlannedReminderRequest) -> String {
        SmartReminderEngine.notificationIdentifier(reminderId: r.reminderId, weekday: r.weekday, week: r.week)
    }

    /// Leiter einer Erinnerung an einem Wochentag, nach Woche sortiert.
    private func ladder(_ all: [PlannedReminderRequest], _ reminderId: UUID, _ day: Weekday) -> [PlannedReminderRequest] {
        all.filter { $0.reminderId == reminderId && $0.weekday == day }.sorted { $0.week < $1.week }
    }

    private func ymdhm(_ date: Date?) -> [Int?] {
        guard let date else { return [] }
        let c = cal.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        return [c.year, c.month, c.day, c.hour, c.minute]
    }

    /// Hoechste Woche der Leiter (K) einer Erinnerung am Wochentag.
    private func k(_ all: [PlannedReminderRequest], _ reminderId: UUID, _ day: Weekday) -> Int {
        ladder(all, reminderId, day).map(\.week).max() ?? 0
    }

    // Montag, 7.12.2026
    private var monday17: Date { at(2026, 12, 7, 17) }
    private var monday18: Date { at(2026, 12, 7, 18) }

    // MARK: - AC-1 Leiter (rein)

    /// Verhalten: Erinnerung Mo/Mi/Fr, Montag erledigt -> Montage in 1, 2, 3 und 8 Wochen geplant (20:00 Ortszeit);
    /// Woche 1 behaelt die bisherige Kennung, Woche k traegt "-w<k>"; Mittwoch und Freitag bleiben wiederholend.
    func testMondayDoneYieldsMondaysInOneTwoThreeAndEightWeeks() throws {
        XCTAssertEqual(weekday(of: monday18), .monday, "Aufbau: 7.12.2026 ist ein Montag")
        let r = reminder(days: [.monday, .wednesday, .friday], content: doneContent)
        let all = expanded(planned([r], context(doneAt: monday17), now: monday18), now: monday18)

        let mondays = ladder(all, r.id, .monday)
        XCTAssertGreaterThan(mondays.count, 1, "Leiter fehlt: nur \(mondays.count) Montag-Anfrage(n)")
        let shots = mondays.compactMap(\.oneShotDate).map { ymdhm($0) }
        for expected in [[2026, 12, 14, 20, 0], [2026, 12, 21, 20, 0], [2026, 12, 28, 20, 0], [2027, 2, 1, 20, 0]] {
            XCTAssertTrue(shots.contains(expected.map { Optional($0) }), "Montag \(expected) fehlt in der Leiter: \(shots)")
        }
        XCTAssertTrue(mondays.allSatisfy { $0.oneShotDate != nil }, "alle Montag-Anfragen sind Einmal-Anfragen")
        XCTAssertEqual(mondays.map(\.week), Array(1...mondays.count), "Wochen lueckenlos ab 1")

        let uuid = r.id.uuidString
        XCTAssertEqual(id(try XCTUnwrap(mondays.first)), "activity-reminder-\(uuid)-monday", "Woche 1 ohne Zusatz")
        XCTAssertEqual(SmartReminderEngine.notificationIdentifier(reminderId: r.id, weekday: .monday),
                       "activity-reminder-\(uuid)-monday", "Standard week = 1")
        for req in mondays.dropFirst() {
            XCTAssertEqual(id(req), "activity-reminder-\(uuid)-monday-w\(req.week)", "Kennung Woche \(req.week)")
        }

        for day in [Weekday.wednesday, .friday] {
            let hits = ladder(all, r.id, day)
            XCTAssertEqual(hits.count, 1, "\(day): genau eine Anfrage: \(hits)")
            XCTAssertNil(hits.first?.oneShotDate, "\(day): wiederholend")
            XCTAssertEqual(hits.first?.week, 1, "\(day): Woche 1")
        }
    }

    // MARK: - AC-2 Heute entfaellt

    /// Verhalten: Auch mit Leiter ist fuer heute nichts geplant: keine Einmal-Anfrage mit Datum heute und keine
    /// wiederholende Anfrage fuer den heutigen Wochentag; jede Einmal-Anfrage liegt in der Zukunft.
    func testTodayStaysCancelledInLadder() throws {
        let r = reminder(days: allDays, content: doneContent)
        let all = expanded(planned([r], context(doneAt: monday17), now: monday18), now: monday18)
        XCTAssertGreaterThan(ladder(all, r.id, .monday).count, 1, "Leiter fehlt")
        XCTAssertFalse(all.contains { $0.oneShotDate.map { cal.isDate($0, inSameDayAs: monday18) } ?? false },
                       "keine Anfrage mit Datum heute")
        XCTAssertFalse(all.contains { $0.weekday == .monday && $0.oneShotDate == nil },
                       "keine wiederholende Montag-Anfrage (wuerde heute ausloesen)")
        XCTAssertTrue(all.compactMap(\.oneShotDate).allSatisfy { $0 > monday18 }, "Einmal-Anfragen nur in der Zukunft")
    }

    // MARK: - AC-3 Budget

    /// Verhalten: Sechs Claude-Erinnerungen taeglich plus eigene taegliche, alle heute erledigt (Claude per Tagebuch,
    /// eigene per Storno): hoechstens 60 Anfragen, mit 4 Reserve hoechstens 64.
    func testSixClaudePlusOwnDailyAllDoneStaysWithinBudget() throws {
        for ownCount in [1, 2] {
            let claude = (0..<6).map { _ in reminder(days: allDays, content: doneContent) }
            let own = (0..<ownCount).map { _ in ownReminder() }
            let cancelled = own.map { CancelledNotification(reminderID: $0.id, weekday: .monday, cancelledUntil: at(2026, 12, 7, 20)) }
            let p = planned(claude + own, context(doneAt: monday17, cancelled: cancelled), now: monday18)
            let n = p.filter { $0.oneShotDate != nil }.count
            XCTAssertEqual(n, 6 + ownCount, "Aufbau: alle \(6 + ownCount) Erinnerungen heute erledigt")
            let all = SmartReminderEngine.expandedRequests(p, now: monday18, calendar: cal)   // Standard: 60 / 52
            XCTAssertLessThanOrEqual(all.count, 60, "\(6 + ownCount) taegliche: hoechstens 60, ist \(all.count)")
            XCTAssertLessThanOrEqual(all.count + 4, 64, "mit Reserve hoechstens 64")
            let r = p.count - n
            let expectedK = max(1, min((60 - r) / n, 52))
            XCTAssertEqual(all.count, r + n * expectedK, "R=\(r), n=\(n): K=\(expectedK)")
            // eine eigene: R=42, n=7 -> K=2 (Leiter); zwei eigene: R=48, n=8 -> K=1 (nur Folgewoche)
            XCTAssertEqual(expectedK, ownCount == 1 ? 2 : 1, "Aufbau: K nach Formel")
            XCTAssertEqual(k(all, claude[0].id, .monday), expectedK, "K der ersten Erinnerung")
        }
    }

    /// Verhalten: K = clamp(floor((60 - R) / n), 1, 52); bei n = 0 keine Leiter.
    func testKFormula() throws {
        // R = 0, n = 1 -> 52
        let one = reminder(days: [.monday], content: doneContent)
        let a = expanded(planned([one], context(doneAt: monday17), now: monday18), now: monday18)
        XCTAssertEqual(k(a, one.id, .monday), 52, "R=0, n=1 -> 52")
        XCTAssertEqual(a.count, 52)

        // R = 0, n = 7 -> 8
        let seven = (0..<7).map { _ in reminder(days: [.monday], content: doneContent) }
        let b = expanded(planned(seven, context(doneAt: monday17), now: monday18), now: monday18)
        XCTAssertTrue(seven.allSatisfy { k(b, $0.id, .monday) == 8 }, "R=0, n=7 -> 8: \(seven.map { k(b, $0.id, .monday) })")
        XCTAssertEqual(b.count, 56)

        // R = 0, n = 42 -> 1
        let many = (0..<42).map { _ in reminder(days: [.monday], content: doneContent) }
        let c = expanded(planned(many, context(doneAt: monday17), now: monday18), now: monday18)
        XCTAssertEqual(c.count, 42, "R=0, n=42 -> 1 (keine weitere Woche)")
        XCTAssertTrue(c.allSatisfy { $0.week == 1 })

        // R = 59, n = 7 -> 1 (Altgrenze)
        let repeating = (0..<8).map { _ in reminder(days: allDays, content: openContent) }            // 56
            + (0..<3).map { _ in reminder(days: [.tuesday], content: openContent) }                     // 3
        let p = planned(repeating + seven, context(doneAt: monday17), now: monday18)
        XCTAssertEqual(p.filter { $0.oneShotDate == nil }.count, 59, "Aufbau: R = 59")
        XCTAssertEqual(p.filter { $0.oneShotDate != nil }.count, 7, "Aufbau: n = 7")
        let d = expanded(p, now: monday18)
        XCTAssertEqual(d.count, 66, "R=59, n=7 -> K=1 (Altgrenze), keine Leiterstufe")
        XCTAssertTrue(d.allSatisfy { $0.week == 1 })

        // n = 0 -> keine Leiter
        let none = planned([reminder(days: allDays, content: openContent)], context(doneAt: monday17), now: monday18)
        XCTAssertEqual(expanded(none, now: monday18), none, "n=0: Ausgabe gleich Eingabe")

        // Budget und Obergrenze wirken als Parameter
        XCTAssertEqual(k(expanded(planned([one], context(doneAt: monday17), now: monday18), now: monday18, budget: 10), one.id, .monday), 10)
        XCTAssertEqual(k(expanded(planned([one], context(doneAt: monday17), now: monday18), now: monday18, maxWeeks: 5), one.id, .monday), 5)
    }

    /// Verhalten: Reihenfolge stabil: zuerst die Eingabe unveraendert (Woche 1), dann Woche 2, 3, ... in der Reihenfolge der
    /// Einmal-Anfragen der Eingabe.
    func testLadderOrderIsStable() throws {
        let rs = [reminder(days: [.monday, .wednesday], content: doneContent), reminder(days: allDays, content: openContent),
                  reminder(days: [.monday], content: doneContent)]
        let p = planned(rs, context(doneAt: monday17), now: monday18)
        let shots = p.filter { $0.oneShotDate != nil }
        XCTAssertEqual(shots.count, 2, "Aufbau: zwei Einmal-Anfragen")
        let all = expanded(p, now: monday18)
        XCTAssertEqual(Array(all.prefix(p.count)), p, "Woche 1 = Eingabe unveraendert vorn")
        let rest = Array(all.dropFirst(p.count))
        XCTAssertFalse(rest.isEmpty, "Leiter fehlt")
        let kMax = rest.map(\.week).max() ?? 1
        XCTAssertEqual(rest.count, shots.count * (kMax - 1))
        for (i, req) in rest.enumerated() {
            let w = 2 + i / shots.count
            let src = shots[i % shots.count]
            XCTAssertEqual(req.week, w, "Position \(i): Woche")
            XCTAssertEqual(req.reminderId, src.reminderId, "Position \(i): Erinnerung")
            XCTAssertEqual(req.weekday, src.weekday)
            XCTAssertEqual(req.hour, src.hour)
            XCTAssertEqual(req.minute, src.minute)
            XCTAssertEqual(req.oneShotDate, cal.date(byAdding: .weekOfYear, value: w - 1, to: src.oneShotDate!))
        }
        XCTAssertEqual(expanded(p, now: monday18), all, "zweiter Aufruf gleich")
    }

    // MARK: - AC-4 Keine Doppelten, Ortszeit stabil

    /// Verhalten: Je Erinnerung und Kalendertag hoechstens eine Anfrage, ueber alle Wochen; ein Wochentag hat entweder eine
    /// wiederholende Anfrage oder eine Leiter, nie beides.
    func testNoDuplicateFireDatePerReminderAndDay() throws {
        let rs = [reminder(days: [.monday, .wednesday, .friday], content: doneContent), reminder(days: allDays, content: doneContent)]
        let all = expanded(planned(rs, context(doneAt: monday17), now: monday18), now: monday18)
        XCTAssertGreaterThan(all.count, 10, "Leiter fehlt")
        for r in rs {
            let mine = all.filter { $0.reminderId == r.id }
            for day in r.selectedDays {
                let hits = mine.filter { $0.weekday == day }
                let repeating = hits.filter { $0.oneShotDate == nil }
                XCTAssertTrue(repeating.isEmpty || hits.count == 1, "\(day): wiederholend und Leiter zugleich: \(hits)")
            }
            let days = mine.compactMap(\.oneShotDate).map { cal.startOfDay(for: $0) }
            XCTAssertEqual(days.count, Set(days).count, "doppelter Kalendertag: \(days)")
        }
    }

    /// Verhalten: Keine Kennung doppelt, auch ueber mehrere Erinnerungen und Wochen.
    func testNoDuplicateIdentifiers() throws {
        let rs = [reminder(days: [.monday, .wednesday, .friday], content: doneContent), reminder(days: allDays, content: doneContent),
                  reminder(days: allDays, content: openContent)]
        let all = expanded(planned(rs, context(doneAt: monday17), now: monday18), now: monday18)
        XCTAssertTrue(all.contains { $0.week >= 2 }, "Leiter fehlt")
        let ids = all.map(id)
        XCTAssertEqual(ids.count, Set(ids).count, "doppelte Kennungen")
    }

    /// Leiter am Sonntag `sunday` um 20:00 (erledigt 17:00, jetzt 18:00); prueft Wochentag, 20:00 Ortszeit, 7 Kalendertage
    /// Abstand und liefert die Daten der Leiter.
    private func sundayLadder(_ sunday: Date, file: StaticString = #filePath, line: UInt = #line) throws -> [Date] {
        XCTAssertEqual(weekday(of: sunday), .sunday, "Aufbau: \(sunday) ist kein Sonntag", file: file, line: line)
        let now = cal.date(bySettingHour: 18, minute: 0, second: 0, of: sunday)!
        let r = reminder(days: allDays, content: doneContent)
        let all = expanded(planned([r], context(doneAt: cal.date(bySettingHour: 17, minute: 0, second: 0, of: sunday)!), now: now), now: now)
        let dates = ladder(all, r.id, .sunday).compactMap(\.oneShotDate)
        guard dates.count >= 8 else { throw LadderTooShort(count: dates.count) }
        for (i, d) in dates.enumerated() {
            let c = cal.dateComponents([.hour, .minute, .weekday], from: d)
            XCTAssertEqual([c.hour, c.minute], [20, 0], "Woche \(i + 1): Ortszeit \(d)", file: file, line: line)
            XCTAssertEqual(c.weekday, 1, "Woche \(i + 1): Sonntag", file: file, line: line)
            if i > 0 {
                XCTAssertEqual(cal.dateComponents([.day], from: cal.startOfDay(for: dates[i - 1]), to: cal.startOfDay(for: d)).day, 7,
                               "Woche \(i + 1): sieben Kalendertage nach Woche \(i)", file: file, line: line)
            }
        }
        return dates
    }

    /// Verhalten: Ueber die Sommerzeit (28.3.2027) bleibt jede Leiterstufe um 20:00 Ortszeit.
    func testDstMarchKeepsLocalTime() throws {
        let dates = try sundayLadder(at(2027, 3, 21, 12))
        XCTAssertEqual(ymdhm(dates.first), [2027, 3, 28, 20, 0])
        XCTAssertEqual(ymdhm(dates.dropFirst().first), [2027, 4, 4, 20, 0])
        XCTAssertEqual(dates[0].timeIntervalSince(at(2027, 3, 21, 20)), 7 * 86400 - 3600, accuracy: 0.5, "Sommerzeit: 1 h weniger")
    }

    /// Verhalten: Ueber die Winterzeit (31.10.2027) bleibt jede Leiterstufe um 20:00 Ortszeit.
    func testDstOctoberKeepsLocalTime() throws {
        let dates = try sundayLadder(at(2027, 10, 17, 12))
        XCTAssertEqual(ymdhm(dates.first), [2027, 10, 24, 20, 0])
        XCTAssertEqual(ymdhm(dates.dropFirst().first), [2027, 10, 31, 20, 0])
        XCTAssertEqual(dates[1].timeIntervalSince(dates[0]), 7 * 86400 + 3600, accuracy: 0.5, "Winterzeit: 1 h mehr")
    }

    /// Verhalten: Ueber den Jahreswechsel laeuft die Leiter mit 20:00 Ortszeit weiter (3.1., 10.1., 17.1.2027).
    func testYearEndKeepsLocalTime() throws {
        let dates = try sundayLadder(at(2026, 12, 27, 12))
        XCTAssertEqual(dates.prefix(3).map { ymdhm($0) },
                       [[2027, 1, 3, 20, 0], [2027, 1, 10, 20, 0], [2027, 1, 17, 20, 0]].map { $0.map { Optional($0) } })
    }

    // MARK: - AC-5 Keine verwaisten Leiterstufen

    /// Verhalten: Schrumpft K (mehr Erinnerungen) oder entfaellt die Erinnerung, stehen die alten "-w<k>"-Kennungen in
    /// `identifiersToRemove`; was neu geplant wird, nie.
    func testIdentifiersToRemoveDropsOrphanLadderIdentifiers() throws {
        let r = reminder(days: allDays, content: doneContent)
        let before = expanded(planned([r], context(doneAt: monday17), now: monday18), now: monday18).map(id)
        XCTAssertTrue(before.contains("activity-reminder-\(r.id.uuidString)-monday-w2"), "Aufbau: Leiter mit w2")
        let kBefore = before.filter { $0.contains("-monday-w") }.count + 1

        // K schrumpft: sechs weitere taegliche, alle erledigt
        let more = [r] + (0..<6).map { _ in reminder(days: allDays, content: doneContent) }
        let after = expanded(planned(more, context(doneAt: monday17), now: monday18), now: monday18).map(id)
        let kAfter = after.filter { $0.hasPrefix("activity-reminder-\(r.id.uuidString)-monday-w") }.count + 1
        guard kAfter < kBefore else { return XCTFail("Aufbau: K schrumpft nicht (\(kBefore) -> \(kAfter)), Leiter fehlt") }
        let remove = SmartReminderEngine.identifiersToRemove(pending: before, planned: after)
        let orphans = (kAfter + 1...kBefore).map { "activity-reminder-\(r.id.uuidString)-monday-w\($0)" }
        XCTAssertEqual(Set(remove), Set(orphans), "genau die Stufen ueber K werden entfernt")
        XCTAssertTrue(Set(remove).isDisjoint(with: after), "nichts entfernen, was neu geplant wird")

        // Erinnerung entfaellt (zurueckgenommen oder geloescht): alles weg, auch die Leiter
        let gone = SmartReminderEngine.identifiersToRemove(pending: before, planned: [])
        XCTAssertEqual(Set(gone), Set(before), "alle Kennungen samt -w<k> werden entfernt")
    }

    // MARK: - Engine (Entscheidung 9)

    /// Verhalten: Die Engine meldet die Leiter an (`lastScheduledRequests` = erweiterte Liste), waehrend
    /// `lastPlannedRequests` je Wochentag genau eine Anfrage bleibt.
    func testEngineSchedulesLadderButPlannedStaysOnePerWeekday() throws {
        let local = Calendar.current
        let now = local.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 18))!
        let trigger = local.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 20))!
        var r = SmartReminder(id: UUID(), title: "Leiter", message: "Zeit.", hoursInactive: 12, triggerTime: trigger,
                              isEnabled: true, selectedDays: allDays, activityType: .mindfulness)
        r.target = .breath(breathId: doneContent)
        r.claude = ClaudeOrigin(itemId: "claude.leiter-engine", revision: 1, why: "Test", packageId: nil, packageName: nil,
                                deliveredAt: trigger)
        let diary = [S10.diaryEntry(doneContent, at: local.date(byAdding: .hour, value: -1, to: now)!)]
        let defaults = S10.isolatedDefaults("engine-243-\(UUID().uuidString)")
        defaults.set(try JSONEncoder().encode([r]), forKey: "smartReminders")
        let engine = SmartReminderEngine(nowProvider: { now }, defaults: defaults, notificationCenter: NotificationCenter(),
                                         contextProvider: { ReminderPlanContext(diary: diary) })
        engine.scheduleNotifications()

        let plannedMine = engine.lastPlannedRequests.filter { $0.reminderId == r.id }
        XCTAssertEqual(plannedMine.count, 7, "lastPlannedRequests: je Wochentag genau eine")
        XCTAssertEqual(Set(plannedMine.map(\.weekday)), allDays)
        XCTAssertTrue(plannedMine.allSatisfy { $0.week == 1 })

        let scheduled = engine.lastScheduledRequests
        XCTAssertEqual(scheduled, SmartReminderEngine.expandedRequests(engine.lastPlannedRequests, now: now, calendar: local),
                       "lastScheduledRequests = expandedRequests(lastPlannedRequests)")
        let today = weekdayLocal(now, local)
        let mineToday = scheduled.filter { $0.reminderId == r.id && $0.weekday == today }
        XCTAssertGreaterThan(mineToday.count, 1, "Leiter fehlt in der Anmeldung")
        XCTAssertLessThanOrEqual(scheduled.count, 60, "Budget")
    }

    private struct LadderTooShort: Error, CustomStringConvertible {
        let count: Int
        var description: String { "Leiter zu kurz: \(count) Sonntag-Anfrage(n), erwartet mindestens 8" }
    }

    private func weekdayLocal(_ date: Date, _ c: Calendar) -> Weekday {
        let n = c.component(.weekday, from: date)
        return Weekday.allCases.first { $0.calendarWeekday == n }!
    }
}
