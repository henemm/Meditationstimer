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

    /// Verhalten (#247 AC-5, Befund aus #234: der Test pruefte nichts): Given der Workout-Tab, When "Start" getippt wird,
    /// Then erscheint der Runner (Schliessen-Knopf). Fehlt der Startknopf oder erscheint der Runner nicht, ist der Test rot.
    /// Ob der Auftakt hoerbar spielt, prueft kein UI-Test (Klang), nur dass der Start nach dem Auftakt weiterlaeuft.
    func testWorkoutStartsWithAuftakt() throws {
        let app = XCUIApplication()
        app.launchArguments = ["enable-testing"]
        app.launch()

        let workoutTab = app.tabBars.buttons.element(boundBy: 1)
        XCTAssertTrue(workoutTab.waitForExistence(timeout: 30), "Workout-Tab fehlt")
        workoutTab.tap()

        let startButton = app.descendants(matching: .any).matching(identifier: "workout.free.start").firstMatch
        XCTAssertTrue(startButton.waitForExistence(timeout: 15), "Startknopf workout.free.start fehlt")
        startButton.tap()

        let stopButton = app.descendants(matching: .any).matching(identifier: "workout.free.close").firstMatch
        let healthKitAlert = app.alerts.firstMatch
        if healthKitAlert.waitForExistence(timeout: 3) {
            healthKitAlert.buttons.element(boundBy: 1).tap()
        }
        app.dismissHealthSheetIfAny(until: stopButton)
        XCTAssertTrue(stopButton.waitForExistence(timeout: 40), "Runner erscheint nach Start und Auftakt nicht")
        stopButton.tap()
    }
}
