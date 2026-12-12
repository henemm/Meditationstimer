//
//  ReminderCapTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #246 (S12 Schnitt 4, Epic #160): Kappung der an iOS uebergebenen Anfragen auf 60 (Systemgrenze 64).
//  Spec: DOCS/specs/features/feature-246-s12d-erinnerung-systemgrenze.md, Entscheidungen 1 und 2.
//
//  Vorgegebene Schnittstelle (Namen verbindlich):
//
//    extension SmartReminderEngine {
//        /// Rein. Hat `requests` hoechstens `budget` Eintraege, kommt die Liste unveraendert zurueck. Sonst bleiben die ersten
//        /// `budget` nach Sortierschluessel (aufsteigend): (1) naechste Ausloesung ab `now` (wiederholend:
//        /// `calendar.nextDate(after: now, matching: Uhrzeit + Wochentag, .nextTime)`, Einmal: `oneShotDate`),
//        /// (2) Gleichstand: wiederholend vor einmalig, (3) Gleichstand: Reihenfolge der Eingabe.
//        static func cappedRequests(_ requests: [PlannedReminderRequest], now: Date, calendar: Calendar,
//                                   budget: Int = 60) -> [PlannedReminderRequest]
//    }
//
//  Feste Uhr `now` und fester Kalender (gregorianisch, Europe/Berlin), nie die Echtzeit.
//

import XCTest
@testable import Lean_Health_Timer

