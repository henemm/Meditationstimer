//
//  ChallengeBeendenUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #210 (S3/11): Challenge beenden. Spec: DOCS/specs/features/feature-210-loeschen-beenden.md (AC-1, AC-2, AC-4, AC-10).
//  Aufruf: ./Scripts/run-uitests.sh ChallengeBeendenUITests/<Methode>
//
//  Lieferprobe: Die Lieferung stammt aus der Beispieldatei `Contracts/deliveries/valid/challenge-handy-essen.json`
//  (Inhalt, den es vorher nie gab); `startDate` wird auf heute umgeschrieben, `itemId` und `deliveryId` tragen je Lauf ein
//  Suffix. Eingespeist per `uitest-claude-apply`, Neustart mit `uitest-disk-store` ohne erneute Lieferung.
//  Tab-Knoepfe haben keine Kennung: positionsbasiert (2 = Tracker, 3 = Kalender).
//

import XCTest

final class ChallengeBeendenUITests: XCTestCase {
    var app: XCUIApplication!
    private var itemIds: [String] = []

    private let title = "Handy beim Essen weg"
    private let questionMessage = "Die Karte verschwindet aus „Heute“. Bisherige Tage bleiben im Kalender."

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        // Rest-Challenges loesen (eine bereits erfolgte Ruecknahme oder ein Beenden ist ohne Wirkung).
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

