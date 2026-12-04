//
//  WorkoutSidesUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED fuer #166 (AC-14 bis AC-18): Workout-Uebung "Beide Seiten" mit Seitenwechsel.
//  Aufruf: ./Scripts/run-uitests.sh WorkoutSidesUITests/<methode>
//
//  Testdaten: Vorgabe "Core Circuit" (erster Schritt "Planke", 30 s Arbeit, 10 s Pause). Es gibt keine Kennung
//  fuer "Neues Programm", daher wird die Vorgabe ueber die Oberflaeche veraendert. UserDefaults ueberleben Laeufe:
//  Setup und Teardown stellen Schritt 0 ueber die Oberflaeche auf "Zeit" und "Beide Seiten" aus.
//  Die Arbeitszeit bleibt bei 30 s (kein Weg, 4 s ohne geratene Kennungen einzustellen); Wartezeiten sind danach bemessen.
//

import XCTest

final class WorkoutSidesUITests: XCTestCase {
    var app: XCUIApplication!
    private let presetName = "Core Circuit"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["enable-testing", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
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

    /// Schalter "Beide Seiten" im offenen Schrittdialog auf den Zielwert stellen (Tipp rechts am Schalter).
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
        picker.buttons["Wiederholungen"].tap()
        let wheel = element("workout.phaseEditor.repsPicker")
        XCTAssertTrue(wheel.waitForExistence(timeout: 10), "Rad 'Anzahl' fehlt")
        let inner = wheel.pickerWheels.firstMatch
        let target = (wheel.elementType == .pickerWheel || !inner.exists) ? wheel : inner
        if target.waitForExistence(timeout: 5), (target.value as? String) != "12×" {
            target.adjust(toPickerWheelValue: "12×")
        }
    }

