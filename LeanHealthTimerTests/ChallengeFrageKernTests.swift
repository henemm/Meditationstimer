//
//  ChallengeFrageKernTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #380 (Epic #44): Frage bei ausgelassenem Tag. Spec: DOCS/specs/fast/feat-380-impuls-frage.md (AC-1 bis AC-6).
//
//  Festgelegte Schnittstelle (noch nicht im App-Code):
//    ChallengeProgress.Decisions.asked: Set<Date>; init(extendedBy:madeUp:asked:)
//    ChallengeProgress.oldestUnaskedMissedDay(asked: Set<Date>) -> Date?      (aelteste `skipped`-Tag, nicht in `asked`, nie heute)
//    ClaudeStoredChallenge.extendedBy: Int?, .madeUpDays: [String]?, .askedDays: [String]?   (JJJJ-MM-TT, Ortszeit; Altdaten nil)
//    ChallengeTodayItem.missedDay: Date?, .canMakeUp: Bool   (nur Phase laufend; Entscheidungen kommen aus dem gespeicherten Rahmen)
//    Die Abschrift (HabitTranscript.challenges) meldet progress.extendedBy aus dem Rahmen.
//

import XCTest
@testable import Lean_Health_Timer

final class ChallengeFrageKernTests: XCTestCase {

    private typealias S = TranscriptTestSupport
    private let cal = S.berlin

    private func day(_ text: String) -> Date { S.tagesbeginn(text) }

    private func frame(start: String = "2026-12-01", days: Int = 7, impulses: [ClaudeChallenge.Impulse]? = nil) -> ClaudeStoredChallenge {
        let list = impulses ?? (1...days).map { S.impulse("Impuls \($0)") }
        return S.plan("claude.frage", title: "Frage", start: start, stages: [S.Stage(impulses: list)])
    }

    private func progress(_ f: ClaudeStoredChallenge, entries: Set<Date> = [], today: String) throws -> ChallengeProgress {
        try XCTUnwrap(ChallengeProgress.compute(startDate: f.startDate, days: f.days, impulseCount: f.impulses.count,
                                                entryDays: entries, today: S.date(today), calendar: cal))
    }

    private func items(_ f: ClaudeStoredChallenge, entries: Set<Date> = [], today: String) -> [ChallengeTodayItem] {
        ChallengeTodayState.items(frames: [f], entryDaysByItemId: [f.claude.itemId: entries], notesByItemId: [:],
                                  today: S.date(today), calendar: cal, locale: Locale(identifier: "de_DE"))
    }

    // MARK: - Kernfunktion (AC-1, AC-5)

    /// Verhalten: Gefragt wird der aelteste ausgelassene Tag, nicht der juengere.
    func testOldestMissedDayComesFirst() throws {
        let f = frame(start: "2026-12-01")
        let p = try progress(f, entries: [day("2026-12-01"), day("2026-12-04")], today: "2026-12-05T12:00:00+01:00")
        XCTAssertEqual(p.oldestUnaskedMissedDay(asked: []), day("2026-12-02"))
    }

    /// Verhalten: Schon gefragte Tage werden uebersprungen, der naechste aeltere ungefragte kommt dran.
    func testAskedDaysAreSkipped() throws {
        let f = frame(start: "2026-12-01")
        let p = try progress(f, entries: [day("2026-12-01")], today: "2026-12-05T12:00:00+01:00")
        XCTAssertEqual(p.oldestUnaskedMissedDay(asked: [day("2026-12-02")]), day("2026-12-03"))
        XCTAssertNil(p.oldestUnaskedMissedDay(asked: [day("2026-12-02"), day("2026-12-03"), day("2026-12-04")]))
    }

    /// Verhalten: Der heutige offene Tag gilt nie als ausgelassen; ohne Luecke gibt es keinen Tag.
    func testTodayIsNeverMissed() throws {
        let f = frame(start: "2026-12-01")
        let p = try progress(f, entries: [day("2026-12-01"), day("2026-12-02")], today: "2026-12-03T09:00:00+01:00")
        XCTAssertNil(p.oldestUnaskedMissedDay(asked: []))
    }

    // MARK: - Karte (AC-1, AC-2, AC-5)

    /// Verhalten: Die Karte traegt den aeltesten ausgelassenen Tag und erlaubt Nachholen bei Impuls-Tagen.
    func testItemCarriesMissedDayAndCanMakeUp() throws {
        let f = frame(start: "2026-12-01")
        let item = try XCTUnwrap(items(f, entries: [day("2026-12-01")], today: "2026-12-04T12:00:00+01:00").first)
        XCTAssertEqual(item.phase, .running)
        XCTAssertEqual(item.missedDay, day("2026-12-02"))
        XCTAssertTrue(item.canMakeUp)
    }

    /// Verhalten: Ohne Luecke und am heutigen offenen Tag traegt die Karte keine Frage.
    func testItemWithoutGapHasNoMissedDay() throws {
        let f = frame(start: "2026-12-01")
        let item = try XCTUnwrap(items(f, entries: [day("2026-12-01")], today: "2026-12-02T12:00:00+01:00").first)
        XCTAssertNil(item.missedDay)
    }

