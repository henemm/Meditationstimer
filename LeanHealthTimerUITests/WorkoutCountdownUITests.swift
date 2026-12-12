//
//  WorkoutCountdownUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED fuer #35 Schnitt 2 (AC-9): Beim Workout-Programm beginnt Uhr, Ringe und Rundenanzeige
//  erst nach dem Countdown.
//  Aufruf: ./Scripts/run-uitests.sh WorkoutCountdownUITests/testWorkoutProgramStartetErstNachCountdown
//
//  Testdaten: "Tabata Classic" (erste Uebung 20 s Arbeit, dann 10 s Pause) mit 20 s Countdown. Laeuft die
//  Uhr (wie heute) schon waehrend des Countdowns, ist die erste Arbeitsphase beim Countdown-Ende
//  vorbei und die Karte steht in der Pause; zeigt sie erst nach dem Countdown bei null, steht sie
//  in der Arbeitsphase (Ringtext `workout.training.workLabel`).
//
//  #234 (D9): ohne erzwungene Sprache; gesucht wird nur ueber Kennungen, Sollwerte sind Ziffern.
//
//  Der Countdown wird per Launch-Argument `-countdownBeforeStart <integer>20</integer>` gesetzt (AppStorage-Schluessel
//  `countdownBeforeStart`, Argument-Domain ueberschreibt den gespeicherten Wert, keine App-Aenderung).
//

import XCTest

