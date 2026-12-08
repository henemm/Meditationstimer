//
//  WorkoutRepsUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED fuer #165 (AC-9 bis AC-12): Workout-Uebung mit Wiederholungen statt Sekunden.
//  Aufruf: ./Scripts/run-uitests.sh WorkoutRepsUITests/<methode>
//
//  Testdaten: Vorgabe "Core Circuit" (erster Schritt "Planke", 30 s Arbeit, 10 s Pause). Der erste Schritt wird
//  ueber die Oberflaeche auf 12 Wiederholungen gestellt; UserDefaults bleiben zwischen Laeufen erhalten,
//  daher stellen Setup und Teardown Schritte 0 und 1 ueber die Oberflaeche auf "Zeit" (F101).
//
//  #234 (D9): ohne erzwungene Sprache, Suche nur ueber Kennungen. Segmente des Umschalters per Position
//  (0 = Zeit, 1 = Wiederholungen); Pause/Weiter ist ein Knopf, geprueft wird der Wechsel seiner Beschriftung.
//

import XCTest

final class WorkoutRepsUITests: XCTestCase {
    var app: XCUIApplication!
    private let presetName = "Core Circuit"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["enable-testing"]
        app.launch()
        app.dismissHealthSheetIfAny()
        // F101: Ausgangslage herstellen statt hoffen (UserDefaults ueberleben Laeufe und Testklassen).
        if let problem = restoreTimeSteps() { XCTFail("Setup: Ausgangslage nicht hergestellt: \(problem)") }
    }

    override func tearDownWithError() throws {
        // Zustand zuruecksetzen, damit Folgeklassen (z. B. WorkoutHintUITests) "Core Circuit" mit Zeit-Schritten
        // vorfinden. Scheitert das, wird es als eigener Fehler sichtbar, statt still abzubrechen (F101).
        if let problem = restoreTimeSteps() { XCTFail("Teardown: Zeit-Schritte nicht wiederhergestellt: \(problem)") }
    }

    // MARK: - Helfer

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// Tabs haben keine Kennung: positionsbasiert (1 = Workout).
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

    /// Stellt den ersten Schritt auf 12 Wiederholungen, speichert Schritt und Programm.
    private func setFirstStepToTwelveReps() {
        setStepsToTwelveReps([0])
    }

    /// Stellt die genannten Schritte auf 12 Wiederholungen, speichert Schritte und Programm.
    private func setStepsToTwelveReps(_ indices: [Int]) {
        openSetEditor()
        for index in indices {
            openPhaseEditor(index)
            setOpenPhaseToTwelveReps()
        }
        let save = element("workout.setEditor.save")
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        save.tap()
    }

    /// Im offenen Schrittdialog: Modus "Wiederholungen", Anzahl 12, Schritt speichern.
    private func setOpenPhaseToTwelveReps() {
        let picker = element("workout.phaseEditor.modePicker")
        XCTAssertTrue(picker.waitForExistence(timeout: 10), "Umschalter Zeit | Wiederholungen fehlt")
        let repsButton = picker.buttons.element(boundBy: 1)  // Segment "Wiederholungen"
        XCTAssertTrue(repsButton.waitForExistence(timeout: 5), "Segment 'Wiederholungen' fehlt")
        repsButton.tap()
        let wheel = element("workout.phaseEditor.repsPicker")
        XCTAssertTrue(wheel.waitForExistence(timeout: 10), "Rad 'Anzahl' fehlt nach Umschalten")
        // Rad nur innerhalb des Anzahl-Pickers suchen: das Rad "Runden" des
        // darunterliegenden Programm-Editors bleibt im Baum und waere sonst der erste Treffer.
        let innerWheel = wheel.pickerWheels.firstMatch
        let wheelPicker = (wheel.elementType == .pickerWheel || !innerWheel.exists) ? wheel : innerWheel
        if wheelPicker.waitForExistence(timeout: 5), (wheelPicker.value as? String) != "12×" {
            wheelPicker.adjust(toPickerWheelValue: "12×")
        }
        element("workout.phaseEditor.save").tap()
    }

    private func startPreset() {
        let start = element("workout.programRow.\(presetName).start")
        XCTAssertTrue(start.waitForExistence(timeout: 20), "Start-Knopf von \(presetName) fehlt")
        start.tap()
        app.handleProgramStartHealthPrompts()
        app.dismissHealthSheetIfAny()
    }

    /// Laufendes Training ueber das Kreuz ("Schließen") oben rechts beenden und danach erscheinende
    /// Blaetter (Belastung, "Nicht in Health gesichert", Health-Rechte) schliessen. Belastungsblatt: "Überspringen"
    /// (`workout.effort.skip`); eigenes Hinweisfenster der App: einziger Knopf (Position 0).
    private func endTrainingIfRunning() {
        let round = element("workout.training.roundLabel")
        guard round.exists else { return }
        let close = element("workout.training.close")
        if close.exists, close.isHittable { close.tap() }
        for _ in 0..<10 {
            if !round.exists, !close.exists { break }
            let skip = element("workout.effort.skip")
            if skip.exists, skip.isHittable { skip.tap() }
            let ok = app.alerts.firstMatch.buttons.element(boundBy: 0)
            if ok.exists, ok.isHittable { ok.tap() }
            Thread.sleep(forTimeInterval: 1)
        }
        app.dismissHealthSheetIfAny()
    }

    /// Tippt "Pause" und wartet, bis derselbe Knopf "Weiter" zeigt (Beschriftung wechselt); gibt ihn zurueck.
    private func tapPauseExpectingResume(_ pause: XCUIElement) -> XCUIElement {
        let pauseLabel = pause.label
        pause.tap()
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", pauseLabel), object: pause)
        XCTAssertEqual(XCTWaiter().wait(for: [changed], timeout: 5), .completed, "Knopf 'Weiter' fehlt nach Pause")
        return pause
    }

    private func waitUntilGone(_ element: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    /// Stellt Schritte 0 und 1 von "Core Circuit" ueber die Oberflaeche auf "Zeit".
    /// Liefert nil bei Erfolg, sonst die Stelle, an der es scheiterte.
    private func restoreTimeSteps() -> String? {
        endTrainingIfRunning()
        guard app.state == .runningForeground else { return "App nicht im Vordergrund" }
        let setSave = element("workout.setEditor.save")
        if !setSave.exists {  // Editor ist nach manchen Tests noch offen (AC-9): dann direkt weiter
            guard app.tabBars.firstMatch.waitForExistence(timeout: 30) else { return "Tab-Leiste fehlt" }
            app.tabBars.buttons.element(boundBy: 1).tap()
            let edit = element("workout.programRow.\(presetName).edit")
            guard edit.waitForExistence(timeout: 20) else { return "Bearbeiten-Knopf fehlt" }
            edit.tap()
            guard setSave.waitForExistence(timeout: 15) else { return "Programm-Editor oeffnet nicht" }
        }
        for index in [0, 1] {
            let row = element("workout.setEditor.phaseRow.\(index)")
            guard row.waitForExistence(timeout: 10) else { return "Schrittzeile \(index) fehlt" }
            row.tap()
            let timeButton = element("workout.phaseEditor.modePicker").buttons.element(boundBy: 0)  // Segment "Zeit"
            guard timeButton.waitForExistence(timeout: 10) else { return "Segment 'Zeit' fehlt (Schritt \(index))" }
            timeButton.tap()
            let phaseSave = element("workout.phaseEditor.save")
            phaseSave.tap()
            guard waitUntilGone(phaseSave) else { return "Schrittdialog \(index) schliesst nicht" }
            var texts = ""
            for _ in 0..<5 {  // Zeile aktualisiert sich nach dem Schliessen des Dialogs
                texts = ([row.label] + row.staticTexts.allElementsBoundByIndex.map(\.label)).joined(separator: "|")
                if !texts.contains("×") { break }
                Thread.sleep(forTimeInterval: 1)
            }
            if texts.contains("×") { return "Schritt \(index) steht weiter auf Wiederholungen: \(texts)" }
        }
        setSave.tap()
        guard waitUntilGone(setSave) else { return "Programm-Editor schliesst nicht" }
        return nil
    }

    // MARK: - AC-9

    /// AC-9: Given ein Schritt wird auf "Wiederholungen" gestellt (12), When gespeichert, Then zeigt die
    /// Schrittzeile "12×" und nicht mehr "30s".
    func testWiederholungsuebungAnlegenZeigt12x() throws {
        setFirstStepToTwelveReps()
        openWorkoutTab()
        let edit = element("workout.programRow.\(presetName).edit")
        XCTAssertTrue(edit.waitForExistence(timeout: 15))
        edit.tap()
        let row = element("workout.setEditor.phaseRow.0")
        XCTAssertTrue(row.waitForExistence(timeout: 15), "Schrittzeile 0 fehlt")
        let texts = ([row.label] + row.staticTexts.allElementsBoundByIndex.map(\.label)).joined(separator: "|")
        XCTAssertTrue(texts.contains("12×"), "Zeile zeigt '12×' nicht: \(texts)")
        XCTAssertFalse(texts.contains("30s"), "Zeile zeigt noch '30s': \(texts)")
    }

    // MARK: - AC-10

    /// AC-10: Given Programm mit 12×-Schritt, When gestartet, Then "12×" und "Wiederholungen" stehen in den Ringen,
    /// "Fertig" ist tippbar, nichts springt von selbst weiter, und nach dem Tipp zeigt die Mitte nicht mehr "12×".
    func testFertigBeendetWiederholungsuebungUndGehtWeiter() throws {
        setFirstStepToTwelveReps()
        startPreset()
        let count = element("workout.training.repsCount")
        XCTAssertTrue(count.waitForExistence(timeout: 60), "Ringmitte '12×' erscheint nicht")
        XCTAssertEqual(count.label, "12×")
        XCTAssertTrue(element("workout.training.repsLabel").exists, "Zeile 'Wiederholungen' fehlt")
        let done = element("workout.training.doneButton")
        XCTAssertTrue(done.waitForExistence(timeout: 5), "Knopf 'Fertig' fehlt")
        // Kein Auto-Ende: sechs Sekunden warten (Zeit-Schritt waere nach 30 s, Fehltipp-Sperre nach 1 s).
        let gone = NSPredicate(format: "exists == false")
        let early = XCTNSPredicateExpectation(predicate: gone, object: count)
        XCTAssertEqual(XCTWaiter().wait(for: [early], timeout: 6), .timedOut, "Uebung sprang von selbst weiter")
        XCTAssertTrue(done.isEnabled && done.isHittable, "'Fertig' nach > 1 s nicht tippbar")
        done.tap()
        let after = XCTNSPredicateExpectation(predicate: gone, object: count)
        XCTAssertEqual(XCTWaiter().wait(for: [after], timeout: 10), .completed,
                       "Nach 'Fertig' steht die Ringmitte weiter auf '12×'")
    }

    // MARK: - AC-11

    /// AC-11: Given laufende 12×-Uebung, When "Pause" getippt wird, Then ist "Fertig" gesperrt; nach "Weiter" aktiv.
    func testFertigWaehrendPauseGesperrt() throws {
        setFirstStepToTwelveReps()
        startPreset()
        let done = element("workout.training.doneButton")
        XCTAssertTrue(done.waitForExistence(timeout: 60), "Knopf 'Fertig' fehlt")
        let pause = element("workout.training.pauseButton")
        XCTAssertTrue(pause.waitForExistence(timeout: 5), "Knopf 'Pause' fehlt")
        XCTAssertTrue(pause.isHittable)
        let resume = tapPauseExpectingResume(pause)
        XCTAssertFalse(done.isEnabled, "'Fertig' ist waehrend der Pause aktiv")
        resume.tap()
        let enabled = NSPredicate(format: "isEnabled == true")
        let exp = XCTNSPredicateExpectation(predicate: enabled, object: done)
        XCTAssertEqual(XCTWaiter().wait(for: [exp], timeout: 5), .completed, "'Fertig' nach 'Weiter' nicht aktiv")
    }

    // MARK: - F001 (Adversary #165)

    /// F001: Given Schritte 1 und 2 sind Wiederholungsuebungen, When in Schritt 1 ≥ 8 s pausiert, fortgesetzt und
    /// "Fertig" getippt wird, Then ist "Fertig" im naechsten Wiederholungsschritt nach ≤ 3 s aktiv
    /// (die Pausendauer aus Schritt 1 darf die Fehltipp-Sperre von 1 s nicht verlaengern).
    func testPauseInFruehererUebungSperrtFertigSpaeterNicht() throws {
        setStepsToTwelveReps([0, 1])
        startPreset()
        let done = element("workout.training.doneButton")
        XCTAssertTrue(done.waitForExistence(timeout: 60), "Knopf 'Fertig' fehlt")
        let pause = element("workout.training.pauseButton")
        XCTAssertTrue(pause.waitForExistence(timeout: 5), "Knopf 'Pause' fehlt")
        let resume = tapPauseExpectingResume(pause)
        Thread.sleep(forTimeInterval: 10)
        resume.tap()
        let enabled = NSPredicate(format: "isEnabled == true")
        XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: enabled, object: done)], timeout: 5),
                       .completed, "'Fertig' nach 'Weiter' nicht aktiv")
        done.tap()
        // Erholung (15 s, Knopf weg), dann Schritt 2 mit Wiederholungen: Knopf erscheint wieder.
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: done)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 10), .completed, "'Fertig' bleibt nach dem Tipp stehen")
        XCTAssertTrue(done.waitForExistence(timeout: 60), "'Fertig' erscheint in Schritt 2 nicht")
        XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: enabled, object: done)], timeout: 3),
                       .completed, "'Fertig' in Schritt 2 nach 3 s noch gesperrt (Pause aus Schritt 1 zaehlt mit)")
    }

    // MARK: - AC-12

    /// AC-12: Given ein rein zeitbasiertes Programm, When gestartet, Then gibt es weder Wiederholungszahl
    /// noch "Fertig"-Knopf.
    func testZeitUebungZeigtKeinFertig() throws {
        openWorkoutTab()
        startPreset()
        let ring = element("workout.training.workLabel")
        XCTAssertTrue(ring.waitForExistence(timeout: 60), "Trainingsring erscheint nicht")
        XCTAssertFalse(element("workout.training.repsCount").exists, "Wiederholungszahl bei Zeitübung")
        XCTAssertFalse(element("workout.training.doneButton").exists, "'Fertig' bei Zeitübung")
    }
}
