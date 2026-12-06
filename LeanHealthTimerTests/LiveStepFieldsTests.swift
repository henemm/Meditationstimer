//
//  LiveStepFieldsTests.swift
//  LeanHealthTimerTests
//
//  TDD RED fuer #169 (AC-4 bis AC-13): Schritt-Felder fuer Sperrbildschirm und Dynamic Island bei Workout-Programmen.
//  Erwartete API (Abweichung von der Spec: zusaetzlicher Parameter `bundle`, damit DE- und EN-Texte pruefbar sind):
//    LiveStepFields.workout(set:phase:part:round:stepStart:pausedElapsed:paused:bundle:)
//    LiveStepFields.resumedStart(now:elapsed:)
//    LiveActivityController.staleDate(step:isPaused:now:)
//    LiveStep(phase:part:round:)
//

import XCTest
@testable import Lean_Health_Timer

final class LiveStepFieldsTests: XCTestCase {

    private let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    // MARK: - Helfer

    private func languageBundle(_ lang: String) throws -> Bundle {
        let appBundle = Bundle(for: Tracker.self)
        let path = try XCTUnwrap(appBundle.path(forResource: lang, ofType: "lproj"), "\(lang).lproj fehlt im App-Bundle")
        return try XCTUnwrap(Bundle(path: path))
    }

    private func phase(_ name: String, reps: Int? = nil, both: Bool = false) -> WorkoutPhase {
        var p = WorkoutPhase(name: name, workDuration: 30, restDuration: 15, exerciseId: "builtin.planke",
                             hint: nil, reps: reps)
        if both { p.bothSides = true }
        return p
    }

    private func program(_ phases: [WorkoutPhase], rounds: Int = 1) -> WorkoutSet {
        WorkoutSet(id: UUID(uuidString: "11111111-2222-3333-4444-169169169169")!, name: "Test", emoji: "💪",
                   phases: phases, repetitions: rounds, description: nil, claude: nil, modifiedAt: nil)
    }

    private func fields(_ set: WorkoutSet, _ session: WorkoutProgramsView.SessionPhase, part: SidePart = .right,
                        round: Int = 1, start: Date? = nil, elapsed: Int = 0, paused: Bool = false,
                        bundle: Bundle = .main) -> LiveStepFields {
        LiveStepFields.workout(set: set, phase: session, part: part, round: round, stepStart: start ?? t0,
                               pausedElapsed: elapsed, paused: paused, bundle: bundle)
    }

    // MARK: - AC-4

    /// Zeit-Schritt einseitig: farbige Zeile = Name, Art "timed", keine Anzahl, kein Zaehler-Start.
    func testTimedWorkStepHasNameLabel() {
        let f = fields(program([phase("Planke")]), .work(phaseIndex: 0))
        XCTAssertEqual(f.stepKind, "timed")
        XCTAssertEqual(f.stepLabel, "Planke")
        XCTAssertNil(f.stepReps)
        XCTAssertNil(f.stepStartDate)
    }

    // MARK: - AC-5

    /// Beidseitige Zeituebung: Zeile traegt die Seite, DE und EN.
    func testBothSidesStepLabelsContainSide() throws {
        let set = program([phase("Ausfallschritt", both: true)])
        let de = try languageBundle("de"), en = try languageBundle("en")
        let cases: [(SidePart, Bundle, String)] = [
            (.right, de, "Ausfallschritt · Rechts"), (.left, de, "Ausfallschritt · Links"),
            (.right, en, "Ausfallschritt · Right"), (.left, en, "Ausfallschritt · Left"),
        ]
        for (part, bundle, expected) in cases {
            let f = fields(set, .work(phaseIndex: 0), part: part, bundle: bundle)
            XCTAssertEqual(f.stepLabel, expected)
            XCTAssertEqual(f.stepKind, "timed")
        }
    }

    // MARK: - AC-6

    /// Wiederholungs-Schritt: Anzahl und Beginn werden uebergeben, kein eingefrorener Wert.
    func testRepsStepCarriesCountAndStart() {
        let start = t0.addingTimeInterval(-7)
        let f = fields(program([phase("Liegestuetz", reps: 12)]), .work(phaseIndex: 0), start: start)
        XCTAssertEqual(f.stepKind, "reps")
        XCTAssertEqual(f.stepReps, 12)
        XCTAssertEqual(f.stepStartDate, start)
        XCTAssertNil(f.stepElapsed)
        XCTAssertEqual(f.stepLabel, "Liegestuetz")
    }

    // MARK: - AC-7

    /// Beidseitige Wiederholungs-Uebung: Anzahl bleibt, Zeile hat den Seitenzusatz.
    func testBothSidesRepsStepKeepsCountAndSide() throws {
        let set = program([phase("Ausfallschritt", reps: 12, both: true)])
        let de = try languageBundle("de")
        let right = fields(set, .work(phaseIndex: 0), part: .right, bundle: de)
        let left = fields(set, .work(phaseIndex: 0), part: .left, bundle: de)
        XCTAssertEqual(right.stepKind, "reps")
        XCTAssertEqual(left.stepKind, "reps")
        XCTAssertEqual(right.stepReps, 12)
        XCTAssertEqual(left.stepReps, 12)
        XCTAssertEqual(right.stepLabel, "Ausfallschritt · Rechts")
        XCTAssertEqual(left.stepLabel, "Ausfallschritt · Links")
    }

    // MARK: - AC-8