final class WorkoutCountdownUITests: XCTestCase {
    var app: XCUIApplication!
    private let presetName = "Tabata Classic"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["enable-testing", "-countdownBeforeStart", "<integer>20</integer>"]
        app.launch()
        app.dismissStartHealthSheetIfAny()
        dismissSystemAlertsIfAny()
    }

    // MARK: - Helfer

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func dismissSystemAlertsIfAny() {
        let hosts: [XCUIApplication] = [
            app!,
            XCUIApplication(bundleIdentifier: "com.apple.HealthPrivacyService"),
            XCUIApplication(bundleIdentifier: "com.apple.springboard"),
        ]
        for _ in 0..<6 {
            var handled = false
            for host in hosts {
                for label in ["OK", "Don’t Allow", "Don't Allow"] {
                    let b = host.buttons[label]
                    if b.waitForExistence(timeout: host === app ? 1 : 0.5), b.isHittable {
                        b.tap()
                        handled = true
                        break
                    }
                }
                if handled { break }
            }
            if !handled { return }
        }
    }

    /// Tabs haben keine Kennung: positionsbasiert (1 = Workout).
    private func openWorkoutTab() {
        let bar = app.tabBars.firstMatch
        XCTAssertTrue(bar.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        app.tabBars.buttons.element(boundBy: 1).tap()
        // Auf einem fabrikneuen Geraet kann das Health-Blatt des App-Starts erst nach der Suche in `setUp` kommen (gemessen: 25 s nach
        // dem Start) und diesen Tipp schlucken: dann ablehnen und genau einmal neu tippen.
        let start = element("workout.programRow.\(presetName).start")
        let deadline = Date().addingTimeInterval(20)
        while Date() < deadline, !start.waitForExistence(timeout: 1) {
            guard app.healthSheetCoversApp else { continue }
            app.dismissHealthSheetIfAny()
            app.tabBars.buttons.element(boundBy: 1).tap()
            return
        }
    }

    private var countdownText: XCUIElement { element("countdown.text") }

    /// #229 Runde 4 (AC-8): gemessene Sekunden je Teil bis zum gefundenen Countdown. Gewertet wird ab dem Beginn des letzten Tipps
    /// (Start samt Health-Abfrage), denn dann laeuft der Countdown los; ab "Start" zaehlt das Bedienen der Health-Blaetter mit.
    private var messungen: [(abStart: TimeInterval, abLetztemTipp: TimeInterval)] = []

    /// Startet das Programm, bedient die Health-Abfrage des Programmstarts (#122, AC-9) und wartet auf den Countdown von 20 s.
    /// Alle Tipps ohne Warten auf das Ende der App-Animationen: Der Countdown animiert ununterbrochen und waere sonst vorbei.
    private func startPreset() {
        let start = element("workout.programRow.\(presetName).start")
        XCTAssertTrue(start.waitForExistence(timeout: 20), "Start-Knopf von \(presetName) fehlt")
        for _ in 0..<10 where !start.isHittable { app.swipeUp() }
        XCTAssertTrue(start.isHittable, "Start-Knopf von \(presetName) nicht antippbar")

        let vorher = Date()
        app.tapWithoutIdleWait(start)
        let letzterTipp = app.handleProgramStartHealthPrompts(until: countdownText) ?? vorher
        XCTAssertTrue(countdownText.waitForExistence(timeout: 10), "Countdown erscheint nicht")
        let messung = (abStart: Date().timeIntervalSince(vorher), abLetztemTipp: Date().timeIntervalSince(letzterTipp))
        messungen.append(messung)
        let zeile = String(format: "MESSUNG Teil %d: Countdown gefunden %.1f s nach Start, %.1f s nach dem letzten Tipp",
                           messungen.count, messung.abStart, messung.abLetztemTipp)
        print(zeile)
        XCTContext.runActivity(named: zeile) { _ in }
    }

    /// Rundenzeile "Runde 1 / N" (Kennung, Ziffern im Text).
    private var roundLabel: XCUIElement { element("workout.training.roundLabel") }

    /// Ringtext der Arbeitsphase (in der Pause nicht vorhanden).
    private var workRingText: XCUIElement { element("workout.training.workLabel") }

    /// Uebungszaehler "Uebung 1 / N" (Kennung, Ziffern im Text).
    private var exerciseLabel: XCUIElement { element("workout.training.exerciseCounter") }

    private func endTrainingIfRunning() {
        let close = element("workout.training.close")
        if close.exists && close.isHittable { close.tap() }
        dismissSystemAlertsIfAny()
    }

    // MARK: - Test

    /// Verhalten (AC-9): Given Programmstart mit Countdown, When der Countdown laeuft, Then ist die
    /// Rundenanzeige der Karte nicht da (Uhr und Ringe existieren noch nicht); When er endet, Then
    /// zeigt die Karte Uebung 1 und Runde 1. Given Abbruch im Countdown, Then schliesst die Karte
    /// ohne Effort-Sheet.
    func testWorkoutProgramStartetErstNachCountdown() throws {
        openWorkoutTab()

        // Teil 1: Abbruch im Countdown schliesst die Karte ohne Abschluss-Sheet.
        startPreset()
        let cancel = element("countdown.cancel")
        XCTAssertTrue(cancel.waitForExistence(timeout: 5), "Abbrechen im Countdown fehlt")
        app.tapWithoutIdleWait(cancel)
        XCTAssertTrue(element("workout.programRow.\(presetName).start").waitForExistence(timeout: 10),
                      "Nach Abbruch muss die Programmliste wieder da sein")
        XCTAssertFalse(countdownText.exists, "Countdown steht nach Abbruch noch")
        XCTAssertEqual(app.sheets.count, 0, "Nach Abbruch im Countdown darf kein Sheet erscheinen")

        // Teil 2: Waehrend des Countdowns keine Rundenanzeige, danach Uebung 1 / Runde 1.
        startPreset()
        XCTAssertFalse(roundLabel.exists && roundLabel.isHittable,
                       "Waehrend des Countdowns darf die Rundenanzeige der Karte nicht sichtbar sein")
        XCTAssertFalse(exerciseLabel.exists && exerciseLabel.isHittable,
                       "Waehrend des Countdowns darf die Uebungsanzeige der Karte nicht sichtbar sein")

        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: countdownText)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 40), .completed, "Countdown endet nicht")

        // Sofort nach dem Countdown: Uebung 1, Runde 1 und die erste Arbeitsphase bei null.
        XCTAssertTrue(roundLabel.waitForExistence(timeout: 3), "Nach dem Countdown fehlt 'Round 1 / N'")
        XCTAssertTrue(roundLabel.label.contains(" 1 / "), "Rundenzeile zeigt nicht Runde 1: \(roundLabel.label)")
        XCTAssertTrue(exerciseLabel.waitForExistence(timeout: 3), "Nach dem Countdown fehlt 'Exercise 1 / N'")
        XCTAssertTrue(exerciseLabel.label.contains(" 1 / "), "Uebungszaehler zeigt nicht Uebung 1: \(exerciseLabel.label)")
        XCTAssertTrue(workRingText.waitForExistence(timeout: 3),
                      "Nach dem Countdown muss die erste Arbeitsphase bei null stehen (Ringtext 'Exercise'); "
                      + "die Uhr lief schon waehrend des Countdowns, die Karte steht in der Pause")

        endTrainingIfRunning()

        // #229 Runde 4 (AC-8): Erst am Ende gewertet, damit ein Lauf beide Teile misst.
        XCTAssertEqual(messungen.count, 2, "Beide Teile muessen gemessen sein")
        for (index, messung) in messungen.enumerated() {
            XCTAssertLessThanOrEqual(messung.abLetztemTipp, 10, "Teil \(index + 1): zu lange vom letzten Tipp des Starts bis zum gefundenen Countdown")
        }
    }
}
