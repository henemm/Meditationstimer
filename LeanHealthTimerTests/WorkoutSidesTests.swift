//
//  WorkoutSidesTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #166 (AC-9 bis AC-13): reine Entscheidungshelfer des Seitenablaufs "Beide Seiten".
//  Spec: DOCS/specs/features/feature-166-seitenwechsel.md
//  Typnamen der Helfer sind Vorschlag des QA-Writers: DOCS/artifacts/feat-166-seitenwechsel/red-schnittstellen.md
//

import XCTest
@testable import Lean_Health_Timer

final class WorkoutSidesTests: XCTestCase {

    private func timed(both: Bool) -> WorkoutPhase {
        var p = WorkoutPhase(name: "Seitstuetz", workDuration: 30, restDuration: 15)
        p.bothSides = both ? true : nil
        return p
    }

    private func repsPhase(both: Bool) -> WorkoutPhase {
        var p = WorkoutPhase(name: "Ausfallschritt", workDuration: 30, restDuration: 15, reps: 12)
        p.bothSides = both ? true : nil
        return p
    }

    private func langBundle(_ code: String) throws -> Bundle {
        let app = Bundle(for: Tracker.self)
        let path = try XCTUnwrap(app.path(forResource: code, ofType: "lproj"), "Sprach-Bundle \(code) fehlt")
        return try XCTUnwrap(Bundle(path: path))
    }

    /// AC-9: rechts -> Wechsel -> links -> Uebung fertig.
    func testBothSidesSequenceRightSwitchLeftDone() {
        XCTAssertEqual(SideSequence.afterEnd(of: .right, bothSides: true), .advance(to: .switching))
        XCTAssertEqual(SideSequence.afterEnd(of: .switching, bothSides: true), .advance(to: .left))
        XCTAssertEqual(SideSequence.afterEnd(of: .left, bothSides: true), .exerciseDone)
    }

    /// AC-9: Einseitige Uebung meldet nach .right sofort "fertig".
    func testOneSidedSkipsSideLogic() {
        XCTAssertEqual(SideSequence.afterEnd(of: .right, bothSides: false), .exerciseDone)
    }

    /// AC-10: Wechselzeit = 5 s, zeitbasiert, endet ab 5 s, nie ein Ton.
    func testSwitchStepFiveSecondsNoBeep() {
        let t = SideStepTiming(phase: repsPhase(both: true), part: .switching)
        XCTAssertEqual(t.stepSeconds, 5)
        XCTAssertTrue(t.isTimeBased)
        XCTAssertFalse(t.isFinished(elapsed: 4.9))
        XCTAssertTrue(t.isFinished(elapsed: 5))
        for elapsed in [0.0, 1.0, 2.0, 2.5, 3.0, 4.0, 4.9] {
            XCTAssertFalse(t.countdownBeepDue(elapsed: elapsed), "Ton bei \(elapsed) s in der Wechselzeit")
        }
    }

    /// #341 AC-2, AC-4: Zeituebung mit zwei Seiten: Ton nur auf der zweiten Seite bei <= 3 s Rest, nie auf der ersten.
    func testCountdownBeepOnlyOnSecondSide() {
        for part in [SidePart.right, .left] {
            let t = SideStepTiming(phase: timed(both: true), part: part)
            XCTAssertEqual(t.stepSeconds, 30)
            XCTAssertTrue(t.isTimeBased)
            XCTAssertFalse(t.countdownBeepDue(elapsed: 0))
            XCTAssertFalse(t.countdownBeepDue(elapsed: 26.9))
            for elapsed in [27.0, 28.0, 29.9] {
                XCTAssertEqual(t.countdownBeepDue(elapsed: elapsed), part == .left, "\(part) bei \(elapsed) s")
            }
            XCTAssertFalse(t.isFinished(elapsed: 29.9))
            XCTAssertTrue(t.isFinished(elapsed: 30))
        }
    }

    /// #341 AC-9: Einseitige Zeituebung behaelt den Ton am Ende.
    func testOneSidedKeepsCountdownBeep() {
        let t = SideStepTiming(phase: timed(both: false), part: .right)
        XCTAssertFalse(t.countdownBeepDue(elapsed: 26.9))
        XCTAssertTrue(t.countdownBeepDue(elapsed: 28))
    }

