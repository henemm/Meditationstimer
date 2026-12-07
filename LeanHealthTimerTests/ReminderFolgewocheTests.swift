//
//  ReminderFolgewocheTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #238 (S10b, Epic #160): Folgewoche nach "erledigt" (AC-1).
//  Spec: DOCS/specs/features/feature-238-s10b-erinnerung.md, Entscheidungen 1 und 2, Test Plan AC-1.
//
//  Regel: Je Erinnerung und Wochentag genau eine Anfrage. `occ` = naechste Ausloesung ab `now`. Liegt `occ` heute und ist
//  die Erinnerung heute erledigt (Tagebuch) oder storniert (`cancelled`), ist die Anfrage eine Einmal-Anfrage mit
//  `oneShotDate == occ + 7 Tage` (Calendar-Arithmetik). Sonst wiederholend (`oneShotDate == nil`), auch wenn heute erledigt
//  wurde und die Ausloesung schon vorbei ist.
//
//  Alle Tests mit fester Uhr `now` und festem Kalender (gregorianisch, Europe/Berlin), nie mit der Echtzeit.
//
//  Vorgegebene Schnittstelle (der Developer baut genau diese; Namen verbindlich):
//
//    struct PlannedReminderRequest {            // bestehend, ein Feld neu:
//        ...
//        let cancelledToday: Bool              // bleibt (Information)
//        let oneShotDate: Date?                // NEU: nil = wiederholend; sonst Datum der Einmal-Anfrage (occ + 7 Tage)
//    }
//
//    struct ReminderPlanContext {               // bestehend, ein Feld neu:
//        ...
//        var cancelled: [CancelledNotification] = []   // NEU: Stornos des Alt-Pfads (cancelMatching*); ein Eintrag mit
//                                                      // reminderID + weekday und cancelledUntil > now gilt wie "erledigt"
//    }
//
//    extension SmartReminderEngine {
//        /// Kennung der Mitteilung, fuer wiederholende und Einmal-Anfrage gleich: "activity-reminder-<uuid>-<weekday>".
//        static func notificationIdentifier(reminderId: UUID, weekday: Weekday) -> String
//        /// Idempotentes Neuplanen: nur `activity-reminder-*`-Kennungen aus `pending`, die nicht in `planned` stehen.
//        static func identifiersToRemove(pending: [String], planned: [String]) -> [String]
//    }
//
//    Engine-Seam (Tests in SmartReminderEngineTests, Abschnitt "#238"):
//        init(nowProvider: @escaping () -> Date = Date.init, defaults: UserDefaults, notificationCenter: NotificationCenter,
//             contextProvider: (() -> ReminderPlanContext)? = nil)   // intern; `shared` bleibt
//        var lastPlannedRequests: [PlannedReminderRequest]   // synchron in scheduleNotifications() gesetzt, vor den
//                                                           // asynchronen UN-Aufrufen; genau die Anfragen, die per `add`
//                                                           // angemeldet werden (je Wochentag eine)
//        var planRunCount: Int                              // Zahl der Laeufe von scheduleNotifications()
//    Die Engine liest Zeit nur aus `nowProvider` (scheduleNotifications, isDoneToday, cancelledToday, cancelMatching*),
//    Erinnerungen und Stornos aus `defaults`, beobachtet ihre Auslöser auf `notificationCenter` und reicht ihre Stornos
//    als `context.cancelled` an `plannedRequests` weiter.
//

import XCTest
@testable import Lean_Health_Timer

final class ReminderFolgewocheTests: XCTestCase {

