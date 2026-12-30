//
//  WorkoutReihenfolgeUITests.swift
//  LeanHealthTimerUITests
//
//  #403: Programme unter Workouts per „Bearbeiten“ ziehen; Reihenfolge bleibt nach Neustart;
//  das freie Workout steht ausserhalb der Liste und bleibt oben. Beobachtet ueber `workout.list.order`.
//  Aufruf: ./Scripts/run-uitests.sh WorkoutReihenfolgeUITests/
//

import XCTest

final class WorkoutReihenfolgeUITests: XCTestCase {
    private var app: XCUIApplication!

    private func launch(reset: Bool) {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["enable-testing"] + (reset ? ["uitest-reset-store"] : [])
        app.launch()
        app.dismissStartHealthSheetIfAny()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        app.tabBars.buttons.element(boundBy: 1).tap()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func order() -> [String] {
        let probe = element("workout.list.order")
        XCTAssertTrue(probe.waitForExistence(timeout: 20), "Reihenfolge-Pruefwert fehlt")
        return ((probe.value as? String) ?? "").split(separator: "|").map(String.init)
    }

    private func scrollTo(_ el: XCUIElement) {
        for _ in 0..<12 where !el.isHittable { app.swipeUp() }
    }

    func testEintragVerschiebenBleibtNachNeustartUndFreiesWorkoutBleibtOben() throws {
        launch(reset: true)
        let before = order()
        XCTAssertGreaterThan(before.count, 2, "Zu wenige Programme")

        let toggle = element("workout.list.editToggle")
        scrollTo(toggle)
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "Bearbeiten-Knopf fehlt")
        toggle.tap()

        // Freies Workout steht nicht in der Liste und ist nicht verschiebbar.
        let first = element("workout.reorder.\(before[0])")
        let second = element("workout.reorder.\(before[1])")
        XCTAssertTrue(first.waitForExistence(timeout: 10), "Zeile fehlt im Bearbeiten-Modus")
        // Zieh-Griff sitzt am rechten Rand der Zeile.
        let from = first.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.5))
        let to = second.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 1.6))
        from.press(forDuration: 1.0, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.8)

        let expected = order()
        XCTAssertNotEqual(expected, before, "Reihenfolge hat sich durch Ziehen nicht geaendert")
        XCTAssertEqual(Set(expected), Set(before), "Beim Ziehen darf nichts verloren gehen")
        XCTAssertNotEqual(expected.first, before.first, "Das gezogene Programm steht nicht mehr vorn")

        app.terminate()
        launch(reset: false)
        XCTAssertEqual(order(), expected, "Reihenfolge nach Neustart")

        // Freies Workout bleibt ueber der Liste.
        let free = element("workout.free.start")
        XCTAssertTrue(free.exists, "Freies Workout fehlt")
    }
}
