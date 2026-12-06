//
//  ChallengeStagesTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #175 (S7): Position in einer Stufenfolge, reine Funktion.
//  Spec: DOCS/specs/features/feature-175-karte-stufen.md (AC-2, AC-3), Entscheidung 4.
//  API: ChallengeStages.position(stageDays:total:day:) -> Ergebnis? mit stage (ab 1), count, dayInStage (ab 1), stageLength.
//

import XCTest
@testable import Lean_Health_Timer

final class ChallengeStagesTests: XCTestCase {

    private let dehnen = [3, 4, 7]

    private func pos(_ days: [Int]?, total: Int, day: Int) -> (stage: Int, count: Int, dayInStage: Int, stageLength: Int)? {
        guard let p = ChallengeStages.position(stageDays: days, total: total, day: day) else { return nil }
        return (p.stage, p.count, p.dayInStage, p.stageLength)
    }

    private func assertPos(_ days: [Int]?, total: Int, day: Int, _ expected: (Int, Int, Int, Int),
                           file: StaticString = #filePath, line: UInt = #line) {
        guard let p = pos(days, total: total, day: day) else {
            return XCTFail("Position fuer Tag \(day) fehlt", file: file, line: line)
        }
        XCTAssertEqual([p.stage, p.count, p.dayInStage, p.stageLength], [expected.0, expected.1, expected.2, expected.3],
                       "Tag \(day)", file: file, line: line)
    }

    /// Verhalten (AC-2): Dehnen einfuehren, Tag 3 ist der letzte Tag der ersten Stufe: Stufe 1 von 3, Tag 3 von 3.
    func testDehnenLastDayOfStageOne() {
        assertPos(dehnen, total: 14, day: 3, (1, 3, 3, 3))
    }

    /// Verhalten (AC-2): Der Tag danach beginnt Stufe 2 von 3, Tag 1 von 4.
    func testDehnenFirstDayOfStageTwo() {
        assertPos(dehnen, total: 14, day: 4, (2, 3, 1, 4))
        assertPos(dehnen, total: 14, day: 5, (2, 3, 2, 4))
    }

    /// Verhalten (AC-2): Tag 1 ist Stufe 1, Tag 1 von 3.
    func testDehnenFirstDay() {
        assertPos(dehnen, total: 14, day: 1, (1, 3, 1, 3))
    }

    /// Verhalten (AC-2): Der letzte Tag der Gesamtdauer ist Stufe 3, Tag 7 von 7; ein Tag darueber wird begrenzt.
    func testPositionLastDayOfStageThree() {
        assertPos(dehnen, total: 14, day: 14, (3, 3, 7, 7))
        assertPos(dehnen, total: 14, day: 15, (3, 3, 7, 7))
    }

    /// Verhalten (AC-3): Meditation einueben (7/7/14): Tag 8 ist Stufe 2 Tag 1 von 7, Tag 15 Stufe 3 Tag 1 von 14.
    func testMeditationEinuebenTagAchtUndFuenfzehn() {
        assertPos([7, 7, 14], total: 28, day: 8, (2, 3, 1, 7))
        assertPos([7, 7, 14], total: 28, day: 15, (3, 3, 1, 14))
        assertPos([7, 7, 14], total: 28, day: 28, (3, 3, 14, 14))
    }

    /// Verhalten (AC-3): Abendroutine (5/7/9): Stufenwechsel an Tag 6 und 13.
    func testAbendroutineStufenwechsel() {
        assertPos([5, 7, 9], total: 21, day: 5, (1, 3, 5, 5))
        assertPos([5, 7, 9], total: 21, day: 6, (2, 3, 1, 7))
        assertPos([5, 7, 9], total: 21, day: 13, (3, 3, 1, 9))
    }

    /// Verhalten: Ohne Stufenfeld (Altdaten, eine Stufe im alten Format) gibt es keine Position.
    func testPositionNilWithoutStageDays() {
        XCTAssertNil(pos(nil, total: 7, day: 3)?.stage)
    }

    /// Verhalten: Bei nur einem Eintrag gibt es keine Position (die Karte bleibt wie heute).
    func testPositionNilForSingleStage() {
        XCTAssertNil(pos([7], total: 7, day: 3)?.stage)
    }

    /// Verhalten: Passt die Summe nicht zur Gesamtdauer, gibt es keine Position (kein Raten).
    func testPositionNilWhenSumDoesNotMatchTotal() {
        XCTAssertNil(pos(dehnen, total: 13, day: 3)?.stage)
        XCTAssertNil(pos(dehnen, total: 15, day: 3)?.stage)
    }

    /// Verhalten: Tag 0 (oder davor) hat keine Position.
    func testPositionDayZeroIsNil() {
        XCTAssertNil(pos(dehnen, total: 14, day: 0)?.stage)
        XCTAssertNil(pos(dehnen, total: 14, day: -2)?.stage)
    }
}