final class ReminderCapTests: XCTestCase {

    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        c.locale = Locale(identifier: "de_DE")
        return c
    }()

    /// Montag, 7.12.2026, 18:00 Ortszeit.
    private var now: Date { cal.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 18))! }
    /// Dienstag, 8.12.2026, 20:00 Ortszeit (naechste Ausloesung eines wiederholenden Dienstags um 20:00).
    private var tuesday20: Date { cal.date(from: DateComponents(year: 2026, month: 12, day: 8, hour: 20))! }

    private func request(_ day: Weekday, hour: Int = 20, oneShot: Date? = nil) -> PlannedReminderRequest {
        PlannedReminderRequest(reminderId: UUID(), reminderItemId: nil, weekday: day, hour: hour, minute: 0, title: "Kappung",
                               body: "Zeit.", target: nil, cancelledToday: false, oneShotDate: oneShot)
    }

    private func capped(_ input: [PlannedReminderRequest], budget: Int) -> [PlannedReminderRequest] {
        SmartReminderEngine.cappedRequests(input, now: now, calendar: cal, budget: budget)
    }

    private func ids(_ list: [PlannedReminderRequest]) -> Set<UUID> { Set(list.map(\.reminderId)) }

    /// Verhalten: Gleichstand der Ausloesung: wiederholend vor einmalig (auch wenn die Einmal-Anfrage in der Eingabe vorn
    /// steht), dann Reihenfolge der Eingabe. Fernere Ausloesungen (Mittwoch) entfallen zuerst.
    func testCapTieRepeatingBeforeOneShotThenOriginalOrder() {
        let oneShotA = request(.tuesday, oneShot: tuesday20)
        let repeatB = request(.tuesday), repeatC = request(.tuesday), repeatF = request(.tuesday)
        let oneShotD = request(.tuesday, oneShot: tuesday20)
        let farE = request(.wednesday)
        let input = [oneShotA, repeatB, repeatC, repeatF, oneShotD, farE]

        XCTAssertEqual(tuesday20, cal.nextDate(after: now, matching: DateComponents(hour: 20, minute: 0, weekday: 3),
                                               matchingPolicy: .nextTime), "Aufbau: Gleichstand am Dienstag 20:00")
        // Budget 3: alle drei Wiederholenden vor der gleichzeitigen Einmal-Anfrage
        XCTAssertEqual(ids(capped(input, budget: 3)), ids([repeatB, repeatC, repeatF]), "wiederholend vor einmalig")
        // Budget 2: unter Wiederholenden mit Gleichstand gilt die Reihenfolge der Eingabe
        XCTAssertEqual(ids(capped(input, budget: 2)), ids([repeatB, repeatC]), "Gleichstand: Eingabereihenfolge")
        // Budget 4: dann die erste Einmal-Anfrage der Eingabe, nicht die zweite
        XCTAssertEqual(ids(capped(input, budget: 4)), ids([repeatB, repeatC, repeatF, oneShotA]), "Einmal: Eingabereihenfolge")
        // Budget 5: die ferne Wiederholende (Mittwoch) kommt zuletzt
        XCTAssertEqual(ids(capped(input, budget: 5)), ids([repeatB, repeatC, repeatF, oneShotA, oneShotD]), "fernere zuletzt")
    }

    /// Verhalten: Hat die Liste hoechstens `budget` Eintraege, kommt sie unveraendert zurueck (Inhalt und Reihenfolge).
    func testCapUnderBudgetReturnsInputUnchanged() {
        let input = [request(.wednesday), request(.tuesday, oneShot: tuesday20), request(.tuesday), request(.monday, hour: 19)]
        XCTAssertEqual(capped(input, budget: 60), input, "unter dem Budget unveraendert")
        XCTAssertEqual(capped(input, budget: input.count), input, "genau am Budget unveraendert")
        XCTAssertEqual(SmartReminderEngine.cappedRequests(input, now: now, calendar: cal), input, "Standardbudget 60")
        XCTAssertEqual(capped([], budget: 60), [], "leere Liste")
    }

    /// Verhalten: Mehr als 60 wiederholende Anfragen (zehn taegliche, nichts erledigt = 70): genau 60 bleiben, alle wiederholend,
    /// und jede behaltene naechste Ausloesung liegt nicht nach einer gekappten (die fernsten Wochentage entfallen).
    func testCapOverSixtyRepeatingDropsFarthestWeekdays() {
        let days = Weekday.allCases   // sunday zuerst, wie Calendar.weekday
        var input: [PlannedReminderRequest] = []
        for hour in 6..<16 { for day in days { input.append(request(day, hour: hour)) } }
        XCTAssertEqual(input.count, 70, "Aufbau: 10 taegliche mal 7 Wochentage")

        let result = capped(input, budget: 60)
        XCTAssertEqual(result.count, 60, "genau 60 bleiben")
        XCTAssertTrue(result.allSatisfy { $0.oneShotDate == nil }, "nur wiederholende")
        XCTAssertEqual(ids(result).count, 60, "keine Anfrage doppelt")

        func next(_ r: PlannedReminderRequest) -> Date {
            let wd = days.firstIndex(of: r.weekday)! + 1
            return cal.nextDate(after: now, matching: DateComponents(hour: r.hour, minute: r.minute, weekday: wd),
                                matchingPolicy: .nextTime)!
        }
        let kept = ids(result)
        let dropped = input.filter { !kept.contains($0.reminderId) }
        XCTAssertEqual(dropped.count, 10, "zehn entfallen")
        let latestKept = result.map(next).max()!
        XCTAssertTrue(dropped.allSatisfy { next($0) >= latestKept }, "jede behaltene Ausloesung <= jeder gekappten")
    }

    // MARK: - #229 Runde 5, AC-13 (Issue AC-36)

    /// Verhalten (#229 Runde 5, Spec feature-229-7-kappung-poster.md AC-13, Entscheidung 2): Die bestehende Regel bleibt,
    /// naechste Ausloesung zuerst. Eine Einmal-Anfrage der Woche 1 (heute erledigt, also gleicher Wochentag der Folgewoche,
    /// Montag 14.12. 08:00) liegt vor einer wiederholenden desselben Wochentags mit spaeterer Uhrzeit (Montag 10:00; heute
    /// schon vorbei, also 14.12. 10:00): Bei Budget 1 bleibt die Einmal-Anfrage. Bei Gleichstand der Ausloesung (beide
    /// 14.12. 10:00) steht die wiederholende vor der einmaligen.
    /// Dieser Test belegt bestehendes Verhalten (#246) und darf schon vor der Umsetzung gruen sein.
    func testCapOneShotWeekOneBeforeLaterRepeatingSameWeekday_tieRepeatingFirst() {
        let monday14At8 = cal.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 8))!
        let monday14At10 = cal.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 10))!
        XCTAssertEqual(cal.nextDate(after: now, matching: DateComponents(hour: 10, minute: 0, weekday: 2), matchingPolicy: .nextTime),
                       monday14At10, "Aufbau: wiederholend Montag 10:00 loest erst am 14.12. aus (heute 10:00 ist vorbei)")

        // Naehere Einmal-Anfrage vor fernerer wiederholender, auch wenn die wiederholende in der Eingabe vorn steht.
        let repeating = request(.monday, hour: 10)
        let oneShotEarlier = request(.monday, hour: 8, oneShot: monday14At8)
        XCTAssertEqual(ids(capped([repeating, oneShotEarlier], budget: 1)), ids([oneShotEarlier]),
                       "Einmal-Anfrage der Woche 1 (14.12. 08:00) vor wiederholender (14.12. 10:00)")

        // Gleichstand: wiederholend vor einmalig, auch wenn die einmalige in der Eingabe vorn steht.
        let oneShotTie = request(.monday, hour: 10, oneShot: monday14At10)
        XCTAssertEqual(ids(capped([oneShotTie, repeating], budget: 1)), ids([repeating]),
                       "Gleichstand 14.12. 10:00: wiederholend vor einmalig")
    }
}
