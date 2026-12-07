//
//  MeditationZeitTextTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #235 (S12 Wirkungsnachweis, Schnitt 3, AC-S3-7, Issue-AC-9).
//  Spec: DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md.
//
//  Die Zeit-Texte der Live Activity (gross/klein) werden eine reine Funktion in MeditationActivityAttributes.swift,
//  die App und Widget teilen. Erwartet ist das HEUTIGE Verhalten des Widgets
//  (MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift: timeString, StepElapsedText,
//  WorkoutStepContent.big/small/countdown), 1:1 abgebildet:
//   gross: reps -> "N×"; hold -> hochzaehlend ab stepStartDate (pausiert oder ohne Start: fester Text "m:ss" aus
//          stepElapsed, "%d:%02d"); sonst Countdown bis phaseEndDate ?? endDate (pausiert: fester Text "%02d:%02d" der
//          Restzeit bis dahin, nie negativ).
//   klein: reps -> wie hold oben (Zeit seit Schrittbeginn); totalOpen == true -> keine Zeile; sonst Countdown bis
//          endDate (pausiert: fester Text).
//
//  Neue API (baut der Developer):
//   extension MeditationAttributes {
//       enum TimeLine: Equatable { case countdown(until: Date), countUp(since: Date), text(String) }
//       static func timeString(_ seconds: Int) -> String   // "%02d:%02d"
//   }
//   extension MeditationAttributes.ContentState {
//       func bigLine(now: Date) -> MeditationAttributes.TimeLine
//       func smallLine(now: Date) -> MeditationAttributes.TimeLine?
//   }
//

import XCTest
import Foundation
@testable import Lean_Health_Timer

#if canImport(ActivityKit)
import ActivityKit

final class MeditationZeitTextTests: XCTestCase {

    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func state(kind: String?, endIn: TimeInterval = 600, phaseEndIn: TimeInterval? = nil,
                       paused: Bool = false, reps: Int? = nil, startedAgo: TimeInterval? = nil,
                       elapsed: Int? = nil, totalOpen: Bool? = nil) -> MeditationAttributes.ContentState {
        var s = MeditationAttributes.ContentState(endDate: now.addingTimeInterval(endIn), phase: 1, ownerId: "AtemTab",
                                                  isPaused: paused,
                                                  phaseEndDate: phaseEndIn.map { now.addingTimeInterval($0) })
        s.stepKind = kind
        s.stepReps = reps
        s.stepStartDate = startedAgo.map { now.addingTimeInterval(-$0) }
        s.stepElapsed = elapsed
        s.totalOpen = totalOpen
        s.stepLabel = "Abschnitt 1"
        return s
    }

    /// Verhalten: Zaehlender Atem-Schritt zeigt gross den Countdown bis Abschnittsende, klein bis Sitzungsende;
    /// ohne Abschnittsende gilt gross das Sitzungsende.
    func testGrossKleinJeZustand() {
        let timed = state(kind: "timed", endIn: 600, phaseEndIn: 90, totalOpen: false)
        XCTAssertEqual(timed.bigLine(now: now), .countdown(until: now.addingTimeInterval(90)))
        XCTAssertEqual(timed.smallLine(now: now), .countdown(until: now.addingTimeInterval(600)))

        let ohnePhase = state(kind: "timed", endIn: 300, phaseEndIn: nil)
        XCTAssertEqual(ohnePhase.bigLine(now: now), .countdown(until: now.addingTimeInterval(300)))
        XCTAssertEqual(ohnePhase.smallLine(now: now), .countdown(until: now.addingTimeInterval(300)))

        let stille = state(kind: "timed", endIn: 1620, phaseEndIn: 1500)
        XCTAssertEqual(stille.bigLine(now: now), .countdown(until: now.addingTimeInterval(1500)))
        XCTAssertEqual(stille.smallLine(now: now), .countdown(until: now.addingTimeInterval(1620)))
    }

    /// Verhalten: Halten bis Tippen zaehlt gross ab Schrittbeginn hoch; klein steht nichts (Sitzungszeit offen).
    func testHaltenZaehltHoch() {
        let hold = state(kind: "hold", phaseEndIn: 0, startedAgo: 12, totalOpen: true)
        XCTAssertEqual(hold.bigLine(now: now), .countUp(since: now.addingTimeInterval(-12)))
        XCTAssertNil(hold.smallLine(now: now))

        let ohneStart = state(kind: "hold", startedAgo: nil, elapsed: 7, totalOpen: true)
        XCTAssertEqual(ohneStart.bigLine(now: now), .text("0:07"), "ohne Startzeit fester Text aus stepElapsed")
    }