    /// Wechsel-Fenster (Zeit und Wiederholungen): Art "switch", Zeile "⇄ Seite wechseln", keine Anzahl.
    func testSwitchWindowHasSwitchKindAndLabel() throws {
        let de = try languageBundle("de"), en = try languageBundle("en")
        for reps in [nil, 12] as [Int?] {
            let set = program([phase("Ausfallschritt", reps: reps, both: true)])
            let fd = fields(set, .work(phaseIndex: 0), part: .switching, bundle: de)
            let fe = fields(set, .work(phaseIndex: 0), part: .switching, bundle: en)
            XCTAssertEqual(fd.stepKind, "switch")
            XCTAssertEqual(fd.stepLabel, "⇄ Seite wechseln")
            XCTAssertEqual(fe.stepLabel, "⇄ Switch sides")
            for f in [fd, fe] {
                XCTAssertNil(f.stepReps)
                XCTAssertNil(f.stepStartDate)
            }
        }
    }

    // MARK: - AC-9

    /// Pause friert die Sekunden ein; nach Weiter wird der Start auf Jetzt - 42 s gesetzt.
    func testPausedRepsStepFreezesElapsedAndResumeRebasesStart() {
        let set = program([phase("Liegestuetz", reps: 12)])
        let paused = fields(set, .work(phaseIndex: 0), elapsed: 42, paused: true)
        XCTAssertEqual(paused.stepElapsed, 42)
        XCTAssertNil(paused.stepStartDate)

        let now = t0.addingTimeInterval(500)
        let rebased = LiveStepFields.resumedStart(now: now, elapsed: 42)
        XCTAssertEqual(rebased, now.addingTimeInterval(-42))
        let resumed = fields(set, .work(phaseIndex: 0), start: rebased, paused: false)
        XCTAssertEqual(resumed.stepStartDate, now.addingTimeInterval(-42))
        XCTAssertNil(resumed.stepElapsed)
    }

    // MARK: - AC-10

    /// Erholung: heutige Darstellung, keine farbige Zeile, keine Art.
    func testRestStepHasNoStepLabel() {
        let f = fields(program([phase("Planke")]), .rest(phaseIndex: 0))
        XCTAssertNil(f.stepKind)
        XCTAssertNil(f.stepLabel)
    }

    // MARK: - AC-11

    /// totalOpen: Programm-Restzeit entfaellt, solange noch ein Wiederholungs-Arbeitsschritt offen ist.
    func testTotalOpenFollowsRemainingRepsSteps() {
        let timed = phase("Zeit"), reps = phase("Wdh", reps: 12), bothReps = phase("Seiten", reps: 12, both: true)
        typealias Row = (String, WorkoutSet, WorkoutProgramsView.SessionPhase, SidePart, Int, Bool)
        let rows: [Row] = [
            ("a nur Zeit", program([timed, timed]), .work(phaseIndex: 0), .right, 1, false),
            ("b Reps ist aktuell", program([timed, reps]), .work(phaseIndex: 1), .right, 1, true),
            ("c Reps kommt spaeter", program([timed, reps]), .work(phaseIndex: 0), .right, 1, true),
            ("d Reps nur davor, letzte Runde", program([reps, timed], rounds: 2), .work(phaseIndex: 1), .right, 2, false),
            ("e Reps davor, Runde < Gesamt", program([reps, timed], rounds: 2), .work(phaseIndex: 1), .right, 1, true),
            ("f1 beidseitig Reps im Wechsel", program([bothReps]), .work(phaseIndex: 0), .switching, 1, true),
            ("f2 beidseitig Reps links", program([bothReps]), .work(phaseIndex: 0), .left, 1, true),
            ("g Erholung nach letzter Reps", program([reps]), .rest(phaseIndex: 0), .right, 1, false),
        ]
        for (name, set, session, part, round, expected) in rows {
            let f = fields(set, session, part: part, round: round)
            XCTAssertEqual(f.totalOpen ?? false, expected, "Fall \(name)")
        }
    }

    // MARK: - AC-12

    /// staleDate: nil bei offenen (reps) oder pausierten Schritten, sonst jetzt + 15 s.
    func testStaleDateIsNilForOpenOrPausedSteps() {
        func step(_ kind: String?) -> LiveStepFields {
            var f = LiveStepFields.none
            f.stepKind = kind
            return f
        }
        XCTAssertNil(LiveActivityController.staleDate(step: step("reps"), isPaused: false, now: t0))
        XCTAssertNil(LiveActivityController.staleDate(step: step("timed"), isPaused: true, now: t0))
        XCTAssertNil(LiveActivityController.staleDate(step: step(nil), isPaused: true, now: t0))
        for kind in ["timed", "switch", nil] as [String?] {
            XCTAssertEqual(LiveActivityController.staleDate(step: step(kind), isPaused: false, now: t0),
                           t0.addingTimeInterval(15), "Art \(kind ?? "nil")")
        }
        XCTAssertEqual(LiveStepFields.none, LiveStepFields.none)
    }

    // MARK: - #202 AC-2

    /// Halten bis Tippen (Atem, #202): kein Ablaufdatum, sonst graut iOS die Anzeige nach 15 s aus.
    func testStaleDateNilBeiHold() {
        var f = LiveStepFields.none
        f.stepKind = "hold"
        f.stepStartDate = t0
        f.totalOpen = true
        XCTAssertNil(LiveActivityController.staleDate(step: f, isPaused: false, now: t0))
        XCTAssertNil(LiveActivityController.staleDate(step: f, isPaused: true, now: t0))
    }

    // MARK: - AC-13

    /// Rundenwechsel loest ein Update aus: gleiche Phase und Seite, andere Runde = ungleich.
    func testLiveStepDiffersByRound() {
        let a = LiveStep(phase: .work(phaseIndex: 0), part: .right, round: 1)
        let b = LiveStep(phase: .work(phaseIndex: 0), part: .right, round: 2)
        XCTAssertNotEqual(a, b)
        XCTAssertEqual(a, LiveStep(phase: .work(phaseIndex: 0), part: .right, round: 1))
    }
}
