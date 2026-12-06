//
//  ChallengeStufenUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #175 (S7/11): Stufen nacheinander auf der Karte "Heute". Spec: DOCS/specs/features/feature-175-karte-stufen.md
//  (AC-1, AC-2, AC-3, AC-7). Aufruf: ./Scripts/run-uitests.sh ChallengeStufenUITests/<Methode>
//
//  Lieferprobe: Die Lieferung stammt aus den Beispieldateien in `Contracts/deliveries/valid/` (Inhalt, den es vorher nie gab);
//  `startDate` wird auf heute minus N Tage umgeschrieben, `itemId` und `deliveryId` tragen je Lauf ein Suffix. Eingespeist per
//  `uitest-claude-apply`. Geprueft wird ueber Kennungen und die Zahlenfolge der Kopfzeile (CI laeuft englisch), nie ueber
//  ganze Woerter. Tab-Knoepfe haben keine Kennung: positionsbasiert (2 = Tracker, 3 = Kalender).
//

import XCTest

final class ChallengeStufenUITests: XCTestCase {
    var app: XCUIApplication!
    private var itemIds: [String] = []

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        for id in itemIds {
            if app.state != .notRunning { app.terminate() }
            launch(delivery: withdrawalJSON(itemId: id), reset: false)
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
        }
        itemIds = []
        super.tearDown()
    }

    // MARK: - Lieferung aus der Beispieldatei

    private struct Delivery {
        let itemId: String
        let title: String
        let json: String
    }

    private func json(_ object: [String: Any]) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: object), as: UTF8.self)
    }

    private func dayString(offset: Int) -> String {
        let cal = Calendar.current
        let d = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: Date()))!
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    private func sampleURL(_ name: String, file: StaticString = #filePath) -> URL {
        URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/valid/\(name)").standardized
    }

    /// Lieferung der Beispieldatei, Start `daysAgo` Tage vor heute (0 = heute).
    private func makeDelivery(sample: String, daysAgo: Int = 0) throws -> Delivery {
        let data = try Data(contentsOf: sampleURL(sample))
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any], "\(sample): nicht lesbar")
        var delivery = try XCTUnwrap(root["delivery"] as? [String: Any], "Feld delivery fehlt")
        var items = try XCTUnwrap(delivery["items"] as? [[String: Any]])
        var item = items[0]
        let suffix = String(UUID().uuidString.prefix(6)).lowercased()
        let itemId = "claude.uitest-stufen-\(suffix)"
        item["itemId"] = itemId
        item["startDate"] = dayString(offset: -daysAgo)
        items[0] = item
        delivery["items"] = items
        delivery["deliveryId"] = UUID().uuidString.lowercased()
        itemIds.append(itemId)
        return Delivery(itemId: itemId, title: item["title"] as? String ?? "", json: json(delivery))
    }

    private func withdrawalJSON(itemId: String) -> String {
        json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-12-06T19:00:00Z", "why": "UI-Test Ruecknahme",
              "items": [["kind": "withdrawal", "itemId": itemId]]])
    }

    // MARK: - Start und Navigation

    private func launch(delivery: String?, reset: Bool) {
        app.launchArguments = ["enable-testing", "uitest-disk-store", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launchEnvironment = [:]
        if reset { app.launchArguments.append("uitest-reset-store") }
        if let delivery {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery
        }
        app.launch()
    }

    private func openTab(_ index: Int) {
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste fehlt")
        app.dismissHealthSheetIfAny()
        XCTAssertEqual(app.tabBars.buttons.count, 4, "Erwartet 4 Tabs")
        app.tabBars.buttons.element(boundBy: index).tap()
    }

    private func start(_ d: Delivery) {
        launch(delivery: d.json, reset: true)
        openTab(2)
    }

    private func el(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func card(_ d: Delivery) -> XCUIElement { el("challengeCard_\(d.itemId)") }

    private func inCard(_ d: Delivery, _ id: String) -> XCUIElement {
        card(d).descendants(matching: .any)[id].firstMatch
    }

    @discardableResult
    private func waitForCard(_ d: Delivery) -> XCUIElement {
        let c = card(d)
        XCTAssertTrue(c.waitForExistence(timeout: 20), "Karte challengeCard_\(d.itemId) fehlt (Lieferung angenommen?)")
        return c
    }

    private func waitUntilGone(_ element: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    /// Die Zahlen der Kopfzeile in ihrer Reihenfolge ("Stufe 2 von 3 · Tag 1 von 4" ergibt [2, 3, 1, 4]).
    private func dayLabelNumbers(_ d: Delivery) -> [Int] {
        let label = inCard(d, "challengeDayLabel")
        XCTAssertTrue(label.waitForExistence(timeout: 10), "challengeDayLabel fehlt")
        let numbers = label.label.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        return numbers
    }

    private func assertStage(_ d: Delivery, _ expected: [Int], file: StaticString = #filePath, line: UInt = #line) {
        waitForCard(d)
        XCTAssertEqual(dayLabelNumbers(d), expected, "Kopfzeile der Karte", file: file, line: line)
    }

    // MARK: - AC-1 (Lieferprobe, erster roter Test)

    /// Verhalten: Eine Lieferung "Dehnen einfuehren" (drei Stufen, nie zuvor in der App) laeuft ohne Zutun:
    /// "Heute" zeigt die Karte mit Stufe 1 von 3, Tag 1 von 3 und dem Impuls des ersten Tages.
    func testDehnenEinfuehrenZeigtStufeEinsVonDrei() throws {
        let d = try makeDelivery(sample: "challenge-dehnen-einfuehren.json")
        start(d)
        assertStage(d, [1, 3, 1, 3])
        let impulse = inCard(d, "challengeImpulseText")
        XCTAssertTrue(impulse.waitForExistence(timeout: 10), "Impuls des ersten Tages fehlt")
        XCTAssertTrue(impulse.label.contains("Waden"), "Impuls des ersten Tages weicht von der Beispieldatei ab: \(impulse.label)")
    }

    // MARK: - AC-2

    /// Verhalten: Am 4. Tag (Start vor 3 Tagen) beginnt Stufe 2 von 3, Tag 1 von 4.
    func testStufeZweiAmVierenTag() throws {
        let d = try makeDelivery(sample: "challenge-dehnen-einfuehren.json", daysAgo: 3)
        start(d)
        assertStage(d, [2, 3, 1, 4])
    }

    // MARK: - AC-3

    /// Verhalten: "Meditation einueben" (7/7/14 Tage) zeigt am 8. Tag Stufe 2 von 3, Tag 1 von 7.
    func testMeditationEinuebenAmAchtenTag() throws {
        let d = try makeDelivery(sample: "challenge-meditation-einueben.json", daysAgo: 7)
        start(d)
        assertStage(d, [2, 3, 1, 7])
    }

    // MARK: - AC-7

    /// Verhalten: In Stufe 2 hat das Menue der Karte nur "Challenge beenden" (keine Stufen anlegen oder aendern);
    /// nach dem Beenden ist die Karte aus "Heute" und aus der Gewohnheitsleiste verschwunden.
    func testChallengeInStufeZweiBeenden() throws {
        let d = try makeDelivery(sample: "challenge-dehnen-einfuehren.json", daysAgo: 3)
        start(d)
        assertStage(d, [2, 3, 1, 4])

        let menu = el("challengeMenu_\(d.itemId)")
        XCTAssertTrue(menu.waitForExistence(timeout: 10), "Menue fehlt an der Karte")
        menu.tap()
        let entry = app.buttons["Challenge beenden"].firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 10), "Eintrag 'Challenge beenden' fehlt")
        let entryPredicate = NSPredicate(format: "label == 'Challenge beenden'")
        let asCollection = app.collectionViews.containing(entryPredicate).firstMatch
        let asMenu = app.menus.firstMatch
        XCTAssertTrue(asMenu.waitForExistence(timeout: 3) || asCollection.waitForExistence(timeout: 5),
                      "Geoeffnetes Menue weder als menu noch als Liste im Baum")
        let opened = asMenu.exists ? asMenu : asCollection
        let entries = asMenu.exists ? max(opened.buttons.count, opened.menuItems.count) : opened.cells.count
        XCTAssertEqual(entries, 1, "Menue darf genau einen Eintrag haben (kein Anlegen oder Aendern von Stufen)")

        entry.tap()
        let confirm = app.questionButton("Beenden")
        XCTAssertNotNil(confirm, "Roter Knopf 'Beenden' fehlt in der Rueckfrage")
        confirm?.tap()
        XCTAssertTrue(waitUntilGone(card(d)), "Karte muss nach dem Beenden weg sein")

        openTab(3)
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'calendar.day.'"))
            .firstMatch.waitForExistence(timeout: 15), "Kalender nicht geladen")
        let stripCards = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier == 'calendar.habit.card' AND label CONTAINS %@", d.title))
        XCTAssertEqual(stripCards.count, 0, "Challenge darf nicht in der Gewohnheitsleiste stehen")
    }
}
