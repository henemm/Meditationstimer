//
//  KarteWocheAnzeigeTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #177 (S9, AC-4): Wochenwechsel an der Anzeige-Funktion der Karte (nicht nur am Rechenkern).
//  Spec: "AC-4". Die Spec nennt `ChallengeTodayCard.cardItems`; im Code heisst die Funktion `ChallengeTodayState.cardItems`.
//  Vorausgesetzt: `ChallengeTodayItem.week: WeekRhythm.Progress?` (done, times, reached, marks).
//  Dezember 2026, Wochenbeginn Montag: Mo 7. bis So 13.; neue Woche ab Mo 14.
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class KarteWocheAnzeigeTests: XCTestCase {

    private var container: ModelContainer!
    private var context: ModelContext!
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        c.firstWeekday = 2
        return c
    }()

    override func setUp() async throws {
        try await super.setUp()
        container = try CardTestSupport.makeContainer()
        context = ModelContext(container)
    }

    override func tearDown() async throws {
        context = nil; container = nil
        try await super.tearDown()
    }

    private func at(_ d: Int, _ hour: Int = 10) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: d, hour: hour))!
    }

    /// Wochenkarte "Dehnen" (Skala, Eintrag zaehlt) mit Soll 3 und je einem Eintrag an den genannten Dezembertagen.
    private func card(times: Int = 3, entryDays: [Int]) throws -> Tracker {
        let t = try CardTestSupport.applyExample("tracker-dehnen-zweimal-die-woche.json", context: context)
        var origin = try XCTUnwrap(t.claudeOrigin)
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(origin)) as? [String: Any])
        var c = try XCTUnwrap(json["card"] as? [String: Any])
        c["rhythm"] = ["unit": "week", "times": times]
        json["card"] = c
        origin = try JSONDecoder().decode(ClaudeOrigin.self, from: JSONSerialization.data(withJSONObject: json))
        t.claudeOrigin = origin
        for d in entryDays { context.insert(TrackerLog(timestamp: at(d), value: 3, note: nil, tracker: t)) }
        try context.save()
        return t
    }

    private func item(_ t: Tracker, today: Date) throws -> ChallengeTodayItem {
        try XCTUnwrap(ChallengeTodayState.cardItems(trackers: [t], today: today, calendar: calendar).first)
    }

    /// Verhalten (AC-4): Zwei Eintraege diese Woche zeigen "2 von 3" mit zwei erfuellten Punkten; am ersten Tag der neuen Woche "0 von 3", Eingabe wieder offen.
    func testCardItemsShowTwoOfThreeThenZeroInNewWeek() throws {
        let t = try card(entryDays: [7, 8])
        let last = try XCTUnwrap(try item(t, today: at(13, 20)).week)
        XCTAssertEqual(last.done, 2)
        XCTAssertEqual(last.times, 3)
        XCTAssertFalse(last.reached)
        XCTAssertEqual(last.marks.filter { $0 == .fulfilled }.count, 2)

        let next = try item(t, today: at(14, 8))
        let week = try XCTUnwrap(next.week)
        XCTAssertEqual(week.done, 0)
        XCTAssertEqual(week.times, 3)
        XCTAssertFalse(week.marks.contains(.fulfilled))
        XCTAssertEqual(week.marks.first, .todayOpen)
        XCTAssertFalse(next.isDone, "in der neuen Woche ist die Eingabe wieder offen")
    }

    /// Verhalten (AC-4): Eine Karte mit erreichtem Soll ist in der neuen Woche wieder offen.
    func testCardItemsReachedCardIsOpenAgainInNewWeek() throws {
        let t = try card(entryDays: [7, 8, 9])
        let reached = try XCTUnwrap(try item(t, today: at(13, 20)).week)
        XCTAssertTrue(reached.reached)
        XCTAssertEqual(reached.done, 3)

        let next = try XCTUnwrap(try item(t, today: at(14, 8)).week)
        XCTAssertFalse(next.reached)
        XCTAssertEqual(next.done, 0)
    }
}
