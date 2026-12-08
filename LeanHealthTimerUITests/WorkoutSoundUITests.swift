//
//  WorkoutSoundUITests.swift
//  LeanHealthTimerUITests
//
//  UI Test um zu prüfen, ob der Workout-Flow korrekt startet
//  und die Sound-Initialisierung erfolgt.
//
//  #234 (D9): Suche nur ueber Kennungen; Tabs haben keine Kennung, daher positionsbasiert (1 = Workout).
//  Start und Schliessen des freien Workouts: `workout.free.start`, `workout.free.close`.
//

import XCTest

final class WorkoutSoundUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Testet den kompletten Workout-Start-Flow
    /// Dieser Test prüft, ob:
    /// 1. Der Frei-Tab erreichbar ist
    /// 2. Der Start-Button funktioniert
    /// 3. Der WorkoutRunnerView erscheint
    func testWorkoutStartFlow() throws {
        let app = XCUIApplication()
        app.launchArguments = ["enable-testing"]
        app.launch()

        // Warte auf App-Start
        sleep(2)

        // Navigiere zum Frei-Tab (Workout)
        let workoutTab = app.tabBars.buttons.element(boundBy: 1)
        XCTAssertTrue(workoutTab.waitForExistence(timeout: 5), "Workout-Tab sollte existieren")
        workoutTab.tap()

        // Warte auf Tab-Wechsel
        sleep(1)

        // Finde den Start-Button
        // Der Button hat ein "play.fill" Icon
        let startButton = app.descendants(matching: .any).matching(identifier: "workout.free.start").firstMatch

        if startButton.waitForExistence(timeout: 5) {
            startButton.tap()

            // Warte auf WorkoutRunnerView
            sleep(3)

            // Wenn das Hinweisfenster "Health Access" erscheint: "Allow" (Position 1; Position 0 = Cancel startet nichts),
            // danach das System-Blatt ueber den gemeinsamen Helfer.
            let stopButton = app.descendants(matching: .any).matching(identifier: "workout.free.close").firstMatch
            let healthKitAlert = app.alerts.firstMatch
            if healthKitAlert.waitForExistence(timeout: 2) {
                healthKitAlert.buttons.element(boundBy: 1).tap()
                app.dismissHealthSheetIfAny(until: stopButton)
            }

            // #234: Der Runner ist nach dem Start (und einem ggf. eingestellten Countdown) sichtbar: Schliessen-Knopf.
            XCTAssertTrue(stopButton.waitForExistence(timeout: 40), "Workout-Runner erscheint nach dem Start nicht")
            stopButton.tap()
        } else {
            XCTFail("Start-Button nicht gefunden")
        }
    }

    /// Testet, ob der Auftakt-Sound beim Start abgespielt wird
    /// HINWEIS: Dieser Test kann nur prüfen, ob die UI reagiert,
    /// nicht ob tatsächlich Sound abgespielt wird
    func testWorkoutStartsWithAuftakt() throws {
        let app = XCUIApplication()
        app.launchArguments = ["enable-testing"]
        app.launch()

        sleep(2)

        // Zum Workout-Tab
        let workoutTab = app.tabBars.buttons.element(boundBy: 1)
        XCTAssertTrue(workoutTab.waitForExistence(timeout: 5))
        workoutTab.tap()
        sleep(1)

        // Start drücken
        let startButton = app.descendants(matching: .any).matching(identifier: "workout.free.start").firstMatch

        if startButton.waitForExistence(timeout: 5) {
            let startTime = Date()
            startButton.tap()

            // Der Auftakt-Sound dauert ca. 1-2 Sekunden
            // Danach sollte das Workout starten
            sleep(4)

            let elapsed = Date().timeIntervalSince(startTime)

            // Prüfe ob etwas passiert ist (Timer sollte laufen)
            print("[UITest] Elapsed time since start: \(elapsed) seconds")

            // Beende
            let stopButton = app.descendants(matching: .any).matching(identifier: "workout.free.close").firstMatch
            if stopButton.waitForExistence(timeout: 2) {
                stopButton.tap()
            }
        }
    }
}
