//
//  WorkoutPauseTextUITests.swift
//  LeanHealthTimerUITests
//
//  #260: Fund aus dem Video der Kettenprobe: In der Pause stand auf Deutsch „Up next" unuebersetzt.
//  Aufruf: ./Scripts/run-uitests.sh WorkoutPauseTextUITests/<methode>
//

import XCTest

final class WorkoutPauseTextUITests: XCTestCase {

    /// Verhalten: Given ein eingebautes Programm laeuft, When die erste Pause beginnt, Then steht ueber der naechsten Uebung die
    /// Zeile in der Sprache des Geraets. Die Sprache wird gelesen, nicht erzwungen.
    func testPauseKuendigtNaechsteUebungInGeraeteSpracheAn() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        func element(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
        let deutsch = Locale.preferredLanguages.first?.hasPrefix("de") == true

        app.launchArguments = ["enable-testing"]
        app.launch()
        app.dismissHealthSheetIfAny()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        app.tabBars.buttons.element(boundBy: 1).tap()

        // „Tabata Classic" ist eingebaut und hat mit 20 s den kuerzesten ersten Schritt.
        let start = element("workout.programRow.Tabata Classic.start")
        XCTAssertTrue(start.waitForExistence(timeout: 20), "Karte des eingebauten Programms fehlt")
        for _ in 0..<10 where !start.isHittable { app.swipeUp() }
        start.tap()
        app.handleProgramStartHealthPrompts()
        app.dismissHealthSheetIfAny(until: element("workout.training.roundLabel"))
        XCTAssertTrue(element("workout.training.roundLabel").waitForExistence(timeout: 60), "Training startet nicht")

        let zeile = element("workout.training.upNext")
        XCTAssertTrue(zeile.waitForExistence(timeout: 40), "Zeile ueber der naechsten Uebung fehlt in der Pause")
        XCTAssertEqual(zeile.label, deutsch ? "Als Nächstes" : "Up next")
    }
}
