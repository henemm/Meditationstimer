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

    // MARK: - #233 Schnitt 1, Bestand `tracker_create` am Bildschirm (AC-G16, E8)
    //
    // Die Statusanzeige jeder Gewohnheit traegt die Kennung `trackerStatus_<mode>` (`<mode>` = Rohwert des Modus aus der
    // Lieferung: counter, yesNo, levels, awareness, avoidance). Die Zeile wird ueber den gelieferten Namen gefunden; die
    // Statusanzeige ist die Kennung, die in der Hoehe am naechsten zum Namen steht. Zahlen werden aus Beschriftung und Wert
    // gelesen, nie ein fester deutscher Text (CI laeuft englisch).

    private func bestandDeliveryJSON(_ names: Names, extra: [String: Any]) -> String {
        var item: [String: Any] = ["kind": "tracker", "itemId": names.itemId, "revision": 1, "name": names.name, "symbol": "💧"]
        item.merge(extra) { _, new in new }
        return json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
                     "createdAt": "2026-12-07T10:15:00Z", "why": "UI-Test Bestand", "items": [item]])
    }

    /// Statusanzeige der Zeile mit dem Namen: Kennung und Text (Beschriftung und Wert), `nil` samt Meldung, wenn keine steht.
    private func statusOfRow(named name: String, mode: String) -> (identifier: String, text: String)? {
        let nameText = app.staticTexts[name]
        let all = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'trackerStatus_'"))
        guard all.count > 0 else {
            XCTFail("Keine Statusanzeige (trackerStatus_*) im Reiter; erwartet trackerStatus_\(mode) neben \(name)")
            return nil
        }
        let row = nameText.frame.midY
        var best: XCUIElement?
        var bestDistance = CGFloat.greatestFiniteMagnitude
        for i in 0..<all.count {
            let candidate = all.element(boundBy: i)
            let distance = abs(candidate.frame.midY - row)
            if distance < bestDistance { best = candidate; bestDistance = distance }
        }
        guard let status = best, bestDistance < 80 else {
            XCTFail("Keine Statusanzeige in der Zeile von \(name) (naechste \(bestDistance) Punkte entfernt)")
            return nil
        }
        let value = status.value as? String ?? ""
        return (status.identifier, status.label + " " + value)
    }

    private func numbers(in text: String) -> [Int] { text.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) } }

    /// Liefert die Gewohnheit, oeffnet die Tracker-Liste und gibt die Statusanzeige ihrer Zeile zurueck.
    private func deliverAndReadStatus(mode: String, extra: [String: Any]) -> (identifier: String, text: String)? {
        let names = makeNames()
        launch(delivery: bestandDeliveryJSON(names, extra: extra), resetStore: true)
        openTrackerTab()
        assertHabitVisible(names.name, "nach Lieferung (Modus \(mode))")
        return statusOfRow(named: names.name, mode: mode)
    }

    /// Verhalten: Eine Ja/Nein-Gewohnheit zeigt ihre Statusanzeige mit der Kennung `trackerStatus_yesNo`.
    func testBestandJaNeinZeigtStatus() throws {
        let status = try XCTUnwrap(deliverAndReadStatus(mode: "yesNo", extra: ["type": "good", "mode": "yesNo"]))
        XCTAssertEqual(status.identifier, "trackerStatus_yesNo", "Kennung der Statusanzeige")
        XCTAssertFalse(status.text.trimmingCharacters(in: .whitespaces).isEmpty, "Statusanzeige ist leer")
    }

    /// Verhalten: Eine Gewohnheit mit Stufen zeigt ihre Statusanzeige mit der Kennung `trackerStatus_levels`.
    func testBestandStufenZeigtStatus() throws {
        let levels: [[String: Any]] = [["name": "Ruhig", "icon": "✅", "effect": "success"],
                                       ["name": "Unruhig", "icon": "⚠️", "effect": "needsGrace"],
                                       ["name": "Schwer", "icon": "🔥", "effect": "breaksStreak"]]
        let status = try XCTUnwrap(deliverAndReadStatus(mode: "levels", extra: ["type": "good", "mode": "levels", "levels": levels]))
        XCTAssertEqual(status.identifier, "trackerStatus_levels", "Kennung der Statusanzeige")
    }

    /// Verhalten: Eine Bewusstseins-Gewohnheit (Saboteur) zeigt ihre Statusanzeige mit `trackerStatus_awareness`
    /// und ohne Eintrag den Zaehler 0.
    func testBestandBewusstseinZeigtStatus() throws {
        let status = try XCTUnwrap(deliverAndReadStatus(mode: "awareness", extra: ["type": "saboteur", "mode": "awareness"]))
        XCTAssertEqual(status.identifier, "trackerStatus_awareness", "Kennung der Statusanzeige")
        XCTAssertTrue(numbers(in: status.text).contains(0), "Ohne Eintrag erwartet 0 bemerkt, Anzeige: '\(status.text)'")
    }

    /// Verhalten: Eine Vermeiden-Gewohnheit (Saboteur) zeigt ihre Statusanzeige mit `trackerStatus_avoidance`
    /// und ohne Eintrag die Serie 0.
    func testBestandVermeidenZeigtStatus() throws {
        let status = try XCTUnwrap(deliverAndReadStatus(mode: "avoidance", extra: ["type": "saboteur", "mode": "avoidance"]))
        XCTAssertEqual(status.identifier, "trackerStatus_avoidance", "Kennung der Statusanzeige")
        XCTAssertTrue(numbers(in: status.text).contains(0), "Ohne Eintrag erwartet 0 Tage, Anzeige: '\(status.text)'")
    }

    /// Verhalten: Ein Zaehler mit `dailyGoal` 6 zeigt Stand 0 und Tagesziel 6 in der Statusanzeige (`trackerStatus_counter`).
    func testBestandTagesZielZeigtZaehlerStand() throws {
        let status = try XCTUnwrap(deliverAndReadStatus(mode: "counter", extra: ["type": "good", "mode": "counter", "dailyGoal": 6]))
        XCTAssertEqual(status.identifier, "trackerStatus_counter", "Kennung der Statusanzeige")
        let found = numbers(in: status.text)
        XCTAssertTrue(found.contains(6), "Tagesziel 6 fehlt in der Statusanzeige: '\(status.text)'")
        XCTAssertTrue(found.contains(0), "Zaehlerstand 0 fehlt in der Statusanzeige: '\(status.text)'")
    }

    /// Verhalten: Vier gelieferte Stufen erscheinen als Zahl 4 in der Statusanzeige (`trackerStatus_levels`).
    func testBestandStufenZahlZeigtAnzahl() throws {
        let levels: [[String: Any]] = [["name": "Eins", "icon": "1️⃣", "effect": "success"],
                                       ["name": "Zwei", "icon": "2️⃣", "effect": "success"],
                                       ["name": "Drei", "icon": "3️⃣", "effect": "needsGrace"],
                                       ["name": "Vier", "icon": "4️⃣", "effect": "breaksStreak"]]
        let status = try XCTUnwrap(deliverAndReadStatus(mode: "levels", extra: ["type": "good", "mode": "levels", "levels": levels]))
        XCTAssertEqual(status.identifier, "trackerStatus_levels", "Kennung der Statusanzeige")
        XCTAssertTrue(numbers(in: status.text).contains(4), "Die Zahl der Stufen (4) fehlt in der Statusanzeige: '\(status.text)'")
    }
}