    /// Fester Kalender: gregorianisch, Europe/Berlin.
    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        c.locale = Locale(identifier: "de_DE")
        return c
    }()

    private let allDays = Set(Weekday.allCases)
    private let contentId = "claude.folgewoche-atem"

    // MARK: - Hilfen

    private func at(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    private func weekday(of date: Date) -> Weekday {
        let n = cal.component(.weekday, from: date)
        return Weekday.allCases.first { $0.calendarWeekday == n }!
    }

    /// Erinnerung von Claude an einen Atem-Inhalt, Ausloesung hh:mm (im festen Kalender), Rueckblick 12 h.
    private func reminder(days: Set<Weekday>, hour: Int = 20, minute: Int = 0) -> SmartReminder {
        let trigger = cal.date(bySettingHour: hour, minute: minute, second: 0, of: at(2026, 12, 1, 12))!
        var r = SmartReminder(id: UUID(), title: "Zazen 25", message: "Zeit für Zazen 25.", hoursInactive: 12,
                              triggerTime: trigger, isEnabled: true, selectedDays: days, activityType: .mindfulness)
        r.target = .breath(breathId: contentId)
        r.claude = ClaudeOrigin(itemId: "claude.folgewoche-erinnerung", revision: 1, why: "Test", packageId: nil,
                                packageName: nil, deliveredAt: at(2026, 12, 1, 12))
        return r
    }

    /// Kontext mit einer Sitzung des Inhalts um `sessionAt` (erledigt).
    private func done(at sessionAt: Date) -> ReminderPlanContext {
        ReminderPlanContext(diary: [S10.diaryEntry(contentId, at: sessionAt)])
    }

    private func plan(_ r: SmartReminder, _ ctx: ReminderPlanContext = ReminderPlanContext(), now: Date) -> [PlannedReminderRequest] {
        SmartReminderEngine.plannedRequests([r], context: ctx, now: now, calendar: cal).filter { $0.reminderId == r.id }
    }

    private func request(_ all: [PlannedReminderRequest], _ day: Weekday,
                         file: StaticString = #filePath, line: UInt = #line) throws -> PlannedReminderRequest {
        let hits = all.filter { $0.weekday == day }
        XCTAssertEqual(hits.count, 1, "je Wochentag genau eine Anfrage (\(day)): \(hits)", file: file, line: line)
        return try XCTUnwrap(hits.first, "keine Anfrage fuer \(day)", file: file, line: line)
    }

    private func assertDate(_ actual: Date?, _ expected: Date, _ what: String,
                            file: StaticString = #filePath, line: UInt = #line) {
        guard let actual else { return XCTFail("\(what): oneShotDate fehlt (nil = wiederholend)", file: file, line: line) }
        XCTAssertEqual(actual.timeIntervalSince1970, expected.timeIntervalSince1970, accuracy: 0.5,
                       "\(what): \(actual) statt \(expected)", file: file, line: line)
    }

    // Montag, 7.12.2026
    private var monday18: Date { at(2026, 12, 7, 18) }
    private var monday17: Date { at(2026, 12, 7, 17) }

    // MARK: - AC-1

    /// Verhalten: Heute, vor der Ausloesung, nicht erledigt -> die Mitteilung bleibt wiederholend geplant.
    func testTodayBeforeTriggerNotDoneIsRepeating() throws {
        let r = reminder(days: allDays)
        let today = try request(plan(r, now: monday18), .monday)
        XCTAssertNil(today.oneShotDate, "nicht erledigt: wiederholende Anfrage")
        XCTAssertEqual(today.hour, 20)
        XCTAssertEqual(today.minute, 0)
    }

    /// Verhalten: Heute erledigt, Ausloesung (20:00) steht noch bevor -> Einmal-Anfrage am selben Wochentag in 7 Tagen,
    /// gleiche Uhrzeit; die Woche darauf fehlt der Tag also nicht.
    func testTodayBeforeTriggerDoneIsOneShotPlusSevenDays() throws {
        let r = reminder(days: allDays)
        let today = try request(plan(r, done(at: monday17), now: monday18), .monday)
        assertDate(today.oneShotDate, at(2026, 12, 14, 20), "Folgewoche")
        XCTAssertEqual(today.hour, 20)
        XCTAssertEqual(today.minute, 0)
    }

    /// Verhalten: Heute erledigt, aber die Ausloesung ist schon vorbei -> nichts mehr zu unterdruecken, die Anfrage bleibt
    /// wiederholend (die naechste Ausloesung ist ohnehin die Folgewoche).
    func testTodayAfterTriggerDoneStaysRepeating() throws {
        let r = reminder(days: allDays)
        let now = at(2026, 12, 7, 21)
        let today = try request(plan(r, done(at: at(2026, 12, 7, 19)), now: now), .monday)
        XCTAssertNil(today.oneShotDate, "Ausloesung vorbei: wiederholend statt Einmal-Anfrage")
    }

    /// Verhalten: Heute storniert (Alt-Pfad cancelMatching*, Eintrag in `cancelled`) wirkt wie erledigt.
    func testTodayCancelledSameAsDone() throws {
        let r = reminder(days: allDays)
        var ctx = ReminderPlanContext()
        ctx.cancelled = [CancelledNotification(reminderID: r.id, weekday: .monday, cancelledUntil: at(2026, 12, 7, 20))]
        let today = try request(plan(r, ctx, now: monday18), .monday)
        assertDate(today.oneShotDate, at(2026, 12, 14, 20), "storniert wie erledigt")

        // Gegenprobe: Storno einer anderen Erinnerung wirkt nicht.
        var other = ReminderPlanContext()
        other.cancelled = [CancelledNotification(reminderID: UUID(), weekday: .monday, cancelledUntil: at(2026, 12, 7, 20))]
        XCTAssertNil(try request(plan(r, other, now: monday18), .monday).oneShotDate)
    }

    /// Verhalten: Erledigt heute aendert nur den heutigen Wochentag; alle anderen bleiben wiederholend.
    func testOtherWeekdaysUnaffectedByDone() throws {
        let r = reminder(days: allDays)
        let all = plan(r, done(at: monday17), now: monday18)
        XCTAssertEqual(all.count, 7, "je Wochentag eine Anfrage: \(all)")
        for day in Weekday.allCases where day != .monday {
            XCTAssertNil(try request(all, day).oneShotDate, "\(day) muss wiederholend bleiben")
        }
        XCTAssertNotNil(try request(all, .monday).oneShotDate)
    }

    /// Verhalten: Sonntag erledigt (Wochenwechsel danach) -> Einmal-Anfrage am naechsten Sonntag; Montag bleibt wiederholend.
    func testSundayDoneYieldsNextSunday() throws {
        let r = reminder(days: [.sunday, .monday])
        let sunday18 = at(2026, 12, 13, 18)
        XCTAssertEqual(weekday(of: sunday18), .sunday, "Aufbau: 13.12.2026 ist ein Sonntag")
        let all = plan(r, done(at: at(2026, 12, 13, 17)), now: sunday18)
        assertDate(try request(all, .sunday).oneShotDate, at(2026, 12, 20, 20), "naechster Sonntag")
        XCTAssertNil(try request(all, .monday).oneShotDate, "Montag nach dem Wochenwechsel bleibt wiederholend")
    }

    /// Verhalten: Erledigt am 27.12.2026 (Sonntag) vor 20:00 -> Einmal-Anfrage am 3.1.2027 um 20:00 (Jahreswechsel).
    func testYearEndDoneYieldsFirstWeekOfJanuary() throws {
        let r = reminder(days: allDays)
        let now = at(2026, 12, 27, 18)
        let all = plan(r, done(at: at(2026, 12, 27, 17)), now: now)
        let today = try request(all, weekday(of: now))
        assertDate(today.oneShotDate, at(2027, 1, 3, 20), "Jahreswechsel")
        let c = cal.dateComponents([.year, .month, .day, .hour, .minute], from: try XCTUnwrap(today.oneShotDate))
        XCTAssertEqual([c.year, c.month, c.day, c.hour, c.minute], [2027, 1, 3, 20, 0])
    }

    /// Verhalten: Ueber den Sommerzeitwechsel (28.3.2027) behaelt die Folgewoche 20:00 Ortszeit (kein Rechnen mit 86400 s).
    func testDstChangeKeepsLocalTime() throws {
        let r = reminder(days: allDays)
        let now = at(2027, 3, 21, 18)
        let all = plan(r, done(at: at(2027, 3, 21, 17)), now: now)
        let shot = try XCTUnwrap(try request(all, weekday(of: now)).oneShotDate, "Einmal-Anfrage fehlt")
        let c = cal.dateComponents([.year, .month, .day, .hour, .minute], from: shot)
        XCTAssertEqual([c.year, c.month, c.day, c.hour, c.minute], [2027, 3, 28, 20, 0], "20:00 Ortszeit nach Sommerzeitwechsel")
        XCTAssertEqual(shot.timeIntervalSince(at(2027, 3, 21, 20)), 7 * 86400 - 3600, accuracy: 0.5,
                       "Sommerzeit: eine Stunde weniger als 7 x 24 h")
    }

    /// Verhalten: Die Einmal-Anfrage traegt dieselbe Kennung wie die wiederholende (`activity-reminder-<uuid>-<weekday>`),
    /// damit ein spaeteres Neuplanen sie ersetzt statt zu verdoppeln.
    func testOneShotUsesSameIdentifierAsRepeating() throws {
        let r = reminder(days: allDays)
        let repeating = try request(plan(r, now: monday18), .monday)
        let oneShot = try request(plan(r, done(at: monday17), now: monday18), .monday)
        XCTAssertNil(repeating.oneShotDate)
        XCTAssertNotNil(oneShot.oneShotDate)
        let idRepeating = SmartReminderEngine.notificationIdentifier(reminderId: repeating.reminderId, weekday: repeating.weekday)
        let idOneShot = SmartReminderEngine.notificationIdentifier(reminderId: oneShot.reminderId, weekday: oneShot.weekday)
        XCTAssertEqual(idOneShot, idRepeating)
        XCTAssertEqual(idOneShot, "activity-reminder-\(r.id.uuidString)-monday")
    }

    /// Verhalten: Auch mit Einmal-Anfrage hat eine Erinnerung je Wochentag genau eine Anfrage (keine Doppelten).
    func testNoDuplicateWeekdaysForOneReminder() throws {
        let r = reminder(days: [.monday, .wednesday, .friday])
        let all = plan(r, done(at: monday17), now: monday18)
        XCTAssertEqual(all.map(\.weekday).count, Set(all.map(\.weekday)).count, "doppelte Wochentage: \(all)")
        XCTAssertEqual(Set(all.map(\.weekday)), [.monday, .wednesday, .friday])
        let ids = all.map { SmartReminderEngine.notificationIdentifier(reminderId: $0.reminderId, weekday: $0.weekday) }
        XCTAssertEqual(ids.count, Set(ids).count, "doppelte Kennungen: \(ids)")
    }
}
