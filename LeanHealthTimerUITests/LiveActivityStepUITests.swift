//
//  LiveActivityStepUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED fuer #169 (AC-14, AC-15): Sperrbildschirm/Dynamic Island bei Workout-Schritten.
//  Aufruf: ./Scripts/run-uitests.sh LiveActivityStepUITests/<methode>
//
//  Grenze: Der Widget-Prozess und die App-Konsole sind aus XCUITest nicht lesbar. Diese Tests pruefen die Kette ueber
//  die Kennungen des Abspielers (Hintergrund und zurueck, "Fertig", Wechsel, Ende). Die Zeilen
//  `[LiveActivity] UPDATE ... stepKind=...` und die Bilder gehoeren in den Durchlauf als Nutzer (Test Plan).
//  Testdaten: Vorgabe "Core Circuit" (Schritt 0 "Planke"); Setup und Teardown stellen Schritt 0 auf "Zeit", einseitig.
//

import XCTest

final class LiveActivityStepUITests: XCTestCase {
    var app: XCUIApplication!
    private let presetName = "Core Circuit"
    /// #247 AC-6: Seitenanzeige in Deutsch oder Englisch (keine erzwungene Sprache).
    private let rightSide = ["Rechte Seite", "Right side"], leftSide = ["Linke Seite", "Left side"]

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["enable-testing"]  // #247 AC-6: keine erzwungene Sprache
        app.launch()
        app.dismissHealthSheetIfAny()
        if let problem = restoreStepZero() { XCTFail("Setup: Ausgangslage nicht hergestellt: \(problem)") }
    }

    override func tearDownWithError() throws {
        if let problem = restoreStepZero() { XCTFail("Teardown: Schritt 0 nicht wiederhergestellt: \(problem)") }
    }

    // MARK: - Helfer

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func openWorkoutTab() {
        let bar = app.tabBars.firstMatch
        XCTAssertTrue(bar.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        XCTAssertEqual(app.tabBars.buttons.count, 4, "Erwartet 4 Tabs")
        app.tabBars.buttons.element(boundBy: 1).tap()
    }

    private func openSetEditor() {
        openWorkoutTab()
        let edit = element("workout.programRow.\(presetName).edit")
        XCTAssertTrue(edit.waitForExistence(timeout: 20), "Bearbeiten-Knopf von \(presetName) fehlt")
        edit.tap()
    }

    private func openPhaseEditor(_ index: Int) {
        let row = element("workout.setEditor.phaseRow.\(index)")
        XCTAssertTrue(row.waitForExistence(timeout: 15), "Schrittzeile \(index) fehlt")
        row.tap()
        XCTAssertTrue(element("workout.phaseEditor.save").waitForExistence(timeout: 10), "Schrittdialog oeffnet nicht")
    }

    private func setBothSides(_ on: Bool) {
        let toggle = element("workout.phaseEditor.bothSidesToggle")
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "Schalter 'Beide Seiten' fehlt")
        if (toggle.value as? String) != (on ? "1" : "0") {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        }
        XCTAssertEqual(toggle.value as? String, on ? "1" : "0", "Schalter 'Beide Seiten' steht nicht auf \(on)")
    }

    private func setTwelveReps() {
        let picker = element("workout.phaseEditor.modePicker")
        XCTAssertTrue(picker.waitForExistence(timeout: 10), "Umschalter Zeit | Wiederholungen fehlt")
        picker.buttons.element(boundBy: 1).tap()  // Segment 1 = Wiederholungen (Position statt Text, #247 AC-6)
        let wheel = element("workout.phaseEditor.repsPicker")
        XCTAssertTrue(wheel.waitForExistence(timeout: 10), "Rad 'Anzahl' fehlt")
        let inner = wheel.pickerWheels.firstMatch
        let target = (wheel.elementType == .pickerWheel || !inner.exists) ? wheel : inner
        if target.waitForExistence(timeout: 5), (target.value as? String) != "12×" {
            target.adjust(toPickerWheelValue: "12×")
        }
    }

    /// Schritt 0: 12 Wiederholungen und "Beide Seiten"; speichert Schritt und Programm.
    private func configureStepZeroRepsBothSides() {
        openSetEditor()
        openPhaseEditor(0)
        setTwelveReps()
        setBothSides(true)
        element("workout.phaseEditor.save").tap()
        let save = element("workout.setEditor.save")
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        save.tap()
    }

    private func startPreset() {
        let start = element("workout.programRow.\(presetName).start")
        XCTAssertTrue(start.waitForExistence(timeout: 20), "Start-Knopf von \(presetName) fehlt")
        start.tap()
        app.handleProgramStartHealthPrompts()
        app.dismissHealthSheetIfAny()
    }

    private func endTrainingIfRunning() {
        let round = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Runde ' OR label BEGINSWITH 'Round '"))
            .firstMatch
        guard round.exists else { return }
        let close = element("workout.training.close")
        if close.exists, close.isHittable { close.tap() }
        for _ in 0..<10 {
            if !round.exists, !element("workout.training.close").exists { break }
            for label in ["Überspringen", "Skip", "OK"] {
                let b = app.buttons[label].firstMatch
                if b.exists, b.isHittable { b.tap() }
            }
            _ = XCTWaiter().wait(for: [XCTestExpectation(description: "Takt")], timeout: 1)
        }
        app.dismissHealthSheetIfAny()
    }

    private func waitUntilGone(_ element: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    private func waitForLabel(_ element: XCUIElement, _ labels: [String], timeout: TimeInterval) -> Bool {
        let exp = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label IN %@", labels), object: element)
        return XCTWaiter().wait(for: [exp], timeout: timeout) == .completed
    }

    /// Kurz in den Hintergrund und zurueck (loest die Sperrbildschirm-Anzeige aus); Bild als Anhang.
    private func backgroundAndReturn(_ name: String) {
        XCUIDevice.shared.press(.home)
        _ = XCTWaiter().wait(for: [XCTestExpectation(description: "Hintergrund")], timeout: 2)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 15), "App kommt nicht zurueck in den Vordergrund")
    }

    /// Schritt 0 von "Core Circuit": Modus "Zeit", "Beide Seiten" aus.
    private func restoreStepZero() -> String? {
        endTrainingIfRunning()
        guard app.state == .runningForeground else { return "App nicht im Vordergrund" }
        let setSave = element("workout.setEditor.save")
        if !setSave.exists {
            guard app.tabBars.firstMatch.waitForExistence(timeout: 30) else { return "Tab-Leiste fehlt" }
            app.tabBars.buttons.element(boundBy: 1).tap()
            let edit = element("workout.programRow.\(presetName).edit")
            guard edit.waitForExistence(timeout: 20) else { return "Bearbeiten-Knopf fehlt" }
            edit.tap()
            guard setSave.waitForExistence(timeout: 15) else { return "Programm-Editor oeffnet nicht" }
        }
        let row = element("workout.setEditor.phaseRow.0")
        guard row.waitForExistence(timeout: 10) else { return "Schrittzeile 0 fehlt" }
        row.tap()
        let timeButton = element("workout.phaseEditor.modePicker").buttons.element(boundBy: 0)  // Segment 0 = Zeit (#247 AC-6)
        guard timeButton.waitForExistence(timeout: 10) else { return "Segment 'Zeit' fehlt" }
        timeButton.tap()
        let toggle = element("workout.phaseEditor.bothSidesToggle")
        if toggle.waitForExistence(timeout: 3), (toggle.value as? String) == "1" {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
            guard (toggle.value as? String) == "0" else { return "Schalter 'Beide Seiten' laesst sich nicht ausschalten" }
        }
        let phaseSave = element("workout.phaseEditor.save")
        phaseSave.tap()
        guard waitUntilGone(phaseSave) else { return "Schrittdialog schliesst nicht" }
        setSave.tap()
        guard waitUntilGone(setSave) else { return "Programm-Editor schliesst nicht" }
        return nil
    }

    // MARK: - AC-14

    /// AC-14: beidseitige 12×-Uebung: Hintergrund und zurueck, "Fertig" rechts, Wechsel, "Fertig" links, danach laeuft
    /// das Programm mit der naechsten Uebung weiter, ohne Absturz.
    func testWorkoutRepsAndSidesRunWithLiveActivityUpdates() throws {
        configureStepZeroRepsBothSides()
        startPreset()
        let count = element("workout.training.repsCount")
        XCTAssertTrue(count.waitForExistence(timeout: 60), "'12×' erscheint nicht")
        let side = element("workout.training.sideLabel")
        XCTAssertTrue(side.waitForExistence(timeout: 5))
        XCTAssertTrue(rightSide.contains(side.label), "Seite ist nicht rechts: \(side.label)")
        backgroundAndReturn("LiveActivityStep_Reps_Rechts")
        XCTAssertTrue(count.waitForExistence(timeout: 10), "'12×' nach dem Hintergrund weg")

        let done = element("workout.training.doneButton")
        XCTAssertTrue(done.waitForExistence(timeout: 5), "'Fertig' fehlt")
        XCTAssertTrue(done.isEnabled && done.isHittable, "'Fertig' nach > 1 s nicht tippbar")
        done.tap()
        let switchLabel = element("workout.training.switchLabel")
        XCTAssertTrue(switchLabel.waitForExistence(timeout: 5), "Wechselanzeige nach 'Fertig' fehlt")
        backgroundAndReturn("LiveActivityStep_Wechsel")
        XCTAssertTrue(waitForLabel(side, leftSide, timeout: 15), "Nach der Wechselzeit steht nicht 'Linke Seite'")
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        XCTAssertTrue(done.isEnabled && done.isHittable, "'Fertig' links nicht tippbar")
        done.tap()
        XCTAssertTrue(waitUntilGone(count, timeout: 10), "Nach dem zweiten 'Fertig' steht weiter '12×'")
        XCTAssertTrue(app.state == .runningForeground, "App ist nicht mehr im Vordergrund")
        XCTAssertTrue(element("workout.training.close").waitForExistence(timeout: 20),
                      "Training laeuft nach den Wiederholungen nicht weiter")
    }

    // MARK: - AC-15

    /// AC-15: einseitiges Zeitprogramm: Hintergrund und zurueck, nie Anzahl, Seite oder Wechselanzeige.
    /// Abweichung: bis zum Programmende (viele Minuten) und die Konsolenzeile `stepKind=timed` laufen im Durchlauf.
    func testTimedProgramKeepsTimedStepKindOnly() throws {
        openWorkoutTab()
        startPreset()
        let ring = app.staticTexts.matching(NSPredicate(format: "label == 'Übung' OR label == 'Exercise'")).firstMatch
        XCTAssertTrue(ring.waitForExistence(timeout: 60), "Trainingsring erscheint nicht")
        backgroundAndReturn("LiveActivityStep_Zeit")
        for id in ["workout.training.repsCount", "workout.training.sideLabel", "workout.training.switchLabel"] {
            let appears = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true"), object: element(id))
            XCTAssertEqual(XCTWaiter().wait(for: [appears], timeout: 4), .timedOut, "\(id) bei reinem Zeitprogramm")
        }
        XCTAssertTrue(element("workout.training.close").exists, "Training laeuft nicht mehr")
    }
}
