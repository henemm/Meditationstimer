//
//  ReminderDoneTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #178 (S10/11, Epic #160): geplante Mitteilung je Erinnerung und "erledigt je Inhalt"
//  (AC-3, AC-4, AC-10, AC-12, AC-14, AC-15). Spec: DOCS/specs/features/feature-178-erinnerung.md
//  (Entscheidungen 5, 8, 9, 10; Abschnitt "Angabe -> Wirkungstest").
//
//  Zeitabhaengiges laeuft ueber eine eingespeiste Uhr (`now`), nie ueber die Echtzeit.
//
//  Vorausgesetzte neue App-Schnittstellen (Vertrag fuer den Developer; Namen verbindlich):
//
//    /// Was fuer die Planung bekannt ist (alles rein, keine Seiteneffekte).
//    struct ReminderPlanContext {
//        var diary: [SessionDiaryEntry] = []          // Sitzungstagebuch
//        var cardEntries: [String: [Date]] = [:]      // Karten-itemId (claude.…) -> Zeitpunkte der Eintraege
//        var knownItemIds: Set<String>? = nil         // vorhandene Inhalte (Preset-, Programm-, Karten-Kennung);
//                                                     // nil = nicht pruefen
//        var smartRemindersEnabled: Bool = true       // Hauptschalter (gilt fuer Claude-Erinnerungen)
//    }
//
//    /// Eine geplante Mitteilungsanfrage (je Erinnerung und Wochentag eine).
//    struct PlannedReminderRequest: Equatable {
//        let reminderId: UUID
//        let reminderItemId: String?          // `claude.itemId` der Erinnerung, nil bei eigenen
//        let weekday: Weekday
//        let hour: Int
//        let minute: Int
//        let title: String
//        let body: String                     // = content.body = reminder.message
//        let target: [String: String]?        // = userInfo["target"]
//        let cancelledToday: Bool             // true: die Mitteilung des heutigen Tages entfaellt (nicht angemeldet)
//    }
//
//    extension SmartReminderEngine {
//        /// Reine Planung: je aktive Erinnerung und gewaehltem Wochentag eine Anfrage; Ziel geloescht -> keine Anfrage;
//        /// heutiger Wochentag und Inhalt erledigt -> `cancelledToday == true`.
//        static func plannedRequests(_ reminders: [SmartReminder], context: ReminderPlanContext,
//                                    now: Date, calendar: Calendar) -> [PlannedReminderRequest]
//        /// "Ist Ziel heute erledigt": Ziel mit Kennung (Preset/Programm) -> Tagebuch-Eintrag mit derselben `programId`
//        /// und `startedAt` in [Ausloesezeit heute - lookbackHours, Ausloesezeit heute); Karte -> Eintrag am Kalendertag
//        /// von `now`; Ziele ohne Kennung -> false (dort gilt weiter der Typ-Abgleich ueber Health).
//        static func isDoneToday(_ reminder: SmartReminder, context: ReminderPlanContext,
//                                now: Date, calendar: Calendar) -> Bool
//    }
//
//    extension SessionDiary {
//        /// Gibt es eine Sitzung mit dieser Kennung im Zeitraum (Beginn eingeschlossen, Ende ausgeschlossen)?
//        func hasSession(programId: String, in interval: DateInterval) -> Bool
//        /// Seed `UITEST_SEED_ITEM`: speichert ueber denselben Schreibweg wie AtemView/WorkoutProgramsView eine Sitzung
//        /// des Inhalts `itemId` (programId aus `SessionDiary.programId(claudeItemId:uuid:)`, startedAt = now).
//        /// Unbekannter Inhalt -> nil, nichts geschrieben.
//        @discardableResult
//        func recordSeed(itemId: String, presets: [AtemView.Preset], sets: [WorkoutSet], now: Date) -> SessionDiaryEntry?
//    }
//

import XCTest
@testable import Lean_Health_Timer

final class ReminderDoneTests: XCTestCase {

    private let cal = S10.calendar

    // MARK: - Hilfen

    private func plan(_ reminders: [SmartReminder], _ context: ReminderPlanContext = ReminderPlanContext(),
                      now: Date) -> [PlannedReminderRequest] {
        SmartReminderEngine.plannedRequests(reminders, context: context, now: now, calendar: cal)
    }

