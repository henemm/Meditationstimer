//
//  WorkoutAufraeumenUITests.swift
//  LeanHealthTimerUITests
//
//  #36: Die Workout-Sitzung raeumt auf (Bildschirmsperre wieder frei), wenn der Startvorlauf abgebrochen wird
//  und wenn waehrend des Trainings der Reiter gewechselt wird. Beobachtet ueber `workout.idleTimer`
//  (Wert `on` = App haelt den Bildschirm wach, `off` = Sperre normal). Suche nur ueber Kennungen.
//  Aufruf: ./Scripts/run-uitests.sh WorkoutAufraeumenUITests/
//

import XCTest

final class WorkoutAufraeumenUITests: XCTestCase {
    private var app: XCUIApplication!
    private let presetName = "Tabata Classic"

    private func launch(countdown: Int, tabSwitch: Bool = false) {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["enable-testing", "-countdownBeforeStart", "<integer>\(countdown)</integer>"]
        if tabSwitch { app.launchArguments.append("uitest-tab-switch") }  // wechselt 2 s nach Sitzungsbeginn den Reiter
        app.launch()
        app.dismissStartHealthSheetIfAny()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private var idleTimer: XCUIElement { element("workout.idleTimer") }

    private func openWorkoutTab() {
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        app.tabBars.buttons.element(boundBy: 1).tap()
        let start = element("workout.programRow.\(presetName).start")
        if !start.waitForExistence(timeout: 20), app.healthSheetCoversApp {
            app.dismissHealthSheetIfAny()
            app.tabBars.buttons.element(boundBy: 1).tap()
        }
    }

    private func startPreset(until: XCUIElement) {
        let start = element("workout.programRow.\(presetName).start")
        XCTAssertTrue(start.waitForExistence(timeout: 20), "Start-Knopf fehlt")
        for _ in 0..<10 where !start.isHittable { app.swipeUp() }
        app.tapWithoutIdleWait(start)
        _ = app.handleProgramStartHealthPrompts(until: until)
        XCTAssertTrue(until.waitForExistence(timeout: 10), "Erwartetes Element nach Start fehlt")
    }

    private func waitForValue(_ value: String, timeout: TimeInterval) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if idleTimer.exists, (idleTimer.value as? String) == value { return true }
            Thread.sleep(forTimeInterval: 0.3)
        }
        return false
    }

    /// Abbruch im Startvorlauf: danach haelt die App den Bildschirm nicht mehr wach.
    func testAbbruchImStartvorlaufGibtBildschirmsperreFrei() throws {
        launch(countdown: 20)
        openWorkoutTab()
        let cancel = element("countdown.cancel")
        startPreset(until: element("countdown.text"))
        XCTAssertTrue(cancel.waitForExistence(timeout: 5), "Abbrechen im Countdown fehlt")
        XCTAssertTrue(waitForValue("on", timeout: 5), "Im Startvorlauf haelt die App den Bildschirm wach")
        app.tapWithoutIdleWait(cancel)
        XCTAssertTrue(element("workout.programRow.\(presetName).start").waitForExistence(timeout: 10), "Liste fehlt nach Abbruch")
        XCTAssertTrue(waitForValue("off", timeout: 5), "Nach Abbruch im Startvorlauf bleibt die Bildschirmsperre aus")
    }

    /// Reiterwechsel waehrend des Trainings: Karte weg, Bildschirmsperre frei.
    func testReiterwechselImTrainingRaeumtAuf() throws {
        launch(countdown: 0, tabSwitch: true)
        openWorkoutTab()
        startPreset(until: element("workout.training.close"))
        XCTAssertTrue(waitForValue("on", timeout: 5), "Im Training haelt die App den Bildschirm wach")
        // Reiterwechsel von aussen (wie Deep-Link): Meditation-Reiter erscheint, Training laeuft im Workout-Reiter weiter
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 10), "Reiter wurde nicht gewechselt")
        app.tabBars.buttons.element(boundBy: 1).tap()
        XCTAssertTrue(waitForValue("off", timeout: 10), "Nach Reiterwechsel bleibt die Bildschirmsperre aus")
        XCTAssertFalse(element("workout.training.close").exists, "Trainingskarte steht nach Reiterwechsel noch")
    }

    /// #14: Nach mehr als 3 s Training wechselt ein Link aus dem Hintergrund den Reiter. Zurueck im Workout-Reiter
    /// ist die Karte weg und die Bildschirmsperre frei (kein Zombie, der den Bildschirm wieder wach haelt).
    func testDeepLinkImHintergrundRaeumtAuf() throws {
        launch(countdown: 0)
        openWorkoutTab()
        startPreset(until: element("workout.training.close"))
        XCTAssertTrue(waitForValue("on", timeout: 5), "Im Training haelt die App den Bildschirm wach")
        Thread.sleep(forTimeInterval: 5)  // ueber der Mindestdauer (3 s), damit Health/Bewertung greifen wuerden

        XCUIDevice.shared.press(.home)
        let url = try XCTUnwrap(URL(string: "henemm-lht://start?tab=atem&preset=Box%20Breathing"))
        XCUIDevice.shared.system.open(url)
        // Moegliche System-Rueckfrage zum Oeffnen: zweiter Knopf = Oeffnen (in jeder Sprache)
        let alert = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        if alert.waitForExistence(timeout: 3), alert.buttons.count == 2 { alert.buttons.element(boundBy: 1).tap() }
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 15), "App kommt nach dem Link nicht nach vorn")

        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 10), "Tab-Leiste fehlt nach dem Link")
        app.tapWithoutIdleWait(app.tabBars.buttons.element(boundBy: 1))
        Thread.sleep(forTimeInterval: 2)  // ein Neustart der Karte (.task) setzt die Sperre sonst gleich wieder
        XCTAssertTrue(waitForValue("off", timeout: 10), "Nach dem Link haelt die App den Bildschirm weiter wach")
        XCTAssertFalse(element("workout.training.close").exists, "Trainingskarte steht nach dem Link noch")
    }
}
