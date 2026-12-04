//
//  IntervalBellsUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #167: Intervallglocken in der offenen Meditation.
//  Spec: DOCS/specs/features/feature-167-intervallglocken.md (AC-4 bis AC-8).
//  Werte kommen ohne App-Code ueber UserDefaults-Startargumente (-bellEveryMinutes, -phase1Minutes, -phase2Minutes).
//  Aufruf immer als Klasse/Methode: ./Scripts/run-uitests.sh IntervalBellsUITests/<Methode>
//

import XCTest

final class IntervalBellsUITests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - Hilfen

    private func launch(_ extra: [String] = []) {
        app.launchArguments = ["enable-testing"] + extra
        app.launch()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id].firstMatch
    }

    private var anyBellMark: XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'meditation.bellMark.'")).firstMatch
    }

    private func openMeditationTab() {
        app.dismissStartHealthSheetIfAny()
        let tab = app.tabBars.buttons["Meditation"]
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "Tab Meditation fehlt")
        tab.tap()
    }

    /// Label und Wert der Zeile zusammengefuegt.
    private func rowText() -> String {
        let row = element("meditation.bellInterval")
        return "\(row.label) \(row.value as? String ?? "")"
    }

    private func waitForRow(containing text: String, timeout: TimeInterval = 5, file: StaticString = #filePath, line: UInt = #line) {
        let row = element("meditation.bellInterval")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Zeile meditation.bellInterval fehlt", file: file, line: line)
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline, !rowText().contains(text) { _ = row.waitForExistence(timeout: 0.3) }
        XCTAssertTrue(rowText().contains(text), "Zeile zeigt '\(rowText())', erwartet '\(text)'", file: file, line: line)
    }

    private func choose(_ option: String, file: StaticString = #filePath, line: UInt = #line) {
        let row = element("meditation.bellInterval")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Zeile meditation.bellInterval fehlt", file: file, line: line)
        row.tap()
        let item = app.buttons[option].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5), "Option '\(option)' fehlt", file: file, line: line)
        item.tap()
    }

    private func startMeditation(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.startOpenMeditation(), "Meditation startet nicht", file: file, line: line)
        addTeardownBlock { [app] in
            if let app, app.buttons["Beenden"].firstMatch.exists { app.buttons["Beenden"].firstMatch.tap() }
        }
    }

    private func waitUntil(_ el: XCUIElement, _ format: String, timeout: TimeInterval) -> Bool {
        let exp = XCTNSPredicateExpectation(predicate: NSPredicate(format: format), object: el)
        return XCTWaiter().wait(for: [exp], timeout: timeout) == .completed
    }

    // MARK: - AC-4

    /// Verhalten: Frisch gestartet zeigt die Karte unter dem Raedchen "Ausklang" die Zeile Glocke mit Wert "Aus".
    func testBellRowShowsOffByDefault() throws {
        launch()
        openMeditationTab()
        let row = element("meditation.bellInterval")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Zeile meditation.bellInterval fehlt")
        XCTAssertTrue(rowText().contains("Aus"), "Standardwert muss 'Aus' sein, ist '\(rowText())'")
        let closing = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Ausklang'"))
        XCTAssertGreaterThan(closing.count, 0, "Raedchen 'Ausklang' nicht gefunden")
        let closingBottom = (0..<closing.count).map { closing.element(boundBy: $0).frame.maxY }.max() ?? 0
        XCTAssertLessThan(closingBottom, row.frame.minY, "Zeile muss unter dem Raedchen 'Ausklang' liegen")
    }

    // MARK: - AC-5

    /// Verhalten: Gewaehlter Abstand wird angezeigt, bleibt nach Neustart erhalten; am Ende wieder "Aus".
    func testBellIntervalSelectionIsPersisted() throws {
        launch()
        openMeditationTab()
        choose("5 Min")
        waitForRow(containing: "alle 5 Min")
        app.terminate()
        app.launch()
        openMeditationTab()
        waitForRow(containing: "alle 5 Min")
        choose("Aus")
        waitForRow(containing: "Aus")
    }

    /// Verhalten: Die Auswahlliste enthaelt genau Aus, 1, 2, 3, 5, 10, 15, 20, 30 Min.
    func testBellOptionsListIsComplete() throws {
        launch()
        openMeditationTab()
        let row = element("meditation.bellInterval")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Zeile meditation.bellInterval fehlt")
        row.tap()
        for option in ["Aus", "1 Min", "2 Min", "3 Min", "5 Min", "10 Min", "15 Min", "20 Min", "30 Min"] {
            XCTAssertTrue(app.buttons[option].firstMatch.waitForExistence(timeout: 5), "Option '\(option)' fehlt")
        }
        for option in ["4 Min", "7 Min", "25 Min", "45 Min", "60 Min"] {
            XCTAssertFalse(app.buttons[option].firstMatch.exists, "Option '\(option)' darf es nicht geben")
        }
        app.buttons["Aus"].firstMatch.tap()
        waitForRow(containing: "Aus")
    }

    /// Verhalten: 1 Min heisst "jede Min", Aus heisst "Aus".
    func testBellEveryMinuteWording() throws {
        launch()
        openMeditationTab()
        choose("1 Min")
        waitForRow(containing: "jede Min")
        choose("Aus")
        waitForRow(containing: "Aus")
    }

    // MARK: - AC-6

    /// Verhalten: 3 Min, jede Minute -> zwei Punkte; nach der ersten Minute ist Punkt 1 vergangen, Punkt 2 kommt noch.
    func testRingShowsBellMarksAndFadesPastOnes() throws {
        launch(["-bellEveryMinutes", "1", "-phase1Minutes", "3"])
        startMeditation()
        XCTAssertTrue(element("meditation.ring").waitForExistence(timeout: 5), "Ring fehlt")
        let mark1 = element("meditation.bellMark.1")
        XCTAssertTrue(mark1.waitForExistence(timeout: 5), "Punkt 1 fehlt")
        XCTAssertTrue(element("meditation.bellMark.2").exists, "Punkt 2 fehlt")
        XCTAssertFalse(element("meditation.bellMark.3").exists, "Punkt 3 darf es nicht geben")
        XCTAssertEqual(mark1.value as? String, "upcoming")
        XCTAssertTrue(waitUntil(mark1, "value == 'past'", timeout: 75), "Punkt 1 wird nicht 'past'")
        XCTAssertEqual(element("meditation.bellMark.2").value as? String, "upcoming")
    }

    // MARK: - AC-7

    /// Verhalten: Zeile unter dem Ring nennt den Abstand in Worten.
    func testBellLabelWordingWhileRunning() throws {
        launch(["-bellEveryMinutes", "1", "-phase1Minutes", "3"])
        startMeditation()
        let label = element("meditation.bellLabel")
        XCTAssertTrue(label.waitForExistence(timeout: 5), "Zeile fehlt")
        XCTAssertTrue("\(label.label) \(label.value as? String ?? "")".contains("Glocke jede Minute"))
        app.buttons["Beenden"].firstMatch.tap()
        app.terminate()

        launch(["-bellEveryMinutes", "5", "-phase1Minutes", "20"])
        startMeditation()
        let label5 = element("meditation.bellLabel")
        XCTAssertTrue(label5.waitForExistence(timeout: 5), "Zeile fehlt (5 Min)")
        XCTAssertTrue("\(label5.label) \(label5.value as? String ?? "")".contains("Glocke alle 5 Minuten"))
    }

    /// Verhalten: Ohne Glocke oder ohne Punkt gibt es keine Zeile.
    func testBellLabelAbsentWhenOffOrNoMark() throws {
        launch(["-bellEveryMinutes", "0", "-phase1Minutes", "3"])
        startMeditation()
        XCTAssertTrue(element("meditation.ring").waitForExistence(timeout: 5), "Ring fehlt")
        XCTAssertFalse(element("meditation.bellLabel").exists, "Zeile bei Aus")
        XCTAssertFalse(anyBellMark.exists, "Punkte bei Aus")
        app.buttons["Beenden"].firstMatch.tap()
        app.terminate()

        launch(["-bellEveryMinutes", "5", "-phase1Minutes", "3"])
        startMeditation()
        XCTAssertTrue(element("meditation.ring").waitForExistence(timeout: 5), "Ring fehlt (Abstand >= Dauer)")
        XCTAssertFalse(element("meditation.bellLabel").exists, "Zeile bei Abstand >= Dauer")
        XCTAssertFalse(anyBellMark.exists, "Punkte bei Abstand >= Dauer")
    }

    /// Verhalten: Im Ausklang gibt es weder Punkte noch Zeile.
    func testBellMarksAndLabelAbsentInClosingPhase() throws {
        launch(["-bellEveryMinutes", "1", "-phase1Minutes", "2", "-phase2Minutes", "1"])
        startMeditation()
        XCTAssertTrue(element("meditation.bellMark.1").waitForExistence(timeout: 5), "Punkt 1 in Phase Dauer fehlt")
        XCTAssertTrue(element("meditation.bellLabel").exists, "Zeile in Phase Dauer fehlt")
        let mark1 = element("meditation.bellMark.1")
        XCTAssertTrue(waitUntil(mark1, "exists == false", timeout: 150), "Phase wechselt nicht in den Ausklang")
        XCTAssertFalse(element("meditation.bellLabel").exists, "Zeile im Ausklang")
        XCTAssertFalse(anyBellMark.exists, "Punkte im Ausklang")
    }

    // MARK: - AC-8

    /// Verhalten: Abstand gleich Dauer ergibt keinen Punkt am Ende und keine Zeile.
    func testNoMarkAtEndOfDuration() throws {
        launch(["-bellEveryMinutes", "5", "-phase1Minutes", "5"])
        startMeditation()
        XCTAssertTrue(element("meditation.ring").waitForExistence(timeout: 5), "Ring fehlt")
        XCTAssertFalse(anyBellMark.exists, "Punkt am Ende der Dauer")
        XCTAssertFalse(element("meditation.bellLabel").exists, "Zeile ohne Punkt")
    }
}
