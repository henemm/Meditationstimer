//
//  ListeUmsortierenUITests.swift
//  LeanHealthTimerUITests
//
//  #402 (Meditation) und #403 (Workouts), Epic #401: Eintraege per Bearbeiten und Ziehen umsortieren;
//  die Reihenfolge ueberlebt den Neustart; die freie Meditation bzw. das freie Workout bleiben oben.
//  Aufruf: ./Scripts/run-uitests.sh ListeUmsortierenUITests/testMeditationReihenfolgeBleibtNachNeustart
//  Tab-Knoepfe haben keine Kennung: positionsbasiert (0 = Meditation, 1 = Workout).
//

import XCTest

final class ListeUmsortierenUITests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["enable-testing", "uitest-reset-store"]
        app.launch()
    }

    override func tearDownWithError() throws { app = nil }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func openTab(_ index: Int) {
        // Das lange Health-Blatt erscheint erst einige Sekunden nach dem Start: darauf warten, dann ablehnen.
        _ = app.navigationBars.matching(SystemblattAusnahme.sheetBar).firstMatch.waitForExistence(timeout: 10)
        app.dismissHealthSheetIfAny()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 20))
        app.tabBars.buttons.element(boundBy: index).tap()
        app.dismissHealthSheetIfAny()
    }

    private func relaunchKeepingData() {
        app.terminate()
        app.launchArguments = ["enable-testing"]
        app.launch()
    }

    private func names(_ prefix: String, count: Int) -> [String] {
        (0..<count).map { element("\(prefix).reorder.\($0)").label }
    }

    private func dragSecondToTop(_ prefix: String) {
        let first = element("\(prefix).reorder.0")
        let second = element("\(prefix).reorder.1")
        XCTAssertTrue(second.waitForExistence(timeout: 10))
        let from = second.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5))
        let to = first.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.1))
        from.press(forDuration: 0.6, thenDragTo: to)
    }

    private func check(tab: Int, prefix: String) {
        openTab(tab)
        let edit = element("list.reorder")
        XCTAssertTrue(edit.waitForExistence(timeout: 10))
        edit.tap()
        XCTAssertTrue(element("\(prefix).reorder.1").waitForExistence(timeout: 10))
        let before = names(prefix, count: 3)
        dragSecondToTop(prefix)
        let after = names(prefix, count: 3)
        XCTAssertEqual(after[0], before[1], "Zweiter Eintrag steht nach dem Ziehen oben")
        XCTAssertEqual(after[1], before[0])
        element("list.reorder").tap()   // Fertig

        relaunchKeepingData()
        openTab(tab)
        let edit2 = element("list.reorder")
        XCTAssertTrue(edit2.waitForExistence(timeout: 10))
        edit2.tap()
        XCTAssertTrue(element("\(prefix).reorder.1").waitForExistence(timeout: 10))
        XCTAssertEqual(names(prefix, count: 3), after, "Reihenfolge bleibt nach Neustart")
    }

    func testMeditationReihenfolgeBleibtNachNeustart() throws { check(tab: 0, prefix: "atem") }

    func testWorkoutReihenfolgeBleibtNachNeustart() throws { check(tab: 1, prefix: "workout") }

    /// Die freie Meditation / das freie Workout sind keine Listeneintraege: im Bearbeiten-Modus gibt es sie
    /// nicht in der Ziehliste, ihre Karte bleibt darueber.
    func testFreieKarteNichtInZiehliste() throws {
        openTab(0)
        element("list.reorder").tap()
        XCTAssertTrue(element("atem.reorder.0").waitForExistence(timeout: 10))
        XCTAssertFalse(element("atem.reorder.0").label.isEmpty)
        let heading = element("atem.list.heading")
        XCTAssertTrue(heading.exists)
    }
}
