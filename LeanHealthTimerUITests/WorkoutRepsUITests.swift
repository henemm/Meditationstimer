//
//  WorkoutRepsUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED fuer #165 (AC-9 bis AC-12): Workout-Uebung mit Wiederholungen statt Sekunden.
//  Aufruf: ./Scripts/run-uitests.sh WorkoutRepsUITests/<methode>
//
//  Testdaten: Vorgabe "Core Circuit" (erster Schritt "Planke", 30 s Arbeit, 10 s Pause). Der erste Schritt wird
//  ueber die Oberflaeche auf 12 Wiederholungen gestellt; UserDefaults bleiben zwischen Laeufen erhalten,
//  daher stellt der Teardown ihn ueber die Oberflaeche auf "Zeit" zurueck.
//

import XCTest

final class WorkoutRepsUITests: XCTestCase {
    var app: XCUIApplication!
    private let presetName = "Core Circuit"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["enable-testing", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        app.dismissHealthSheetIfAny()
    }

    override func tearDownWithError() throws {
        // Zustand zuruecksetzen: erster Schritt wieder auf "Zeit". Fehler hier duerfen den Test nicht maskieren.
        endTrainingIfRunning()
        guard app.state == .runningForeground else { return }
        let edit = element("workout.programRow.\(presetName).edit")
        guard edit.waitForExistence(timeout: 5) else { return }
        edit.tap()
        let row = element("workout.setEditor.phaseRow.0")
        guard row.waitForExistence(timeout: 5) else { return }
        row.tap()
        let picker = element("workout.phaseEditor.modePicker")
        guard picker.waitForExistence(timeout: 5) else { return }
        let timeButton = picker.buttons["Zeit"]
        if timeButton.exists { timeButton.tap() }
        element("workout.phaseEditor.save").tap()
        element("workout.setEditor.save").tap()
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

    private func openFirstPhaseEditor() {
        openWorkoutTab()
        let edit = element("workout.programRow.\(presetName).edit")
        XCTAssertTrue(edit.waitForExistence(timeout: 20), "Bearbeiten-Knopf von \(presetName) fehlt")
        edit.tap()
        let row = element("workout.setEditor.phaseRow.0")
        XCTAssertTrue(row.waitForExistence(timeout: 15), "Schrittzeile 0 fehlt")
        row.tap()
        XCTAssertTrue(element("workout.phaseEditor.save").waitForExistence(timeout: 10), "Schrittdialog oeffnet nicht")
    }

    /// Stellt den ersten Schritt auf 12 Wiederholungen, speichert Schritt und Programm.
    private func setFirstStepToTwelveReps() {
        openFirstPhaseEditor()
        let picker = element("workout.phaseEditor.modePicker")
        XCTAssertTrue(picker.waitForExistence(timeout: 10), "Umschalter Zeit | Wiederholungen fehlt")
        let repsButton = picker.buttons["Wiederholungen"]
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
        for label in ["Beenden", "End", "Stop", "Stopp"] {
            let b = app.buttons[label]
            if b.exists && b.isHittable {
                b.tap()
                break
            }
        }
        let confirm = app.buttons["Beenden"]
        if confirm.waitForExistence(timeout: 1), confirm.isHittable { confirm.tap() }
        app.dismissHealthSheetIfAny()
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
        let pause = app.buttons["Pause"].firstMatch
        XCTAssertTrue(pause.waitForExistence(timeout: 5), "Knopf 'Pause' fehlt")
        XCTAssertTrue(pause.isHittable)
        pause.tap()
        let resume = app.buttons["Weiter"].firstMatch
        XCTAssertTrue(resume.waitForExistence(timeout: 5), "Knopf 'Weiter' fehlt nach Pause")
        XCTAssertFalse(done.isEnabled, "'Fertig' ist waehrend der Pause aktiv")
        resume.tap()
        let enabled = NSPredicate(format: "isEnabled == true")
        let exp = XCTNSPredicateExpectation(predicate: enabled, object: done)
        XCTAssertEqual(XCTWaiter().wait(for: [exp], timeout: 5), .completed, "'Fertig' nach 'Weiter' nicht aktiv")
    }

    // MARK: - AC-12

    /// AC-12: Given ein rein zeitbasiertes Programm, When gestartet, Then gibt es weder Wiederholungszahl
    /// noch "Fertig"-Knopf.
    func testZeitUebungZeigtKeinFertig() throws {
        openWorkoutTab()
        startPreset()
        let ring = app.staticTexts.matching(NSPredicate(format: "label == 'Übung' OR label == 'Exercise'")).firstMatch
        XCTAssertTrue(ring.waitForExistence(timeout: 60), "Trainingsring erscheint nicht")
        XCTAssertFalse(element("workout.training.repsCount").exists, "Wiederholungszahl bei Zeitübung")
        XCTAssertFalse(element("workout.training.doneButton").exists, "'Fertig' bei Zeitübung")
    }
}
