//
//  ReihenfolgeHoeheUITests.swift
//  LeanHealthTimerUITests
//
//  #416: Die Sortieransicht („Bearbeiten“) zeigt jede Zeile vollstaendig, auch bei langen Namen aus Lieferungen von Claude,
//  grosser Schrift und vielen Eintraegen. Geprueft ueber Lage und Rahmen: der letzte Eintrag liegt ganz ueber der
//  Karte „Neu“, laesst sich nach oben ziehen und bleibt dort nach dem Neustart.
//  Aufruf: ./Scripts/run-uitests.sh ReihenfolgeHoeheUITests/
//

import XCTest

final class ReihenfolgeHoeheUITests: XCTestCase {
    private var app: XCUIApplication!

    private struct Bereich {
        let tab: Int
        let paar: String
        let prefix: String      // "workout" | "atem"
        let reorder: String     // Kennungs-Vorsatz der Sortierzeile
    }

    private let workout = Bereich(tab: 1, paar: "s1-kraft-zu-hause.json", prefix: "workout", reorder: "workout.reorder.")
    private let meditation = Bereich(tab: 0, paar: "zusatz-s4-sitzen-ausklang.json", prefix: "atem", reorder: "atem.reorder.")
    private let grosseSchrift = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]

    func testWorkoutLangerNameIstSichtbarUndVerschiebbar() throws { try pruefe(workout, anzahl: 3, extra: []) }
    func testWorkoutGrosseSchriftViele() throws { try pruefe(workout, anzahl: 6, extra: grosseSchrift) }
    func testMeditationLangerNameIstSichtbarUndVerschiebbar() throws { try pruefe(meditation, anzahl: 3, extra: []) }
    func testMeditationGrosseSchriftViele() throws { try pruefe(meditation, anzahl: 6, extra: grosseSchrift) }

    /// Gewohnheiten: die Liste ist auch die normale Ansicht, die letzte Zeile liegt ganz ueber „Hinzufuegen“.
    func testTrackerGrosseSchriftViele() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        let trackers = Bereich(tab: 2, paar: "zusatz-s6-bestand-zaehler.json", prefix: "tracker", reorder: "")
        launch(trackers, reset: true, delivery: try lieferung(trackers.paar, anzahl: 4), extra: grosseSchrift)
        var swipes = 0
        scroll(up: true) { swipes += 1; return swipes > 8 }
        bild("tracker-4-unten")
        let add = element("addTrackerButton")
        let last = app.cells.containing(NSPredicate(format: "label == %@", name(4))).firstMatch
        XCTAssertTrue(last.waitForExistence(timeout: 10), "Letzte Gewohnheit fehlt")
        XCTAssertLessThanOrEqual(last.frame.maxY, add.frame.minY, "Letzte Gewohnheit ragt in die Karte darunter")
    }

    private func pruefe(_ b: Bereich, anzahl: Int, extra: [String]) throws {
        continueAfterFailure = false
        app = XCUIApplication()
        launch(b, reset: true, delivery: try lieferung(b.paar, anzahl: anzahl), extra: extra)
        let before = order(b)
        XCTAssertEqual(before.last, name(anzahl), "Die Lieferung haengt hinten an")

        let toggle = element("\(b.prefix).list.editToggle")
        scroll(up: true) { toggle.isHittable }
        toggle.tap()

        let add = element("\(b.prefix).list.add")
        scroll(up: true) { add.exists && add.frame.maxY < app.frame.height * 0.9 }
        let last = element(b.reorder + before[before.count - 1])
        let previous = element(b.reorder + before[before.count - 2])
        bild("\(b.prefix)-\(anzahl)-bearbeiten")
        XCTAssertTrue(last.waitForExistence(timeout: 10), "Letzter Eintrag fehlt im Bearbeiten-Modus")
        XCTAssertLessThanOrEqual(last.frame.maxY, add.frame.minY, "Letzter Eintrag ragt in die Karte darunter")
        XCTAssertGreaterThanOrEqual(last.frame.minY, previous.frame.maxY - 1, "Zeilen ueberlappen")
        XCTAssertTrue(last.isHittable, "Letzter Eintrag ist nicht antippbar")

        let from = last.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.5))
        let to = previous.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: -0.2))
        from.press(forDuration: 1.0, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.8)
        let expected = order(b)
        XCTAssertNotEqual(expected.last, before.last, "Der letzte Eintrag liess sich nicht nach oben ziehen")
        XCTAssertEqual(Set(expected), Set(before), "Beim Ziehen darf nichts verloren gehen")

        app.terminate()
        launch(b, reset: false, delivery: nil, extra: extra)
        XCTAssertEqual(order(b), expected, "Reihenfolge nach Neustart")
    }

    private func name(_ i: Int) -> String { "Langer Name aus der Lieferung Nummer \(i)" }

    /// Die Lieferung des Paares, `anzahl`-mal mit eigener Kennung und langem Namen.
    private func lieferung(_ paar: String, anzahl: Int) throws -> String {
        let base = try ChainDelivery(paar).base()
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(base.json.utf8)) as? [String: Any])
        let item = try XCTUnwrap((json["items"] as? [[String: Any]])?.first)
        json["items"] = (1...anzahl).map { i -> [String: Any] in
            var copy = item
            copy["itemId"] = "\(base.itemId)-\(i)"
            copy["name"] = name(i)
            return copy
        }
        return String(decoding: try JSONSerialization.data(withJSONObject: json), as: UTF8.self)
    }

    private func launch(_ b: Bereich, reset: Bool, delivery: String?, extra: [String]) {
        app.launchArguments = ["enable-testing"] + (reset ? ["uitest-reset-store"] : []) + extra
        app.launchEnvironment = [:]
        if let delivery {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery
        }
        app.launch()
        app.dismissStartHealthSheetIfAny()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        app.tabBars.buttons.element(boundBy: b.tab).tap()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func order(_ b: Bereich) -> [String] {
        let probe = element("\(b.prefix).list.order")
        XCTAssertTrue(probe.waitForExistence(timeout: 20), "Reihenfolge-Pruefwert fehlt")
        return ((probe.value as? String) ?? "").split(separator: "|").map(String.init)
    }

    /// Am linken Rand ziehen, nicht auf Raedern oder Zeilen.
    private func scroll(up: Bool, bis fertig: () -> Bool) {
        for _ in 0..<25 where !fertig() {
            let low = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.7))
            let high = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.35))
            (up ? low : high).press(forDuration: 0.05, thenDragTo: up ? high : low)
        }
    }

    private func bild(_ titel: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = titel
        shot.lifetime = .keepAlways
        add(shot)
    }
}
