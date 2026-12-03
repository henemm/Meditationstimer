//
//  WorkoutRepsFinishGateTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #165 (AC-7, AC-8): Fehltipp-Sperre fuer "Fertig" und Entscheidungshelfer des Abspielers.
//  Spec: DOCS/specs/features/feature-165-wiederholungen.md
//  Typnamen: `RepsFinishGate` laut Spec; `RepsStepTiming` ist Vorschlag des QA-Writers (Spec nennt nur "Entscheidungshelfer").
//

import XCTest
@testable import Lean_Health_Timer

final class WorkoutRepsFinishGateTests: XCTestCase {

    /// AC-7: "Fertig" ist erst ab 1,0 s und nur ohne Pause erlaubt.
    func testFinishGateRespectsOneSecondAndPause() {
        for elapsed in [0.0, 0.99] {
            XCTAssertFalse(RepsFinishGate.isAllowed(stepElapsed: elapsed, isPaused: false), "\(elapsed) s")
        }
        for elapsed in [1.0, 5.0] {
            XCTAssertTrue(RepsFinishGate.isAllowed(stepElapsed: elapsed, isPaused: false), "\(elapsed) s")
        }
        for elapsed in [0.0, 0.99, 1.0, 5.0] {
            XCTAssertFalse(RepsFinishGate.isAllowed(stepElapsed: elapsed, isPaused: true), "pausiert \(elapsed) s")
        }
    }

    /// AC-8: Ein Wiederholungs-Arbeitsschritt endet nie von selbst und piept nie.
    func testRepsWorkStepNeverAutoEndsOrBeeps() {
        for elapsed in [0.0, 3.0, 60.0, 3600.0] {
            let t = RepsStepTiming(isRepsWork: true, stepSeconds: 0)
            XCTAssertFalse(t.countdownBeepDue(elapsed: elapsed), "Ton bei \(elapsed) s")
            XCTAssertFalse(t.isFinished(elapsed: elapsed), "Ende bei \(elapsed) s")
        }
    }

    /// AC-8: Die Erholung derselben Phase bleibt zeitbasiert (Ton bei <= 3 s Rest, Ende ab 15 s).
    func testRestStepOfRepsPhaseStaysTimed() {
        let t = RepsStepTiming(isRepsWork: false, stepSeconds: 15)
        XCTAssertFalse(t.countdownBeepDue(elapsed: 0))
        XCTAssertTrue(t.countdownBeepDue(elapsed: 12))
        XCTAssertFalse(t.isFinished(elapsed: 14.9))
        XCTAssertTrue(t.isFinished(elapsed: 15))
        XCTAssertTrue(t.isFinished(elapsed: 20))
    }
}