    /// Schritt 0: "Beide Seiten" an, optional 12 Wiederholungen; speichert Schritt und Programm.
    private func configureStepZero(reps: Bool) {
        openSetEditor()
        openPhaseEditor(0)
        if reps { setTwelveReps() }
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
        let close = app.buttons["xmark"].firstMatch
        if close.exists, close.isHittable { close.tap() }
        for _ in 0..<10 {
            if !round.exists, !app.buttons["xmark"].firstMatch.exists { break }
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

    private func waitForLabel(_ element: XCUIElement, _ label: String, timeout: TimeInterval) -> Bool {
        let exp = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: element)
        return XCTWaiter().wait(for: [exp], timeout: timeout) == .completed
    }

    /// Schritt 0 von "Core Circuit": Modus "Zeit", "Beide Seiten" aus. Liefert nil bei Erfolg, sonst die Fehlerstelle.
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
        let timeButton = element("workout.phaseEditor.modePicker").buttons["Zeit"]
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

    /// AC-14: Given "Beide Seiten" im Schrittdialog an, Then zeigt der Dialog "je Seite" und die Fusszeile
    /// "Erst rechts, dann links."; nach dem Speichern zeigt die Schrittzeile "30s je Seite".
    func testBeideSeitenAnlegenZeigtJeSeite() throws {
        openSetEditor()
        openPhaseEditor(0)
        setBothSides(true)
        let perSide = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'je Seite'")).firstMatch
        XCTAssertTrue(perSide.waitForExistence(timeout: 5), "Gesamtdauer-Zeile mit 'je Seite' fehlt")
        XCTAssertTrue(app.staticTexts["Erst rechts, dann links."].waitForExistence(timeout: 5), "Fusszeile fehlt")
        element("workout.phaseEditor.save").tap()
        let row = element("workout.setEditor.phaseRow.0")
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        let texts = ([row.label] + row.staticTexts.allElementsBoundByIndex.map(\.label)).joined(separator: "|")
        XCTAssertTrue(texts.contains("30s je Seite"), "Zeile zeigt '30s je Seite' nicht: \(texts)")
    }

    // MARK: - AC-15

    /// AC-15: Zeituebung beidseitig: "Rechte Seite", Wechselanzeige, "Linke Seite", Pause, naechste Uebung ohne Seite.
    func testZeitUebungRechtsWechselLinks() throws {
        configureStepZero(reps: false)
        startPreset()
        let side = element("workout.training.sideLabel")
        XCTAssertTrue(side.waitForExistence(timeout: 60), "Seitenzeile erscheint nicht")
        XCTAssertEqual(side.label, "Rechte Seite")
        let switchLabel = element("workout.training.switchLabel")
        XCTAssertTrue(switchLabel.waitForExistence(timeout: 45), "'Seite wechseln' erscheint nicht nach der rechten Seite")
        XCTAssertEqual(switchLabel.label, "Seite wechseln")
        XCTAssertEqual(element("workout.training.switchNext").label, "als Nächstes: Linke Seite")
        XCTAssertTrue(element("workout.training.switchCountdown").exists, "Restsekunden fehlen")
        XCTAssertFalse(side.exists, "Seitenzeile steht noch waehrend der Wechselzeit")
        XCTAssertTrue(side.waitForExistence(timeout: 10), "Seitenzeile kommt nach der Wechselzeit nicht zurueck")
        XCTAssertTrue(waitForLabel(side, "Linke Seite", timeout: 5), "Nach dem Wechsel steht nicht 'Linke Seite'")
        XCTAssertTrue(waitUntilGone(side, timeout: 45), "Seitenzeile bleibt nach der linken Seite stehen")
        XCTAssertFalse(switchLabel.exists, "Wechselanzeige nach der linken Seite")
        let again = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true"), object: side)
        XCTAssertEqual(XCTWaiter().wait(for: [again], timeout: 20), .timedOut, "Naechste Uebung zeigt eine Seite")
    }

    // MARK: - AC-16

    /// AC-16: Wiederholungen beidseitig: "Fertig" rechts, Wechsel, "Fertig" links, Pause; nichts springt von selbst.
    func testWiederholungenFertigRechtsWechselFertigLinks() throws {
        configureStepZero(reps: true)
        startPreset()
        let count = element("workout.training.repsCount")
        XCTAssertTrue(count.waitForExistence(timeout: 60), "'12×' erscheint nicht")
        XCTAssertEqual(count.label, "12×")
        let side = element("workout.training.sideLabel")
        XCTAssertTrue(side.waitForExistence(timeout: 5))
        XCTAssertEqual(side.label, "Rechte Seite")
        XCTAssertFalse(element("workout.training.repsLabel").exists, "Zeile 'Wiederholungen' bei beidseitiger Uebung")
        let done = element("workout.training.doneButton")
        XCTAssertTrue(done.waitForExistence(timeout: 5), "'Fertig' fehlt")
        let switched = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true"),
                                                 object: element("workout.training.switchLabel"))
        XCTAssertEqual(XCTWaiter().wait(for: [switched], timeout: 6), .timedOut, "Rechte Seite sprang von selbst weiter")
        XCTAssertTrue(done.isEnabled && done.isHittable, "'Fertig' nach > 1 s nicht tippbar")
        done.tap()
        let switchLabel = element("workout.training.switchLabel")
        XCTAssertTrue(switchLabel.waitForExistence(timeout: 5), "Wechselanzeige nach 'Fertig' fehlt")
        XCTAssertTrue(!done.exists || !done.isEnabled, "'Fertig' ist in der Wechselzeit antippbar")
        XCTAssertTrue(waitForLabel(side, "Linke Seite", timeout: 10), "Nach der Wechselzeit steht nicht 'Linke Seite'")
        XCTAssertEqual(count.label, "12×")
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        let stay = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: count)
        XCTAssertEqual(XCTWaiter().wait(for: [stay], timeout: 6), .timedOut, "Linke Seite sprang von selbst weiter")
        XCTAssertTrue(done.isEnabled && done.isHittable, "'Fertig' links nicht tippbar")
        done.tap()
        XCTAssertTrue(waitUntilGone(count, timeout: 10), "Nach dem zweiten 'Fertig' steht weiter '12×'")
    }

    // MARK: - AC-17

    /// AC-17: Pause in der Wechselzeit haelt die Anzeige; nach "Weiter" laeuft sie weiter.
    func testPauseWaehrendWechselzeit() throws {
        configureStepZero(reps: false)
        startPreset()
        let switchLabel = element("workout.training.switchLabel")
        XCTAssertTrue(switchLabel.waitForExistence(timeout: 90), "Wechselanzeige erscheint nicht")
        let pause = app.buttons["Pause"].firstMatch
        XCTAssertTrue(pause.waitForExistence(timeout: 5), "Knopf 'Pause' fehlt")
        pause.tap()
        let resume = app.buttons["Weiter"].firstMatch
        XCTAssertTrue(resume.waitForExistence(timeout: 5), "Knopf 'Weiter' fehlt")
        let countdown = element("workout.training.switchCountdown")
        XCTAssertTrue(countdown.exists, "Restsekunden fehlen in der Pause")
        let frozen = countdown.label
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", frozen), object: countdown)
        XCTAssertEqual(XCTWaiter().wait(for: [changed], timeout: 3), .timedOut, "Restsekunden laufen in der Pause weiter")
        XCTAssertTrue(switchLabel.exists, "Wechselanzeige verschwindet in der Pause")
        XCTAssertFalse(element("workout.training.sideLabel").exists, "Seite sprang waehrend der Pause")
        resume.tap()
        XCTAssertTrue(waitForLabel(element("workout.training.sideLabel"), "Linke Seite", timeout: 10),
                      "Nach 'Weiter' kommt nicht 'Linke Seite'")
    }

    // MARK: - AC-18

    /// AC-18: Programm ohne "Beide Seiten": keine Seitenzeile, keine Wechselanzeige, Zeile bleibt "Übung".
    func testEinseitigeUebungZeigtKeineSeite() throws {
        openWorkoutTab()
        startPreset()
        let ring = app.staticTexts.matching(NSPredicate(format: "label == 'Übung' OR label == 'Exercise'")).firstMatch
        XCTAssertTrue(ring.waitForExistence(timeout: 60), "Trainingsring erscheint nicht")
        XCTAssertFalse(element("workout.training.sideLabel").exists)
        XCTAssertFalse(element("workout.training.switchLabel").exists)
        let side = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true"),
                                             object: element("workout.training.sideLabel"))
        XCTAssertEqual(XCTWaiter().wait(for: [side], timeout: 8), .timedOut, "Seitenzeile bei einseitiger Uebung")
        XCTAssertTrue(ring.exists, "Zeile 'Übung' verschwindet")
    }
}