    /// Verhalten: Pausiert stehen feste Texte: Countdown als "mm:ss" der Restzeit, Halten als "m:ss" der gehaltenen Zeit.
    func testPausiertFesterText() {
        let timed = state(kind: "timed", endIn: 605, phaseEndIn: 75, paused: true, totalOpen: false)
        XCTAssertEqual(timed.bigLine(now: now), .text("01:15"))
        XCTAssertEqual(timed.smallLine(now: now), .text("10:05"))

        let vorbei = state(kind: "timed", endIn: -30, phaseEndIn: -5, paused: true)
        XCTAssertEqual(vorbei.bigLine(now: now), .text("00:00"), "abgelaufene Zeit nie negativ")
        XCTAssertEqual(vorbei.smallLine(now: now), .text("00:00"))

        let hold = state(kind: "hold", paused: true, startedAgo: 200, elapsed: 125, totalOpen: true)
        XCTAssertEqual(hold.bigLine(now: now), .text("2:05"), "Halten pausiert: m:ss aus stepElapsed")

        let holdOhneWert = state(kind: "hold", paused: true, startedAgo: 10, elapsed: nil, totalOpen: true)
        XCTAssertEqual(holdOhneWert.bigLine(now: now), .text("0:00"))
    }

    /// Verhalten: Solange noch ein Halten bis Tippen folgt (totalOpen), gibt es keine kleine Zeile.
    func testTotalOpenKeineKleineZeile() {
        let offen = state(kind: "timed", endIn: 600, phaseEndIn: 90, totalOpen: true)
        XCTAssertNil(offen.smallLine(now: now))
        XCTAssertEqual(offen.bigLine(now: now), .countdown(until: now.addingTimeInterval(90)))

        let offenPausiert = state(kind: "timed", endIn: 600, phaseEndIn: 90, paused: true, totalOpen: true)
        XCTAssertNil(offenPausiert.smallLine(now: now))

        let nichtOffen = state(kind: "timed", endIn: 600, phaseEndIn: 90, totalOpen: nil)
        XCTAssertEqual(nichtOffen.smallLine(now: now), .countdown(until: now.addingTimeInterval(600)),
                       "totalOpen fehlt = Sitzungszeit sichtbar")
    }

    /// Verhalten: Das Zeitformat ist "mm:ss" (zweistellig), gleich in deutscher und englischer Umgebung.
    func testZeitFormatDeutschUndEnglisch() {
        XCTAssertEqual(MeditationAttributes.timeString(0), "00:00")
        XCTAssertEqual(MeditationAttributes.timeString(75), "01:15")
        XCTAssertEqual(MeditationAttributes.timeString(605), "10:05")
        XCTAssertEqual(MeditationAttributes.timeString(3600), "60:00")
        for id in ["de_DE", "en_US"] {
            let expected = String(format: "%02d:%02d", locale: Locale(identifier: id), 12, 34)
            XCTAssertEqual(MeditationAttributes.timeString(754), expected, "Format in \(id)")
        }
    }

    /// Verhalten: Die Workout-Zweige bleiben wie heute: Wiederholungen gross "N×", klein Zeit seit Schrittbeginn;
    /// Wechsel und Zeitschritt als Countdown.
    func testWorkoutZweigeUnveraendert() {
        let reps = state(kind: "reps", endIn: 900, reps: 12, startedAgo: 20)
        XCTAssertEqual(reps.bigLine(now: now), .text("12×"))
        XCTAssertEqual(reps.smallLine(now: now), .countUp(since: now.addingTimeInterval(-20)))

        let repsPausiert = state(kind: "reps", endIn: 900, paused: true, reps: 8, startedAgo: 20, elapsed: 65)
        XCTAssertEqual(repsPausiert.bigLine(now: now), .text("8×"))
        XCTAssertEqual(repsPausiert.smallLine(now: now), .text("1:05"))

        let repsOhneZahl = state(kind: "reps", startedAgo: 1)
        XCTAssertEqual(repsOhneZahl.bigLine(now: now), .text("0×"))

        let work = state(kind: "timed", endIn: 900, phaseEndIn: 30)
        XCTAssertEqual(work.bigLine(now: now), .countdown(until: now.addingTimeInterval(30)))
        XCTAssertEqual(work.smallLine(now: now), .countdown(until: now.addingTimeInterval(900)))

        let wechsel = state(kind: "switch", endIn: 900, phaseEndIn: 5)
        XCTAssertEqual(wechsel.bigLine(now: now), .countdown(until: now.addingTimeInterval(5)))

        let erholungVorReps = state(kind: "timed", endIn: 900, phaseEndIn: 15, totalOpen: true)
        XCTAssertNil(erholungVorReps.smallLine(now: now))
    }
}
#endif