    /// Verhalten: Gefragte Tage aus dem gespeicherten Rahmen (`askedDays`) werden nicht erneut gefragt; danach kommt der naechste.
    func testItemSkipsAskedDaysFromFrame() throws {
        var f = frame(start: "2026-12-01")
        f.askedDays = ["2026-12-02"]
        let item = try XCTUnwrap(items(f, entries: [day("2026-12-01")], today: "2026-12-05T12:00:00+01:00").first)
        XCTAssertEqual(item.missedDay, day("2026-12-03"))
    }

    /// Verhalten: Ein ausgelassener Ziel-Tag wird gefragt, aber ohne Nachholen.
    func testGoalDayCannotBeMadeUp() throws {
        let goal = ClaudeChallenge.Impulse.Goal(source: .meditation, minutes: 10, trackerId: nil, trackerName: nil)
        let list = (1...5).map { n in n == 2 ? ClaudeChallenge.Impulse(text: "Ziel", moment: .day, question: nil, kind: .goal, goal: goal)
                                            : S.impulse("Impuls \(n)") }
        let f = frame(start: "2026-12-01", days: 5, impulses: list)
        let item = try XCTUnwrap(items(f, entries: [day("2026-12-01")], today: "2026-12-03T12:00:00+01:00").first)
        XCTAssertEqual(item.missedDay, day("2026-12-02"))
        XCTAssertFalse(item.canMakeUp, "Ziel-Tage erlauben kein Nachholen")
    }

    /// Verhalten (AC-3): Eine gespeicherte Verlaengerung zaehlt in die Gesamtzahl der Karte.
    func testExtendedByFromFrameRaisesTotalDays() throws {
        var f = frame(start: "2026-12-01")
        f.extendedBy = 1
        let item = try XCTUnwrap(items(f, today: "2026-12-04T12:00:00+01:00").first)
        XCTAssertEqual(item.totalDays, 8)
    }

    /// Verhalten (AC-2): Ein nachgeholter Tag (Eintrag und madeUpDays) gilt nicht mehr als ausgelassen.
    func testMadeUpDayIsNotMissed() throws {
        var f = frame(start: "2026-12-01")
        f.madeUpDays = ["2026-12-02"]; f.askedDays = ["2026-12-02"]
        let item = try XCTUnwrap(items(f, entries: [day("2026-12-01"), day("2026-12-02")], today: "2026-12-03T12:00:00+01:00").first)
        XCTAssertNil(item.missedDay)
    }

    // MARK: - Entscheidungen im Kern

    /// Verhalten: Decisions kennt `asked` und behaelt es.
    func testDecisionsCarryAsked() {
        let d = ChallengeProgress.Decisions(extendedBy: 1, madeUp: [day("2026-12-02")], asked: [day("2026-12-02"), day("2026-12-03")])
        XCTAssertEqual(d.asked.count, 2)
        XCTAssertEqual(ChallengeProgress.Decisions().asked, [])
    }

    // MARK: - Altdaten (AC-6)

    /// Verhalten: Gespeicherte Rahmen ohne die neuen Felder lassen sich lesen und zeigen die Frage, wenn ein Tag fehlt.
    func testOldStoredFrameWithoutNewFieldsDecodesAndAsks() throws {
        let f = frame(start: "2026-12-01")
        let data = try JSONEncoder().encode(f)
        let json = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        for key in ["extendedBy", "madeUpDays", "askedDays"] { XCTAssertNil(json[key], "Altdaten tragen \(key) nicht") }
        let decoded = try JSONDecoder().decode(ClaudeStoredChallenge.self, from: data)
        XCTAssertNil(decoded.extendedBy)
        XCTAssertNil(decoded.madeUpDays)
        XCTAssertNil(decoded.askedDays)
        let item = try XCTUnwrap(items(decoded, entries: [day("2026-12-01")], today: "2026-12-03T12:00:00+01:00").first)
        XCTAssertEqual(item.missedDay, day("2026-12-02"))
    }

    /// Verhalten: Die neuen Felder werden gespeichert und kommen unveraendert zurueck.
    func testNewFieldsRoundTrip() throws {
        var f = frame(start: "2026-12-01")
        f.extendedBy = 2; f.madeUpDays = ["2026-12-02"]; f.askedDays = ["2026-12-02", "2026-12-03"]
        let back = try JSONDecoder().decode(ClaudeStoredChallenge.self, from: JSONEncoder().encode(f))
        XCTAssertEqual(back, f)
        XCTAssertEqual(back.extendedBy, 2)
        XCTAssertEqual(back.askedDays, ["2026-12-02", "2026-12-03"])
    }

    // MARK: - Abschrift (AC-6)

    /// Verhalten: Die Abschrift an Claude meldet den echten Wert `extendedBy` statt 0.
    @MainActor
    func testTranscriptReportsRealExtendedBy() throws {
        var f = S.plan("claude.gehen", title: "Achtsam gehen", start: "2026-12-05", stages: [.impulses(["Eins", "Zwei", "Drei"])])
        f.extendedBy = 2
        let list = HabitTranscript.challenges([f], trackers: [], minutes: nil, now: S.date("2026-12-07T20:00:00+01:00"), calendar: cal)
        let entry = try XCTUnwrap(list.first)
        XCTAssertEqual((entry["progress"] as? [String: Any])?["extendedBy"] as? Int, 2)
    }
}
