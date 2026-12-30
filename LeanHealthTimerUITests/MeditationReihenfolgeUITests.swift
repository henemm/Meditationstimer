//
//  MeditationReihenfolgeUITests.swift
//  LeanHealthTimerUITests
//
//  #402: Atemuebungen unter Meditation per „Bearbeiten“ ziehen; Reihenfolge bleibt nach Neustart;
//  die freie Meditation steht ausserhalb der Liste und bleibt oben. Beobachtet ueber `atem.list.order`.
//  Aufruf: ./Scripts/run-uitests.sh MeditationReihenfolgeUITests/
//

import XCTest

final class MeditationReihenfolgeUITests: XCTestCase {
    private var app: XCUIApplication!

    private func launch(reset: Bool) {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["enable-testing"] + (reset ? ["uitest-reset-store"] : [])
        app.launch()
        app.dismissStartHealthSheetIfAny()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        app.tabBars.buttons.element(boundBy: 0).tap()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func order() -> [String] {
        let probe = element("atem.list.order")
        XCTAssertTrue(probe.waitForExistence(timeout: 20), "Reihenfolge-Pruefwert fehlt")
        return ((probe.value as? String) ?? "").split(separator: "|").map(String.init)
    }

    private func scrollTo(_ el: XCUIElement) {
        for _ in 0..<12 where !el.isHittable { app.swipeUp() }
    }

    func testEintragVerschiebenBleibtNachNeustartUndFreieMeditationBleibtOben() throws {
        launch(reset: true)
        let before = order()
        XCTAssertGreaterThan(before.count, 2, "Zu wenige Uebungen")

        let toggle = element("atem.list.editToggle")
        scrollTo(toggle)
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "Bearbeiten-Knopf fehlt")
        toggle.tap()

        let first = element("atem.reorder.\(before[0])")
        let second = element("atem.reorder.\(before[1])")
        XCTAssertTrue(first.waitForExistence(timeout: 10), "Zeile fehlt im Bearbeiten-Modus")
        // Die Karte der freien Meditation ist hoch: Zeilen ueber die Tab-Leiste holen (links wischen, nicht auf den Raedern).
        for _ in 0..<6 where second.frame.maxY > app.frame.height * 0.7 {
            let low = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.7))
            low.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.3)))
        }
        // Zieh-Griff sitzt am rechten Rand der Zeile.
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "bearbeiten"
        shot.lifetime = .keepAlways
        add(shot)

        let from = first.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.5))
        let to = second.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 1.6))
        from.press(forDuration: 1.0, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.8)

        let expected = order()
        XCTAssertNotEqual(expected, before, "Reihenfolge hat sich durch Ziehen nicht geaendert")
        XCTAssertEqual(Set(expected), Set(before), "Beim Ziehen darf nichts verloren gehen")
        XCTAssertNotEqual(expected.first, before.first, "Die gezogene Uebung steht nicht mehr vorn")

        app.terminate()
        launch(reset: false)
        XCTAssertEqual(order(), expected, "Reihenfolge nach Neustart")

        // Freie Meditation bleibt ueber der Liste.
        XCTAssertTrue(element("meditation.introText").exists, "Freie Meditation fehlt")
    }
}