    private func requests(_ all: [PlannedReminderRequest], for r: SmartReminder) -> [PlannedReminderRequest] {
        all.filter { $0.reminderId == r.id }
    }

    /// Anfrage des Wochentags von `now` (heute) fuer die Erinnerung.
    private func today(_ all: [PlannedReminderRequest], _ r: SmartReminder, now: Date) -> PlannedReminderRequest? {
        requests(all, for: r).first { $0.weekday == S10.weekday(of: now) }
    }

    private func reminderJSON(_ id: String, time: String = "20:00", weekdays: [String] = ["monday", "tuesday"],
                              lookback: Int = 12, message: String = "Zeit", target: [String: Any]) -> [String: Any] {
        ["kind": "reminder", "itemId": id, "revision": 1, "title": "T \(id)", "message": message, "time": time,
         "weekdays": weekdays, "lookbackHours": lookback, "target": target]
    }

    private func breathJSON(_ id: String) -> [String: Any] {
        ["kind": "breath", "itemId": id, "revision": 1, "name": "Atem \(id)", "symbol": "🌙", "inhaleSeconds": 4,
         "holdInSeconds": 2, "exhaleSeconds": 6, "holdOutSeconds": 0, "rounds": 10]
    }

    private func programJSON(_ id: String) -> [String: Any] {
        ["kind": "program", "itemId": id, "revision": 1, "name": "Prog \(id)", "symbol": "💪", "rounds": 2,
         "steps": [["exerciseId": "builtin.planke", "workSeconds": 30, "restSeconds": 10]]]
    }

