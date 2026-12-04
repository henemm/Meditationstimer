//
//  IntervalBellsTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #167: Intervallglocken, reine Logik. Spec: DOCS/specs/features/feature-167-intervallglocken.md (AC-1, AC-2, AC-9).
//

import XCTest
@testable import Lean_Health_Timer

final class IntervalBellsTests: XCTestCase {

    private let offsets = [300, 600, 900]

    // MARK: - AC-1 Zeitpunkte

    /// Verhalten: 20 Min, alle 5 Min -> 5, 10, 15 Min; 20 Min selbst faellt weg (Ende klingt nicht doppelt).
    func testOffsetsStrictlyBeforeDuration() {
        XCTAssertEqual(IntervalBells.offsets(durationSeconds: 1200, everySeconds: 300), [300, 600, 900])
    }

    /// Verhalten: 10 Min, jede Minute -> neun Glocken (60 ... 540).
    func testOffsetsEveryMinuteTenMinutes() {
        XCTAssertEqual(IntervalBells.offsets(durationSeconds: 600, everySeconds: 60), Array(stride(from: 60, through: 540, by: 60)))
    }

    /// Verhalten: Abstand groesser oder gleich der Dauer -> keine Glocke.
    func testOffsetsEmptyWhenIntervalAtLeastDuration() {
        XCTAssertEqual(IntervalBells.offsets(durationSeconds: 1200, everySeconds: 1800), [])
        XCTAssertEqual(IntervalBells.offsets(durationSeconds: 1200, everySeconds: 1200), [])
    }

    /// Verhalten: Aus (0) und unsinnige Abstaende -> keine Glocke.
    func testOffsetsEmptyWhenOff() {
        XCTAssertEqual(IntervalBells.offsets(durationSeconds: 1200, everySeconds: 0), [])
        XCTAssertEqual(IntervalBells.offsets(durationSeconds: 1200, everySeconds: -60), [])
    }

    // MARK: - AC-2 Nicht nachholen

    /// Verhalten: Kurz nach dem Zeitpunkt klingt die Glocke genau einmal.
    func testBellDueIsPlayedOnce() {
        let first = IntervalBells.bellToPlay(elapsed: 301, offsets: offsets, lastIndex: nil)
        XCTAssertEqual(first.play, 0)
        XCTAssertEqual(first.lastIndex, 0)
        let again = IntervalBells.bellToPlay(elapsed: 302, offsets: offsets, lastIndex: first.lastIndex)
        XCTAssertNil(again.play)
        XCTAssertEqual(again.lastIndex, 0)
    }

    /// Verhalten: Zwei versaeumte Glocken klingen nicht im Pulk; nur die juengste, danach Ruhe.
    func testMissedBellsAreNotCaughtUpInBulk() {
        let r = IntervalBells.bellToPlay(elapsed: 902, offsets: offsets, lastIndex: nil)
        XCTAssertEqual(r.play, 2)
        XCTAssertEqual(r.lastIndex, 2)
        let next = IntervalBells.bellToPlay(elapsed: 903, offsets: offsets, lastIndex: 2)
        XCTAssertNil(next.play)
        XCTAssertEqual(next.lastIndex, 2)
    }

    /// Verhalten: Eine Glocke, die mehr als 3 s zurueckliegt, wird verworfen; der Zaehler ueberspringt sie.
    func testStaleBellIsDiscarded() {
        let r = IntervalBells.bellToPlay(elapsed: 310, offsets: offsets, lastIndex: nil)
        XCTAssertNil(r.play)
        XCTAssertEqual(r.lastIndex, 0)
    }

    /// Verhalten: Vor dem ersten Zeitpunkt passiert nichts.
    func testNothingBeforeFirstOffset() {
        let r = IntervalBells.bellToPlay(elapsed: 299, offsets: offsets, lastIndex: nil)
        XCTAssertNil(r.play)
        XCTAssertNil(r.lastIndex)
    }

    // MARK: - AC-9 Kein Doppelklang

    /// Verhalten: Im selben Durchlauf wie ein Phasen-/Start-/End-Gong wird keine Glocke geprueft.
    func testNoBellInSameTickAsPhaseGong() {
        XCTAssertFalse(IntervalBells.shouldCheckBell(inPhase1: true, gongPlayedThisPass: true))
        XCTAssertTrue(IntervalBells.shouldCheckBell(inPhase1: true, gongPlayedThisPass: false))
    }

    /// Verhalten: Ausserhalb der Phase "Dauer" (Ausklang, Leerlauf) gibt es keine Glocke.
    func testNoBellOutsidePhase1() {
        XCTAssertFalse(IntervalBells.shouldCheckBell(inPhase1: false, gongPlayedThisPass: false))
        XCTAssertFalse(IntervalBells.shouldCheckBell(inPhase1: false, gongPlayedThisPass: true))
    }
}
