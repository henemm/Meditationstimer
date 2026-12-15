//
//  ErinnerungSchalterNeuinstallationUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #285: Erinnerungs-Schalter nach Neuinstallation (AC-1 bis AC-4, AC-6, AC-7, AC-11).
//  Spec: DOCS/specs/bugfix/erinnerung-schalter-neuinstallation.md (Test Plan, UI).
//  Aufruf (nur auf frischem Simulator, jede Methode einzeln, weil ein Lauf = ein geleerter Simulator):
//    Scripts/uitest-neuer-simulator.sh ErinnerungSchalterNeuinstallationUITests/<Methode>
//
//  Start ohne `uitest-notifications-diag` und ohne `uitest-reminders-list` (beide holen das Mitteilungsrecht bzw.
//  schalten die Liste frei und verdeckten den Fehler). Nur Schritt 3 von AC-7 nutzt `uitest-notifications-diag`.
//  Neu vorausgesetzte Kennung: `reminders.enableToggle` (Hauptschalter). Bestehend: `settings.smartReminders`,
//  `reminder.diag.pending`. Banner-Titel ueber UITestCatalog (Schluessel "Permission notes", neu in Localizable.xcstrings).
//  Systemknoepfe (Springboard-Alert) ueber Position: erster Knopf = nicht erlauben, zweiter = erlauben (jede Sprache).
//

import XCTest

final class ErinnerungSchalterNeuinstallationUITests: XCTestCase {
    var app: XCUIApplication!
    private let zazen2000 = "vertrag/s10b-zazen-25-2000.json"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    // MARK: - Hilfen

    private typealias Json = [String: Any]

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private var toggle: XCUIElement { element("reminders.enableToggle") }

    private func launch(_ extra: [String] = [], delivery: String? = nil) {
        app.launchArguments = ["enable-testing"] + extra
        app.launchEnvironment = [:]
        if let delivery {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery
        }
        app.launch()
    }

