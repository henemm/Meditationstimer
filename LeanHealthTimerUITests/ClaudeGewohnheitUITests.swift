//
//  ClaudeGewohnheitUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #65 Runde 1: Gewohnheiten von Claude erscheinen ohne Kennzeichen und bleiben nach der Ruecknahme.
//  Spec: docs/specs/features/feature-65-gewohnheiten-von-claude.md (AC-11, AC-12).
//  Aufruf: ./Scripts/run-uitests.sh ClaudeGewohnheitUITests/<Methode>
//
//  Die Lieferung kommt ueber den DEBUG-Testeinstieg: Startargument `uitest-claude-apply`, Umgebungsvariable
//  `UITEST_CLAUDE_DELIVERY` (JSON-Text). Gewohnheiten liegen in SwiftData; damit sie einen Neustart ueberstehen,
//  laeuft der Test mit `uitest-disk-store` (erster Start mit `uitest-reset-store`, zweiter ohne).
//  Name, itemId und deliveryId tragen je Lauf ein Suffix. Tab-Knoepfe haben keine Kennung: positionsbasiert (2 = Tracker).
//

import XCTest

final class ClaudeGewohnheitUITests: XCTestCase {
    var app: XCUIApplication!
    private var itemIds: [String] = []

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        // Rest-Gewohnheiten loesen (eine bereits erfolgte Ruecknahme ist ohne Wirkung); der Wegwerf-Store
        // verschwindet ohnehin mit `uitest-reset-store` beim naechsten Lauf.
        for id in itemIds {
            if app.state != .notRunning { app.terminate() }
            launch(delivery: withdrawalJSON(itemId: id), resetStore: false)
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
        }
        itemIds = []
        super.tearDown()
    }

    // MARK: - Lieferungen

    private struct Names {
        let suffix: String
        var itemId: String { "claude.uitest-gewohnheit-\(suffix)" }
        var name: String { "UITest Gewohnheit \(suffix)" }
    }

    private func makeNames() -> Names {
        let names = Names(suffix: String(UUID().uuidString.prefix(6)).lowercased())
        itemIds.append(names.itemId)
        return names
    }

    private func json(_ object: [String: Any]) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: object), as: UTF8.self)
    }

    private func trackerDeliveryJSON(_ names: Names) -> String {
        json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-11-30T10:15:00Z", "why": "UI-Test Gewohnheit",
              "items": [["kind": "tracker", "itemId": names.itemId, "revision": 1, "name": names.name,
                         "symbol": "💧", "type": "good", "mode": "counter", "dailyGoal": 6]]])
    }

    private func withdrawalJSON(itemId: String) -> String {
        json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-11-30T11:15:00Z", "why": "UI-Test Ruecknahme",
              "items": [["kind": "withdrawal", "itemId": itemId]]])
    }

    // MARK: - Start und Tracker-Tab

    private func launch(delivery: String, resetStore: Bool) {
        app.launchArguments = ["enable-testing", "uitest-disk-store", "uitest-claude-apply",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        if resetStore { app.launchArguments.append("uitest-reset-store") }
        app.launchEnvironment = ["UITEST_CLAUDE_DELIVERY": delivery]
        app.launch()
    }

    private func openTrackerTab() {
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste fehlt")
        app.dismissHealthSheetIfAny()
        XCTAssertEqual(app.tabBars.buttons.count, 4, "Erwartet 4 Tabs")
        app.tabBars.buttons.element(boundBy: 2).tap()
    }

    /// Sucht den Namen der Gewohnheit als Text in der Tracker-Liste, scrollt ihn ins Bild.
    private func assertHabitVisible(_ name: String, _ ctx: String) {
        let text = app.staticTexts[name]
        XCTAssertTrue(text.waitForExistence(timeout: 20), "Gewohnheit \(name) nicht in der Tracker-Liste \(ctx)")
        for _ in 0..<8 where !text.isHittable { app.swipeUp() }
        XCTAssertTrue(text.isHittable, "Gewohnheit \(name) liegt nicht im sichtbaren Bereich \(ctx)")
    }

    // MARK: - AC-11

    /// Verhalten (AC-11): Given eine eingespeiste Lieferung mit einer Gewohnheit, When die Tracker-Liste geoeffnet wird,
    /// Then steht die Gewohnheit mit ihrem Namen da, und nirgends steht "von Claude" (DE/EN).
    func testGelieferteGewohnheitErscheintOhneKennzeichen() throws {
        let names = makeNames()
        launch(delivery: trackerDeliveryJSON(names), resetStore: true)
        openTrackerTab()
        assertHabitVisible(names.name, "nach Lieferung")

        let marker = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'von Claude' OR label CONTAINS 'from Claude'"))
        XCTAssertEqual(marker.count, 0, "Die Gewohnheit darf kein Kennzeichen 'von Claude' tragen")
    }

    // MARK: - AC-12

    /// Verhalten (AC-12): Given die gelieferte Gewohnheit, When ein zweiter Start (ohne Reset) die Ruecknahme liefert,
    /// Then ist die Gewohnheit weiter in der Tracker-Liste, mit demselben Namen.
    func testGewohnheitBleibtNachRuecknahmeSichtbar() throws {
        let names = makeNames()
        launch(delivery: trackerDeliveryJSON(names), resetStore: true)
        openTrackerTab()
        assertHabitVisible(names.name, "vor Ruecknahme")
        app.terminate()

        launch(delivery: withdrawalJSON(itemId: names.itemId), resetStore: false)
        openTrackerTab()
        assertHabitVisible(names.name, "nach Ruecknahme")
    }
}