    /// #341 AC-5: Wiederholungen mit zwei Seiten: nie ein Countdown-Ton.
    func testRepsBothSidesNeverBeep() {
        for part in [SidePart.right, .switching, .left] {
            let t = SideStepTiming(phase: repsPhase(both: true), part: part)
            for elapsed in [0.0, 2.5, 28, 29.9, 60] { XCTAssertFalse(t.countdownBeepDue(elapsed: elapsed), "\(part) \(elapsed) s") }
        }
    }

    /// AC-11: "Fertig" je Seite ab 1,0 s, nie pausiert, nie in der Wechselzeit, nie bei Zeituebung.
    func testFinishGateAppliesPerSideAndBlocksSwitch() {
        let reps = repsPhase(both: true)
        for part in [SidePart.right, .left] {
            XCTAssertFalse(SideFinishGate.isAllowed(phase: reps, part: part, stepElapsed: 0.99, isPaused: false), "\(part) 0,99 s")
            XCTAssertTrue(SideFinishGate.isAllowed(phase: reps, part: part, stepElapsed: 1.0, isPaused: false), "\(part) 1,0 s")
            XCTAssertFalse(SideFinishGate.isAllowed(phase: reps, part: part, stepElapsed: 5, isPaused: true), "\(part) pausiert")
        }
        for elapsed in [0.0, 1.0, 3.0, 60.0] {
            XCTAssertFalse(SideFinishGate.isAllowed(phase: reps, part: .switching, stepElapsed: elapsed, isPaused: false),
                           "Wechselzeit \(elapsed) s")
        }
        XCTAssertFalse(SideFinishGate.isAllowed(phase: timed(both: true), part: .right, stepElapsed: 5, isPaused: false),
                       "Zeituebung hat kein Fertig")
    }

    /// AC-12: Ansage "Seite wechseln"/"Switch sides" nur bei eingeschalteter Einstellung.
    func testSwitchSidesAnnouncementFollowsSetting() throws {
        let de = try langBundle("de")
        let en = try langBundle("en")
        XCTAssertEqual(WorkoutAnnouncement.switchSidesAnnouncement(speakExerciseNames: true, bundle: de), "Seite wechseln")
        XCTAssertEqual(WorkoutAnnouncement.switchSidesAnnouncement(speakExerciseNames: true, bundle: en), "Switch sides")
        XCTAssertNil(WorkoutAnnouncement.switchSidesAnnouncement(speakExerciseNames: false, bundle: de))
        XCTAssertNil(WorkoutAnnouncement.switchSidesAnnouncement(speakExerciseNames: false, bundle: en))
    }

    /// AC-13: Phasenende der Live Activity je Seite bzw. Wechsel; bei Wdh.-Arbeit nil, in der Wechselzeit gesetzt.
    func testPhaseEndDatePerSideAndSwitch() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let timedSet = WorkoutSet(id: UUID(), name: "T", emoji: "💪", phases: [timed(both: true)],
                                  repetitions: 1, description: nil, claude: nil, modifiedAt: nil)
        let work = WorkoutProgramsView.SessionPhase.work(phaseIndex: 0)
        XCTAssertEqual(work.endDate(in: timedSet, part: .right, from: now, remaining: 30), now.addingTimeInterval(30))
        XCTAssertEqual(work.endDate(in: timedSet, part: .switching, from: now, remaining: 5), now.addingTimeInterval(5))
        XCTAssertEqual(work.endDate(in: timedSet, part: .left, from: now, remaining: 12), now.addingTimeInterval(12))

        let repsSet = WorkoutSet(id: UUID(), name: "R", emoji: "💪", phases: [repsPhase(both: true)],
                                 repetitions: 1, description: nil, claude: nil, modifiedAt: nil)
        XCTAssertNil(work.endDate(in: repsSet, part: .right, from: now, remaining: 0))
        XCTAssertNil(work.endDate(in: repsSet, part: .left, from: now, remaining: 0))
        XCTAssertEqual(work.endDate(in: repsSet, part: .switching, from: now, remaining: 5), now.addingTimeInterval(5))
    }
}