    private func json(_ object: [String: Any]) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: object), as: UTF8.self)
    }

    private func dayString(offset: Int) -> String {
        let cal = Calendar.current
        let d = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: Date()))!
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    private func sampleURL(file: StaticString = #filePath) -> URL {
        URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/valid/challenge-handy-essen.json").standardized
    }

    /// Lieferung der Beispieldatei mit je Lauf eindeutiger Kennung und Start `startOffset` Tage ab heute.
    private func makeDelivery(startOffset: Int = 0) throws -> (itemId: String, json: String) {
        let data = try Data(contentsOf: sampleURL())
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any], "Beispieldatei nicht lesbar")
        var delivery = try XCTUnwrap(root["delivery"] as? [String: Any], "Feld delivery fehlt")
        var items = try XCTUnwrap(delivery["items"] as? [[String: Any]])
        var item = items[0]
        let suffix = String(UUID().uuidString.prefix(6)).lowercased()
        let itemId = "claude.uitest-handy-\(suffix)"
        item["itemId"] = itemId
        item["startDate"] = dayString(offset: startOffset)
        items[0] = item
        delivery["items"] = items
        delivery["deliveryId"] = UUID().uuidString.lowercased()
        itemIds.append(itemId)
        return (itemId, json(delivery))
    }

    private func withdrawalJSON(itemId: String) -> String {
        json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-12-05T16:00:00Z", "why": "UI-Test Ruecknahme",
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

    private func start(_ d: (itemId: String, json: String)) {
        launch(delivery: d.json, reset: true)
        openTab(2)
    }

    private func el(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func card(_ id: String) -> XCUIElement { el("challengeCard_\(id)") }

    private func waitUntilGone(_ element: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    @discardableResult
    private func waitForCard(_ id: String) -> XCUIElement {
        let c = card(id)
        XCTAssertTrue(c.waitForExistence(timeout: 20), "Karte challengeCard_\(id) fehlt (Lieferung angenommen?)")
        return c
    }

    /// Menue der Karte oeffnen und "Challenge beenden" waehlen; danach steht die Rueckfrage da.
    private func openEndQuestion(_ id: String) {
        let menu = el("challengeMenu_\(id)")
        XCTAssertTrue(menu.waitForExistence(timeout: 10), "Menue challengeMenu_\(id) fehlt an der Karte")
        XCTAssertTrue(menu.isHittable, "Menue ist nicht antippbar")
        menu.tap()
        let entry = app.buttons["Challenge beenden"].firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 10), "Menueeintrag 'Challenge beenden' fehlt")
        entry.tap()
        XCTAssertTrue(app.staticTexts["„\(title)“ beenden?"].waitForExistence(timeout: 10), "Rueckfrage erscheint nicht")
    }

    // MARK: - AC-1 (Lieferprobe, erster roter Test)

    /// Verhalten: Eine von Claude gelieferte Challenge laeuft in "Heute"; Menue "…" -> "Challenge beenden" -> "Beenden"
    /// nimmt die Karte weg, auch nach einem Neustart ohne erneute Lieferung. Die Gewohnheitsleiste zeigt sie nie.
    func testChallengeBeendenUndNeustart() throws {
        let d = try makeDelivery()
        start(d)
        waitForCard(d.itemId)
        openEndQuestion(d.itemId)

        let confirm = app.questionButton("Beenden")
        XCTAssertNotNil(confirm, "Roter Knopf 'Beenden' fehlt in der Rueckfrage")
        confirm?.tap()

        XCTAssertTrue(waitUntilGone(card(d.itemId)), "Karte muss nach dem Beenden weg sein")
        XCTAssertFalse(el("challengeMenu_\(d.itemId)").exists, "Menue darf mit der Karte verschwinden")

        // Gewohnheitsleiste (Kalender-Reiter): kein Eintrag fuer die Challenge (Abwesenheit, nie vorhanden)
        openTab(3)
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'calendar.day.'"))
            .firstMatch.waitForExistence(timeout: 15), "Kalender nicht geladen")
        let stripCards = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier == 'calendar.habit.card' AND label CONTAINS %@", title))
        XCTAssertEqual(stripCards.count, 0, "Challenge darf nicht in der Gewohnheitsleiste stehen")

        // Neustart ohne erneute Lieferung und ohne Zuruecksetzen: die Karte bleibt weg
        app.terminate()
        launch(delivery: nil, reset: false)
        openTab(2)
        XCTAssertTrue(app.staticTexts["Tracker"].firstMatch.waitForExistence(timeout: 20), "Tracker-Reiter nicht offen")
        XCTAssertFalse(card(d.itemId).waitForExistence(timeout: 5), "Karte darf nach dem Neustart nicht zurueckkommen")
        XCTAssertFalse(el("challengeTodaySection").exists, "Ohne Challenge keine Ueberschrift Heute")
    }

    // MARK: - AC-2

    /// Verhalten: Die Rueckfrage nennt Titel, Text und roten Knopf wörtlich; Tippen daneben aendert nichts:
    /// die Karte bleibt, auch nach einem Neustart.
    func testRueckfrageAbbrechenLaesstKarteStehen() throws {
        let d = try makeDelivery()
        start(d)
        waitForCard(d.itemId)
        openEndQuestion(d.itemId)

        XCTAssertTrue(app.staticTexts[questionMessage].waitForExistence(timeout: 5), "Text der Rueckfrage fehlt oder weicht ab")
        XCTAssertNotNil(app.questionButton("Beenden"), "Knopf 'Beenden' fehlt in der Rueckfrage")

        app.dismissQuestionBubble()
        XCTAssertTrue(waitUntilGone(app.staticTexts["„\(title)“ beenden?"]), "Rueckfrage bleibt nach dem Abbruch")
        XCTAssertTrue(card(d.itemId).exists, "Karte muss nach Abbruch stehen bleiben")
        XCTAssertTrue(el("challengeMenu_\(d.itemId)").isHittable, "Menue muss weiter bedienbar sein")

        app.terminate()
        launch(delivery: nil, reset: false)
        openTab(2)
        XCTAssertTrue(card(d.itemId).waitForExistence(timeout: 20), "Karte muss nach dem Neustart noch da sein")
    }

    /// Verhalten: Auch eine angekuendigte (noch nicht gestartete) Challenge hat das Menue "…" mit "Challenge beenden".
    func testMenuAuchBeiAngekuendigterChallenge() throws {
        let d = try makeDelivery(startOffset: 3)
        start(d)
        waitForCard(d.itemId)
        XCTAssertTrue(el("challengeStartsOn").waitForExistence(timeout: 10) || card(d.itemId).descendants(matching: .any)["challengeStartsOn"].exists,
                      "Vorbedingung: Karte zeigt 'Startet am'")
        openEndQuestion(d.itemId)
        app.questionButton("Beenden")?.tap()
        XCTAssertTrue(waitUntilGone(card(d.itemId)), "Angekuendigte Challenge laesst sich beenden")
    }

    // MARK: - AC-4

    /// Verhalten: Ein heute abgeschlossener Challenge-Tag bleibt nach dem Beenden im Kalender sichtbar (mit Notiz).
    func testVergangenerTagBleibtImKalenderNachBeenden() throws {
        let d = try makeDelivery()
        start(d)
        waitForCard(d.itemId)

        // Tag abschliessen (Blatt mit Notiz)
        let complete = card(d.itemId).descendants(matching: .any)["challengeCompleteButton"].firstMatch
        XCTAssertTrue(complete.waitForExistence(timeout: 10), "Abschliessen fehlt")
        complete.tap()
        let note = el("challengeSheetNote")
        XCTAssertTrue(note.waitForExistence(timeout: 10), "Notizfeld fehlt")
        note.tap()
        note.typeText("Beim Mittag ohne Handy.")
        el("challengeSheetConfirm").tap()
        XCTAssertTrue(card(d.itemId).descendants(matching: .any)["challengeDoneState"].waitForExistence(timeout: 10), "Erledigt fehlt")

        // Beenden
        openEndQuestion(d.itemId)
        app.questionButton("Beenden")?.tap()
        XCTAssertTrue(waitUntilGone(card(d.itemId)), "Karte muss weg sein")

        // Kalender: heutiger Tag zeigt weiter den Eintrag samt Notiz
        openTab(3)
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = Calendar.current.timeZone
        f.dateFormat = "yyyy-MM-dd"
        let cell = el("calendar.day.\(f.string(from: Date()))")
        XCTAssertTrue(cell.waitForExistence(timeout: 15), "Tageszelle fehlt")
        cell.tap()
        let shownNote = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'dayDetail.habitNote.'")).firstMatch
        XCTAssertTrue(shownNote.waitForExistence(timeout: 10), "Eintrag des Challenge-Tages fehlt im Kalender nach dem Beenden")
        XCTAssertEqual(shownNote.label, "Beim Mittag ohne Handy.")
    }

    // MARK: - AC-10

    /// Verhalten: Das Menue der Karte hat genau einen Eintrag, "Challenge beenden" (keine Verwaltung, kein Bearbeiten).
    func testKarteHatNurBeendenImMenue() throws {
        let d = try makeDelivery()
        start(d)
        waitForCard(d.itemId)
        let menu = el("challengeMenu_\(d.itemId)")
        XCTAssertTrue(menu.waitForExistence(timeout: 10), "Menue fehlt an der Karte")
        menu.tap()
        XCTAssertTrue(app.buttons["Challenge beenden"].firstMatch.waitForExistence(timeout: 10), "Eintrag 'Challenge beenden' fehlt")

        // iOS 27: das geoeffnete Menue steht als CollectionView mit Cells im Baum, nicht als Menu.
        // Beide Darstellungen zulassen; Container ueber das Label des Eintrags finden.
        let entryPredicate = NSPredicate(format: "label == 'Challenge beenden'")
        let asCollection = app.collectionViews.containing(entryPredicate).firstMatch
        let asMenu = app.menus.firstMatch
        XCTAssertTrue(asMenu.waitForExistence(timeout: 3) || asCollection.waitForExistence(timeout: 5),
                      "Geoeffnetes Menue weder als menu noch als Liste mit 'Challenge beenden' im Baum")
        let opened = asMenu.exists ? asMenu : asCollection
        let entries = asMenu.exists
            ? max(opened.buttons.count, opened.menuItems.count)
            : opened.cells.count
        XCTAssertEqual(entries, 1, "Menue darf genau einen Eintrag haben")
        for other in ["Bearbeiten", "Löschen", "Hinzufügen", "Neu starten"] {
            XCTAssertFalse(opened.buttons[other].exists, "Unerwarteter Eintrag \(other)")
        }
        app.dismissQuestionBubble()
    }
}