    /// Health-Startblatt des frischen Simulators ablehnen (Mitteilungsfrage kommt erst beim Einschalten).
    private func startAndDenyHealth() {
        app.dismissHealthSheetIfAny()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "App startet nicht")
    }

    private func openSmartReminders() {
        openSettings()
        tapSmartRemindersRow()
    }

    private func openSettings() {
        let gear = app.buttons["gearshape"]
        XCTAssertTrue(gear.waitForExistence(timeout: 30), "Einstellungen-Knopf fehlt")
        gear.tap()
    }

    /// Zeile im bereits offenen Einstellungs-Blatt antippen (nicht ueber das Zahnrad dahinter).
    private func tapSmartRemindersRow() {
        let link = element("settings.smartReminders")
        for _ in 0..<10 where !link.exists { app.swipeUp() }
        XCTAssertTrue(link.waitForExistence(timeout: 10), "Zeile settings.smartReminders fehlt")
        for _ in 0..<8 where !link.isHittable { app.swipeUp() }
        link.tap()
        XCTAssertTrue(app.switches.firstMatch.waitForExistence(timeout: 15), "Smart-Reminders-Seite oeffnet nicht")
    }

    /// Systemfrage Mitteilungen: erster Knopf lehnt ab, zweiter erlaubt (in jeder Sprache).
    private func answerNotificationQuestion(allow: Bool, file: StaticString = #filePath, line: UInt = #line) {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let alert = springboard.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 15), "Systemfrage fuer Mitteilungen erscheint nicht", file: file, line: line)
        XCTAssertEqual(alert.buttons.count, 2, "Systemfrage hat nicht zwei Knoepfe", file: file, line: line)
        alert.buttons.element(boundBy: allow ? 1 : 0).tap()
        // AC-8: Nach der Antwort stellt die App die Health-Anfrage; das Blatt ablehnen, bevor weitergeprueft wird.
        app.dismissHealthSheetIfAny()
    }

    private func waitValue(_ el: XCUIElement, _ expected: String, timeout: TimeInterval = 15) -> Bool {
        let p = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", expected), object: el)
        return XCTWaiter().wait(for: [p], timeout: timeout) == .completed
    }

    private func assertToggleEnabledOffThenTap(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(toggle.waitForExistence(timeout: 15), "Schalter reminders.enableToggle fehlt", file: file, line: line)
        XCTAssertTrue(toggle.isEnabled, "Schalter ist gesperrt (AC-1)", file: file, line: line)
        XCTAssertEqual(toggle.value as? String, "0", "Schalter steht nicht auf aus (AC-1)", file: file, line: line)
        // Der Tipp in die Mitte der Zeile schaltet nicht um; den inneren Schalter treffen.
        let knopf = toggle.switches.firstMatch
        (knopf.exists ? knopf : toggle).tap()
    }

    private func file(_ relativePath: String, file: StaticString = #filePath) throws -> Json {
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries").standardized.appendingPathComponent(relativePath)
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: try Data(contentsOf: url)) as? Json)
        return try XCTUnwrap(root["delivery"] as? Json, "\(relativePath): delivery fehlt")
    }

    // MARK: - Tests

    /// Verhalten (AC-1, AC-2): Frisch installiert ist der Schalter frei und aus; Antippen zeigt die Systemfrage,
    /// nach "Erlauben" bleibt er an, obwohl Health fehlt.
    func testSchalterFreiUndFrageErscheint() throws {
        launch(["uitest-reset-store"])
        startAndDenyHealth()
        openSmartReminders()
        assertToggleEnabledOffThenTap()
        answerNotificationQuestion(allow: true)
        XCTAssertTrue(waitValue(toggle, "1"), "Schalter bleibt nach Erlauben nicht an (AC-2)")
    }

    /// Verhalten (AC-11): Schalter ist gespeichert an (z. B. Wiederherstellung auf neuem iPhone), das Mitteilungsrecht
    /// wurde aber nie erfragt: Beim Oeffnen der Erinnerungsseite erscheint die Systemfrage von selbst, ohne Tipp auf den
    /// Schalter. Nach "Erlauben" bleibt der Schalter an und die Liste ist sichtbar.
    /// Das Startargument `-smartRemindersEnabled YES` ueberlagert UserDefaults und stellt "gespeichert an" nach.
    func testGespeichertAnOhneRechtFragtBeimOeffnen() throws {
        launch(["uitest-reset-store", "-smartRemindersEnabled", "YES"])
        startAndDenyHealth()
        openSmartReminders()
        // Bewusst kein Tipp auf den Schalter: die Frage muss von selbst kommen (AC-11).
        answerNotificationQuestion(allow: true)
        XCTAssertTrue(waitValue(toggle, "1"), "Schalter bleibt nach Erlauben nicht an (AC-11)")
        let listTitle = UITestCatalog.text("Reminders")
        let listHeader = app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", listTitle)).firstMatch
        for _ in 0..<4 where !listHeader.exists { app.swipeUp() }
        XCTAssertTrue(listHeader.waitForExistence(timeout: 10), "Liste der Erinnerungen '\(listTitle)' fehlt nach Erlauben (AC-11)")
    }

    /// Verhalten (AC-4): "Nicht erlauben" in der Systemfrage schaltet den Schalter wieder aus.
    func testAblehnenSchaltetAus() throws {
        launch(["uitest-reset-store"])
        startAndDenyHealth()
        openSmartReminders()
        assertToggleEnabledOffThenTap()
        answerNotificationQuestion(allow: false)
        XCTAssertTrue(waitValue(toggle, "0"), "Schalter geht nach Ablehnen nicht aus (AC-4)")
        XCTAssertTrue(toggle.isEnabled, "Schalter bleibt nach Ablehnen bedienbar")
    }

    /// Verhalten (AC-3, AC-6): Mitteilungen erlaubt, Health abgelehnt: Schalter bleibt an, Hinweis-Banner mit neuem Titel.
    func testHealthAbgelehntSchalterBleibtAnMitHinweis() throws {
        launch(["uitest-reset-store"])
        startAndDenyHealth()
        openSmartReminders()
        assertToggleEnabledOffThenTap()
        answerNotificationQuestion(allow: true)
        XCTAssertTrue(waitValue(toggle, "1"), "Schalter bleibt nach Erlauben nicht an")

        // Neupruefung: Seite verlassen und neu oeffnen
        // Das Einstellungs-Blatt bleibt nach "Zurueck" offen: Zeile dort wieder antippen, nicht das Zahnrad dahinter.
        app.navigationBars.buttons.firstMatch.tap()
        tapSmartRemindersRow()
        XCTAssertTrue(toggle.waitForExistence(timeout: 15), "Schalter fehlt nach Neuoeffnen")
        XCTAssertTrue(waitValue(toggle, "1"), "Schalter bleibt nach Neuoeffnen nicht an (AC-3)")

        // AC-3: Die Liste der Erinnerungen ist sichtbar (keine Kennung vorhanden: Abschnittsueberschrift aus dem Katalog)
        let listTitle = UITestCatalog.text("Reminders")
        let listHeader = app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", listTitle)).firstMatch
        for _ in 0..<4 where !listHeader.exists { app.swipeUp() }
        XCTAssertTrue(listHeader.waitForExistence(timeout: 10), "Liste der Erinnerungen '\(listTitle)' fehlt nach Neuoeffnen (AC-3)")

        let title = UITestCatalog.text("Permission notes")
        let banner = app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", title)).firstMatch
        for _ in 0..<4 where !banner.exists { app.swipeUp() }
        XCTAssertTrue(banner.waitForExistence(timeout: 10), "Hinweis-Banner '\(title)' fehlt (AC-6)")

        // AC-3 (Vordergrund): App in den Hintergrund und zurueck; Schalter bleibt an, auch nach der asynchronen Neupruefung.
        XCUIDevice.shared.press(.home)
        let imHintergrund = NSPredicate(format: "state == %d OR state == %d",
                                        XCUIApplication.State.runningBackground.rawValue,
                                        XCUIApplication.State.runningBackgroundSuspended.rawValue)
        XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: imHintergrund, object: app)], timeout: 15),
                       .completed, "App geht nicht in den Hintergrund (AC-3, Vordergrund)")
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 15), "App kommt nicht in den Vordergrund (AC-3, Vordergrund)")
        XCTAssertTrue(toggle.waitForExistence(timeout: 15), "Schalter fehlt nach Rueckkehr (AC-3, Vordergrund)")
        for _ in 0..<6 where !toggle.isHittable { app.swipeDown() }
        XCTAssertEqual(toggle.value as? String, "1", "Schalter nicht mehr an nach Rueckkehr (AC-3, Vordergrund)")
        let faelltAus = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "0"), object: toggle)
        faelltAus.isInverted = true
        XCTAssertEqual(XCTWaiter().wait(for: [faelltAus], timeout: 5), .completed,
                       "Schalter geht nach der Neupruefung aus (AC-3, Vordergrund)")
        let kopf = app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", listTitle)).firstMatch
        for _ in 0..<4 where !kopf.exists { app.swipeUp() }
        XCTAssertTrue(kopf.waitForExistence(timeout: 10), "Liste der Erinnerungen fehlt nach Rueckkehr (AC-3, Vordergrund)")
    }

    /// Verhalten (AC-7): Claude-Erinnerung ist nach Neuinstallation beim System angemeldet. Ablauf wie im Test Plan:
    /// (1) Start mit Lieferung, (2) Schalter an + Erlauben, (3) Neustart ohne Reset mit Diagnose, (4) Diagnose nennt die Lieferung.
    func testClaudeErinnerungAngemeldetNachNeuinstallation() throws {
        var delivery = try file(zazen2000)
        delivery["deliveryId"] = UUID().uuidString.lowercased()
        let items = (delivery["items"] as? [Json]) ?? []
        let reminderId = try XCTUnwrap(items.first { $0["kind"] as? String == "reminder" }?["itemId"] as? String)
        let json = String(decoding: try JSONSerialization.data(withJSONObject: delivery), as: UTF8.self)

        // (1) + (2): ohne Diagnose und ohne Listenfreigabe
        launch(["uitest-reset-store"], delivery: json)
        startAndDenyHealth()
        openSmartReminders()
        assertToggleEnabledOffThenTap()
        answerNotificationQuestion(allow: true)
        XCTAssertTrue(waitValue(toggle, "1"), "Schalter bleibt nach Erlauben nicht an (AC-2)")
        app.terminate()

        // (3): Neustart ohne uitest-reset-store (UserDefaults und Systemrecht bleiben), jetzt mit Diagnose
        launch(["uitest-notifications-diag", "uitest-reminders-list"])
        startAndDenyHealth()
        openSmartReminders()
        let diag = element("reminder.diag.pending")
        for _ in 0..<10 where !diag.exists { app.swipeUp() }
        XCTAssertTrue(diag.waitForExistence(timeout: 15), "Diagnose reminder.diag.pending fehlt")

        // (4)
        let deadline = Date().addingTimeInterval(30)
        var value = ""
        repeat {
            value = (diag.value as? String) ?? ""
            if value.contains(reminderId) { break }
            _ = XCTWaiter().wait(for: [XCTestExpectation(description: "w")], timeout: 1)
        } while Date() < deadline
        XCTAssertTrue(value.contains(reminderId), "Erinnerung \(reminderId) nicht beim System angemeldet (AC-7). Diagnose: \(value)")
    }
}
