//
//  WorkoutSwitchCueTests.swift
//  LeanHealthTimerTests
//
//  #341 (AC-3, AC-6, AC-7): Planung des Startsignals in der Wechselzeit und Klang `kurz`.
//  Spec: DOCS/specs/features/feature-341-seitenwechsel.md, Abschnitt 2.
//

import XCTest
@testable import Lean_Health_Timer

final class WorkoutSwitchCueTests: XCTestCase {

    /// AC-3: 5 s Wechselzeit: Auftakt nach 5 s minus seiner Laenge, endet also zum Beginn der zweiten Seite.
    func testAuftaktEndetZumBeginnDerZweitenSeite() throws {
        let delay = try XCTUnwrap(SwitchCuePlan.auftaktDelay(remaining: 5, auftaktDuration: 2))
        XCTAssertEqual(delay, 3, accuracy: 0.001)
    }

    /// AC-6: Nach dem Fortsetzen zaehlt die Restzeit; genau die Laenge des Auftakts heisst sofort.
    func testAuftaktNachFortsetzenMitRestzeit() throws {
        XCTAssertEqual(try XCTUnwrap(SwitchCuePlan.auftaktDelay(remaining: 3.5, auftaktDuration: 2)), 1.5, accuracy: 0.001)
        XCTAssertEqual(try XCTUnwrap(SwitchCuePlan.auftaktDelay(remaining: 2, auftaktDuration: 2)), 0, accuracy: 0.001)
    }

    /// AC-7: Restzeit kuerzer als der Auftakt: nichts planen.
    func testKeinAuftaktBeiZuKurzerRestzeit() {
        for remaining in [1.99, 1, 0, -0.5] {
            XCTAssertNil(SwitchCuePlan.auftaktDelay(remaining: remaining, auftaktDuration: 2), "Restzeit \(remaining) s")
        }
    }

    /// AC-2: `kurz` ist geladen und kuerzer als die Zeit bis zum Auftakt (keine Ueberlagerung in der Wechselzeit).
    func testKurzIstGeladenUndEndetVorDemAuftakt() throws {
        let player = WorkoutSoundPlayer()
        player.prepare()
        XCTAssertNotNil(player.cachedUrls[.kurz], "kurz fehlt")
        let length = player.duration(of: .kurz), auftakt = player.duration(of: .auftakt)
        XCTAssertGreaterThan(length, 0)
        XCTAssertLessThan(length, try XCTUnwrap(SwitchCuePlan.auftaktDelay(remaining: 5, auftaktDuration: auftakt)))
    }
}