    private func deliver(_ items: [[String: Any]], to state: ClaudeApplyState = S10.empty(),
                         format: String = "hhhaven.delivery/2") throws -> ClaudeApplyState {
        let d = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: [
            "format": format, "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
            "createdAt": "2026-12-06T10:00:00Z", "why": "Test", "items": items] as [String: Any]))
        let (next, result) = apply(d, to: state, lastSnapshotAt: nil, now: S10.monday)
        XCTAssertEqual(result, .applied)
        return next
    }

    /// Erinnerung an Atem-Inhalt `claude.done-atem` (20:00, Mo+Di, Lookback 12) samt Inhalt.
    private func breathReminder() throws -> (ClaudeApplyState, SmartReminder) {
        let state = try deliver([breathJSON("claude.done-atem"),
                                 reminderJSON("claude.done-rem", target: ["type": "meditation", "itemId": "claude.done-atem"])])
        return (state, try XCTUnwrap(state.reminders.first))
    }

    /// Erinnerung an Programm `claude.done-prog` (20:00, Mo+Di, Lookback 12) samt Programm.
    private func programReminder() throws -> (ClaudeApplyState, SmartReminder) {
        let state = try deliver([programJSON("claude.done-prog"), programJSON("claude.done-prog-2"),
                                 reminderJSON("claude.done-rem-w", target: ["type": "workout", "itemId": "claude.done-prog"])])
        return (state, try XCTUnwrap(state.reminders.first))
    }

    private var monday19: Date { S10.date(2026, 12, 7, 19, 0) }
    private var monday1830: Date { S10.date(2026, 12, 7, 18, 30) }

    // MARK: - AC-3 Wenn-dann-Anker

    /// Verhalten: Die geplante Mitteilung traegt genau den gelieferten Satz "Nach dem Zähneputzen eine Minute atmen".
    func testPlannedRequestBodyIsExactWennDannText() throws {
        let (_, r) = try S10.appliedReminder("valid/reminder-wenn-dann-anker.json", now: S10.monday)
        let all = requests(plan([r], now: S10.monday), for: r)
        XCTAssertFalse(all.isEmpty, "nichts geplant")
        for req in all { XCTAssertEqual(req.body, "Nach dem Zähneputzen eine Minute atmen") }
    }

    /// Verhalten: Uhrzeit und Wochentage der geplanten Anfragen sind die der Lieferung, je Wochentag genau eine Anfrage.
    func testPlannedTriggerMatchesDeliveredTimeAndWeekdays() throws {
        let file = "valid/reminder-wenn-dann-anker.json"
        let raw = try S10.reminderItemJSON(file)
        let (h, m) = S10.parseTime(try XCTUnwrap(raw["time"] as? String))
        let days = S10.weekdays(raw["weekdays"])
        XCTAssertFalse(days.isEmpty)
        let (_, r) = try S10.appliedReminder(file, now: S10.monday)
        let all = requests(plan([r], now: S10.monday), for: r)
        XCTAssertEqual(all.count, days.count, "je Wochentag genau eine Anfrage, keine weiteren")
        XCTAssertEqual(Set(all.map(\.weekday)), days)
        for req in all {
            XCTAssertEqual(req.hour, h)
            XCTAssertEqual(req.minute, m)
        }
    }

    // MARK: - AC-4 erledigt entfaellt

    /// Verhalten: Zazen 25 (20:00) an dem Tag vor 20:00 abgeschlossen -> die Mitteilung des Tages entfaellt.
    func testSessionBefore2000CancelsTodaysReminder() throws {
        let (_, r) = try S10.appliedReminder("valid/reminder-zazen-25-2000.json", now: S10.monday)
        XCTAssertEqual(S10.hourMinute(r.triggerTime).0, 20)
        let now = S10.firstDay(in: r.selectedDays, hour: 19, minute: 0)
        let session = S10.firstDay(in: r.selectedDays, hour: 18, minute: 30)
        let ctx = ReminderPlanContext(diary: [S10.diaryEntry("claude.zazen-25", at: session)])
        XCTAssertTrue(SmartReminderEngine.isDoneToday(r, context: ctx, now: now, calendar: cal))
        let req = try XCTUnwrap(today(plan([r], ctx, now: now), r, now: now), "Anfrage fuer heute fehlt ganz")
        XCTAssertTrue(req.cancelledToday, "Mitteilung des Tages muss entfallen")
    }

    /// Verhalten: Ohne Sitzung erscheint die Mitteilung an dem Tag.
    func testNoSessionKeepsTodaysReminder() throws {
        let (_, r) = try S10.appliedReminder("valid/reminder-zazen-25-2000.json", now: S10.monday)
        let now = S10.firstDay(in: r.selectedDays, hour: 19, minute: 0)
        XCTAssertFalse(SmartReminderEngine.isDoneToday(r, context: ReminderPlanContext(), now: now, calendar: cal))
        let req = try XCTUnwrap(today(plan([r], now: now), r, now: now))
        XCTAssertFalse(req.cancelledToday)
    }

    /// Verhalten: Eine andere Meditation laesst die Erinnerung an einen bestimmten Inhalt nicht entfallen.
    func testOtherMeditationDoesNotCancelItemReminder() throws {
        let (_, r) = try breathReminder()
        let ctx = ReminderPlanContext(diary: [S10.diaryEntry("claude.andere-meditation", at: monday1830),
                                              S10.diaryEntry(nil, at: monday1830, kind: .meditation)])
        XCTAssertFalse(SmartReminderEngine.isDoneToday(r, context: ctx, now: monday19, calendar: cal))
        XCTAssertEqual(today(plan([r], ctx, now: monday19), r, now: monday19)?.cancelledToday, false)
    }

    /// Verhalten: Eine Sitzung mit derselben Kennung im Fenster laesst die heutige Mitteilung entfallen.
    func testSessionWithSameItemIdCancelsToday() throws {
        let (_, r) = try breathReminder()
        let ctx = ReminderPlanContext(diary: [S10.diaryEntry("claude.done-atem", at: monday1830)])
        XCTAssertTrue(SmartReminderEngine.isDoneToday(r, context: ctx, now: monday19, calendar: cal))
        let all = requests(plan([r], ctx, now: monday19), for: r)
        XCTAssertEqual(all.first { $0.weekday == .monday }?.cancelledToday, true)
        XCTAssertEqual(all.first { $0.weekday == .tuesday }?.cancelledToday, false, "nur heute entfaellt")
    }

    /// Verhalten: Eine Sitzung ausserhalb des Lookback-Fensters zaehlt nicht.
    func testSessionOutsideLookbackDoesNotCancel() throws {
        let (_, r) = try breathReminder()
        // Ausloesung 20:00, Lookback 12 h -> Fenster ab 08:00; Sitzung 07:00 liegt davor.
        let ctx = ReminderPlanContext(diary: [S10.diaryEntry("claude.done-atem", at: S10.date(2026, 12, 7, 7, 0))])
        XCTAssertFalse(SmartReminderEngine.isDoneToday(r, context: ctx, now: monday19, calendar: cal))
        XCTAssertEqual(today(plan([r], ctx, now: monday19), r, now: monday19)?.cancelledToday, false)
    }

    /// Verhalten: Ein anderes Programm laesst die Erinnerung an ein bestimmtes Programm nicht entfallen.
    func testOtherProgramDoesNotCancel() throws {
        let (_, r) = try programReminder()
        let ctx = ReminderPlanContext(diary: [S10.diaryEntry("claude.done-prog-2", at: monday1830, kind: .workout)])
        XCTAssertFalse(SmartReminderEngine.isDoneToday(r, context: ctx, now: monday19, calendar: cal))
        XCTAssertEqual(today(plan([r], ctx, now: monday19), r, now: monday19)?.cancelledToday, false)
    }

    /// Verhalten: Dasselbe Programm heute im Fenster laesst die Mitteilung des Tages entfallen.
    func testSameProgramCancels() throws {
        let (_, r) = try programReminder()
        let ctx = ReminderPlanContext(diary: [S10.diaryEntry("claude.done-prog", at: monday1830, kind: .workout)])
        XCTAssertTrue(SmartReminderEngine.isDoneToday(r, context: ctx, now: monday19, calendar: cal))
        XCTAssertEqual(today(plan([r], ctx, now: monday19), r, now: monday19)?.cancelledToday, true)
    }

    /// Verhalten: Ein heutiger Eintrag der Karte "Schlaf-Check" laesst die Karten-Erinnerung heute entfallen.
    func testCardEntryTodayCancelsCardReminder() throws {
        let (_, r) = try S10.appliedReminder("valid/reminder-schlaf-check.json", now: S10.monday)
        let now = S10.firstDay(in: r.selectedDays, hour: 20, minute: 0)
        let entry = cal.date(bySettingHour: 7, minute: 15, second: 0, of: now)!
        let ctx = ReminderPlanContext(cardEntries: ["claude.schlaf-check": [entry]])
        XCTAssertTrue(SmartReminderEngine.isDoneToday(r, context: ctx, now: now, calendar: cal))
        XCTAssertEqual(today(plan([r], ctx, now: now), r, now: now)?.cancelledToday, true)
    }

    /// Verhalten: Ein Eintrag der Karte von gestern laesst die heutige Erinnerung nicht entfallen.
    func testCardEntryYesterdayDoesNotCancel() throws {
        let (_, r) = try S10.appliedReminder("valid/reminder-schlaf-check.json", now: S10.monday)
        let now = S10.firstDay(in: r.selectedDays, hour: 20, minute: 0)
        let yesterday = cal.date(byAdding: .hour, value: -21, to: now)!   // gestern 23:00
        let ctx = ReminderPlanContext(cardEntries: ["claude.schlaf-check": [yesterday]])
        XCTAssertFalse(SmartReminderEngine.isDoneToday(r, context: ctx, now: now, calendar: cal))
        XCTAssertEqual(today(plan([r], ctx, now: now), r, now: now)?.cancelledToday, false)
    }

    // MARK: - AC-12 Neustart und Seed

    /// Verhalten: Nach einem Neustart (Tagebuch neu aus der Ablage gelesen) bleibt die heutige Mitteilung entfallen.
    func testReplanAfterRestartKeepsTodayCancelled() throws {
        let (_, r) = try breathReminder()
        let defaults = S10.isolatedDefaults()
        SessionDiary(defaults: defaults, now: { self.monday1830 })
            .record(kind: .breath, programId: "claude.done-atem", startedAt: monday1830, durationSeconds: 300, completed: true)

        for later in [monday19, S10.date(2026, 12, 7, 19, 45)] {
            let reread = SessionDiary(defaults: defaults, now: { later })   // "neu gestartet"
            let ctx = ReminderPlanContext(diary: reread.entries())
            XCTAssertEqual(today(plan([r], ctx, now: later), r, now: later)?.cancelledToday, true, "\(later)")
        }
    }

    /// Verhalten: Am naechsten Tag wird wieder normal geplant (die wiederholende Erinnerung bleibt bestehen).
    func testReplanAfterRestartSchedulesTomorrow() throws {
        let (_, r) = try breathReminder()
        let ctx = ReminderPlanContext(diary: [S10.diaryEntry("claude.done-atem", at: monday1830)])
        let tuesday = S10.date(2026, 12, 8, 7, 0)
        let all = requests(plan([r], ctx, now: tuesday), for: r)
        XCTAssertEqual(Set(all.map(\.weekday)), [.monday, .tuesday], "beide Wochentage weiter geplant")
        XCTAssertTrue(all.allSatisfy { !$0.cancelledToday }, "am Folgetag entfaellt nichts")
    }

    /// Verhalten: Der Seed `UITEST_SEED_ITEM` schreibt eine Tagebuch-Sitzung mit der Kennung des Inhalts, wie AtemView.
    func testSeedItemWritesDiaryEntryWithProgramId() throws {
        let state = try S10.applied("valid/reminder-zazen-25.json", now: S10.monday)
        let defaults = S10.isolatedDefaults()
        let diary = SessionDiary(defaults: defaults, now: { S10.monday })
        let entry = try XCTUnwrap(diary.recordSeed(itemId: "claude.zazen-25", presets: state.presets, sets: state.sets,
                                                   now: S10.monday))
        let preset = try XCTUnwrap(state.presets.first { $0.claude?.itemId == "claude.zazen-25" })
        XCTAssertEqual(entry.programId, SessionDiary.programId(claudeItemId: preset.claude?.itemId, uuid: preset.id))
        XCTAssertEqual(entry.programId, "claude.zazen-25")
        XCTAssertEqual(entry.startedAt, S10.monday)
        XCTAssertEqual(SessionDiary(defaults: defaults).entries().map(\.programId), ["claude.zazen-25"])
        XCTAssertTrue(diary.hasSession(programId: "claude.zazen-25",
                                       in: DateInterval(start: S10.monday.addingTimeInterval(-60), duration: 120)))

        XCTAssertNil(diary.recordSeed(itemId: "claude.gibt-es-nicht", presets: state.presets, sets: state.sets, now: S10.monday))
        XCTAssertEqual(SessionDiary(defaults: defaults).entries().count, 1, "unbekannter Inhalt schreibt nichts")
    }

    /// Verhalten: Die Tagebuch-Abfrage findet nur Sitzungen mit derselben Kennung im Zeitraum.
    func testDiaryFindsOnlySameIdInWindow() {
        let defaults = S10.isolatedDefaults()
        let diary = SessionDiary(defaults: defaults, now: { self.monday19 })
        diary.record(kind: .breath, programId: "claude.a", startedAt: monday1830, durationSeconds: 60, completed: true)
        let window = DateInterval(start: S10.date(2026, 12, 7, 8, 0), end: S10.date(2026, 12, 7, 20, 0))
        XCTAssertTrue(diary.hasSession(programId: "claude.a", in: window))
        XCTAssertFalse(diary.hasSession(programId: "claude.b", in: window))
        XCTAssertFalse(diary.hasSession(programId: "claude.a",
                                        in: DateInterval(start: S10.date(2026, 12, 7, 19, 0), end: S10.date(2026, 12, 7, 20, 0))))
    }

    // MARK: - AC-14 Ziel geloescht

    /// Verhalten: Ist der Zielinhalt geloescht, wird fuer die Erinnerung nichts mehr geplant.
    func testDeletedTargetLeavesNothingPlanned() throws {
        let (state, r) = try breathReminder()
        let present = Set(state.presets.map { SessionDiary.programId(claudeItemId: $0.claude?.itemId, uuid: $0.id) })
        XCTAssertFalse(requests(plan([r], ReminderPlanContext(knownItemIds: present), now: monday19), for: r).isEmpty,
                       "Gegenprobe: mit vorhandenem Inhalt wird geplant")
        let gone = present.subtracting(["claude.done-atem"])
        XCTAssertTrue(requests(plan([r], ReminderPlanContext(knownItemIds: gone), now: monday19), for: r).isEmpty,
                      "geloeschter Inhalt: nichts geplant")
    }

    // MARK: - AC-15 Inhalt der geplanten Mitteilung

    /// Verhalten: Die geplante Anfrage fuer Zazen 25 traegt Uhrzeit, Wochentag, Text und das Ziel mit itemId.
    func testPlannedRequestCarriesTimeTextAndTarget() throws {
        let file = "valid/reminder-zazen-25.json"
        let raw = try S10.reminderItemJSON(file)
        let (h, m) = S10.parseTime(try XCTUnwrap(raw["time"] as? String))
        let (_, r) = try S10.appliedReminder(file, now: S10.monday)
        let all = requests(plan([r], now: S10.monday), for: r)
        XCTAssertEqual(Set(all.map(\.weekday)), S10.weekdays(raw["weekdays"]))
        for req in all {
            XCTAssertEqual(req.hour, h)
            XCTAssertEqual(req.minute, m)
            XCTAssertEqual(req.body, raw["message"] as? String)
            XCTAssertEqual(req.title, raw["title"] as? String)
            XCTAssertEqual(req.target, ["type": "breath", "id": "claude.zazen-25"])
            XCTAssertEqual(req.reminderItemId, raw["itemId"] as? String)
        }
    }

    // MARK: - AC-10 Wirkung je Angabe

    private func plannedFor(_ file: String) throws -> [PlannedReminderRequest] {
        let (_, r) = try S10.appliedReminder(file, now: S10.monday)
        return requests(plan([r], now: S10.monday), for: r)
    }

    /// Verhalten: Zwei Lieferungen, die sich nur in der Uhrzeit unterscheiden, ergeben verschiedene Ausloesezeiten.
    func testTimeDifferenceChangesPlannedTrigger() throws {
        let a = try plannedFor("vertrag/reminder-wirkung-uhrzeit-a.json")
        let b = try plannedFor("vertrag/reminder-wirkung-uhrzeit-b.json")
        let ta = S10.parseTime(try XCTUnwrap(try S10.reminderItemJSON("vertrag/reminder-wirkung-uhrzeit-a.json")["time"] as? String))
        let tb = S10.parseTime(try XCTUnwrap(try S10.reminderItemJSON("vertrag/reminder-wirkung-uhrzeit-b.json")["time"] as? String))
        XCTAssertFalse(ta == tb, "Aufbau: Uhrzeiten der Paare muessen verschieden sein")
        XCTAssertFalse(a.isEmpty)
        XCTAssertTrue(a.allSatisfy { $0.hour == ta.0 && $0.minute == ta.1 })
        XCTAssertTrue(b.allSatisfy { $0.hour == tb.0 && $0.minute == tb.1 })
        XCTAssertEqual(Set(a.map(\.weekday)), Set(b.map(\.weekday)), "sonst gleich")
        XCTAssertEqual(a.map(\.body), b.map(\.body), "sonst gleich")
    }

    /// Verhalten: Zwei Lieferungen, die sich nur in den Wochentagen unterscheiden, ergeben verschiedene Anfragen.
    func testWeekdaysDifferenceChangesPlannedRequests() throws {
        let fa = "vertrag/reminder-wirkung-wochentage-a.json", fb = "vertrag/reminder-wirkung-wochentage-b.json"
        let a = try plannedFor(fa), b = try plannedFor(fb)
        let da = S10.weekdays(try S10.reminderItemJSON(fa)["weekdays"])
        let db = S10.weekdays(try S10.reminderItemJSON(fb)["weekdays"])
        XCTAssertNotEqual(da, db, "Aufbau: Wochentage der Paare muessen verschieden sein")
        XCTAssertEqual(Set(a.map(\.weekday)), da)
        XCTAssertEqual(Set(b.map(\.weekday)), db)
        XCTAssertEqual(a.first?.hour, b.first?.hour)
        XCTAssertEqual(a.first?.minute, b.first?.minute)
    }

    /// Verhalten: Zwei Lieferungen, die sich nur im Text unterscheiden, ergeben verschiedene Mitteilungstexte.
    func testTextDifferenceChangesRequestBody() throws {
        let fa = "vertrag/reminder-wirkung-text-a.json", fb = "vertrag/reminder-wirkung-text-b.json"
        let a = try plannedFor(fa), b = try plannedFor(fb)
        let ma = try XCTUnwrap(try S10.reminderItemJSON(fa)["message"] as? String)
        let mb = try XCTUnwrap(try S10.reminderItemJSON(fb)["message"] as? String)
        XCTAssertNotEqual(ma, mb, "Aufbau: Texte der Paare muessen verschieden sein")
        XCTAssertFalse(a.isEmpty)
        XCTAssertTrue(a.allSatisfy { $0.body == ma })
        XCTAssertTrue(b.allSatisfy { $0.body == mb })
        XCTAssertEqual(Set(a.map(\.weekday)), Set(b.map(\.weekday)))
    }
}
