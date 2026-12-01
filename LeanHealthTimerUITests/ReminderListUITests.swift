//
//  ReminderListUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #61 Runde 61-3: Zielwahl "Beim Antippen oeffnen" im Editor von Smart Reminders.
//  Rundenspec: DOCS/specs/features/feature-61-3-erinnerung-abzeichen.md (AC-1 bis AC-7, AC-12).
//  Aufruf: ./Scripts/run-uitests.sh ReminderListUITests/<Methode>
//
//  Start mit `enable-testing` und `uitest-reminders-list` (Liste trotz fehlender Rechte sichtbar).
//  Programme, Atemuebung und Erinnerung kommen ueber den Lieferweg (`uitest-claude-apply`), Muster
//  ClaudeKennzeichenUITests. Eigene Erinnerungen entstehen im Editor; tearDown loescht sie und nimmt
//  Lieferungen zurueck.
//

import XCTest

final class ReminderListUITests: XCTestCase {
    var app: XCUIApplication!
    private var withdrawals: [String] = []
    private var createdTitles: [String] = []

    private let targetRowTitle = "Beim Antippen öffnen"
    private let noTarget = "Kein Ziel"
    private let unknownTarget = "Ziel nicht mehr vorhanden"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        if !createdTitles.isEmpty {
            if app.state != .notRunning { app.terminate() }
            launch()
            openSmartReminders()
            for title in createdTitles {
                let row = app.staticTexts[title].firstMatch
                guard row.waitForExistence(timeout: 5) else { continue }
                row.swipeLeft()
                let delete = app.buttons["Löschen"].firstMatch
                if delete.waitForExistence(timeout: 3) { delete.tap() }
            }
            app.terminate()
            createdTitles = []
        }
        for withdrawal in withdrawals {
            if app.state != .notRunning { app.terminate() }
            launch(delivery: withdrawal)
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
        }
        withdrawals = []
        super.tearDown()
    }

    // MARK: - Lieferungen

    private struct Names {
        let suffix: String
        var package: String { "claude.uitest-rl-\(suffix)" }
        var program: String { "UITest RL Prog \(suffix)" }
        var programId: String { "claude.uitest-rl-prog-\(suffix)" }
        var breath: String { "UITest RL Atem \(suffix)" }
        var breathId: String { "claude.uitest-rl-atem-\(suffix)" }
        var reminderId: String { "claude.uitest-rl-erinnerung-\(suffix)" }
        var reminderTitle: String { "UITest RL Erinnerung \(suffix)" }
        var ownTitle: String { "UITest RL Eigene \(suffix)" }
    }

    private func makeNames() -> Names { Names(suffix: String(UUID().uuidString.prefix(6)).lowercased()) }

    private func json(_ object: [String: Any]) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: object), as: UTF8.self)
    }

    private func envelope(_ items: [[String: Any]], package: [String: Any]?) -> String {
        var object: [String: Any] = ["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(),
                                     "source": "claude", "createdAt": "2026-11-13T10:15:00Z", "why": "UI-Test Zielwahl",
                                     "items": items]
        if let package { object["package"] = package }
        return json(object)
    }

    private func withdrawalJSON(_ key: String, _ value: String) -> String {
        json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-11-14T10:15:00Z", "why": "UI-Test Ruecknahme",
              "items": [["kind": "withdrawal", key: value]]])
    }

    private func programItem(_ names: Names) -> [String: Any] {
        ["kind": "program", "itemId": names.programId, "revision": 1, "name": names.program, "symbol": "💪", "rounds": 2,
         "steps": [["exerciseId": "builtin.planke", "workSeconds": 30, "restSeconds": 10]]]
    }

    private func breathItem(_ names: Names) -> [String: Any] {
        ["kind": "breath", "itemId": names.breathId, "revision": 1, "name": names.breath, "symbol": "🌙",
         "inhaleSeconds": 4, "holdInSeconds": 2, "exhaleSeconds": 6, "holdOutSeconds": 0, "rounds": 10]
    }

    private func reminderItem(_ names: Names, target: [String: Any]) -> [String: Any] {
        ["kind": "reminder", "itemId": names.reminderId, "revision": 1, "title": names.reminderTitle,
         "message": "Nachricht", "time": "18:00", "weekdays": ["monday", "thursday"], "lookbackHours": 12,
         "target": target]
    }

    /// Paket mit Programm und Atemuebung, Ruecknahme per Paket.
    private func programAndBreathDelivery(_ names: Names) -> String {
        withdrawals.append(withdrawalJSON("packageId", names.package))
        return envelope([programItem(names), breathItem(names)],
                        package: ["packageId": names.package, "name": "UITest Paket \(names.suffix)"])
    }

    /// Programm samt Erinnerung mit Ziel auf dieses Programm (der Lieferweg lehnt unbekannte Ziele ab, TARGET_UNKNOWN);
    /// das Programm wird danach per `programGoneDelivery` zurueckgenommen. Ruecknahme der Erinnerung per itemId.
    private func unknownTargetDelivery(_ names: Names) -> String {
        withdrawals.append(withdrawalJSON("itemId", names.reminderId))
        return envelope([programItem(names),
                         reminderItem(names, target: ["type": "workout", "programId": names.programId])],
                        package: nil)
    }

    /// Nimmt das Programm zurueck; die Erinnerung zeigt danach ins Leere.
    private func programGoneDelivery(_ names: Names) -> String {
        withdrawalJSON("itemId", names.programId)
    }

    // MARK: - Start und Hilfen

    private func launch(delivery: String? = nil) {
        app.launchArguments = ["enable-testing", "uitest-reminders-list", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launchEnvironment = [:]
        if let delivery {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery
        }
        app.launch()
        dismissSystemAlertsIfAny()
    }

    private func dismissSystemAlertsIfAny() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let hosts: [XCUIApplication] = [app!, XCUIApplication(bundleIdentifier: "com.apple.HealthPrivacyService"), springboard]
        let labels = ["OK", "Nicht erlauben", "Don’t Allow", "Don't Allow"]
        for _ in 0..<6 {
            var handled = false
            for host in hosts {
                for label in labels {
                    let b = host.buttons[label]
                    if b.waitForExistence(timeout: host === app ? 1 : 0.5), b.isHittable {
                        b.tap()
                        handled = true
                        break
                    }
                }
                if handled { break }
            }
            if !handled { return }
        }
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func labelled(_ text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    private func scrollUntilHittable(_ el: XCUIElement, _ what: String) {
        XCTAssertTrue(el.waitForExistence(timeout: 15), "\(what) fehlt")
        for _ in 0..<8 where !el.isHittable { app.swipeUp() }
        if !el.isHittable { for _ in 0..<8 where !el.isHittable { app.swipeDown() } }
        XCTAssertTrue(el.isHittable, "\(what) nicht sichtbar/antippbar")
    }

    /// Einstellungen (Zahnrad) -> "Smart Reminders".
    private func openSmartReminders() {
        let gear = app.buttons["gearshape"]
        XCTAssertTrue(gear.waitForExistence(timeout: 30), "Einstellungen-Knopf fehlt")
        gear.tap()
        let link = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Smart Reminders'")).firstMatch
        // Zeilen ausserhalb des Bildschirms stehen in der Liste nicht im Baum: erst blaettern, dann pruefen
        // (Muster ClaudeEinstellungenUITests.openSettings).
        for _ in 0..<10 where !link.exists { app.swipeUp() }
        scrollUntilHittable(link, "Zeile Smart Reminders")
        link.tap()
        XCTAssertTrue(app.buttons["Neue Erinnerung hinzufügen"].waitForExistence(timeout: 15)
                      || app.navigationBars["Smart Reminders"].waitForExistence(timeout: 5), "Smart-Reminders-Seite oeffnet nicht")
    }

    private func openNewReminderEditor() {
        let add = app.buttons["Neue Erinnerung hinzufügen"]
        scrollUntilHittable(add, "Knopf Neue Erinnerung hinzufuegen")
        add.tap()
        XCTAssertTrue(app.buttons["Speichern"].waitForExistence(timeout: 10), "Editor oeffnet nicht")
    }

    private func openEditor(of title: String) {
        let row = app.staticTexts[title].firstMatch
        scrollUntilHittable(row, "Zeile \(title)")
        row.tap()
        XCTAssertTrue(app.buttons["Speichern"].waitForExistence(timeout: 10), "Editor von \(title) oeffnet nicht")
    }

    private func textInput(_ placeholder: String) -> XCUIElement {
        let field = app.textFields[placeholder].firstMatch
        return field.waitForExistence(timeout: 5) ? field : app.textViews[placeholder].firstMatch
    }

    private func fill(title: String, message: String = "Nachricht") {
        let t = textInput("Titel")
        XCTAssertTrue(t.waitForExistence(timeout: 10), "Feld Titel fehlt")
        t.tap()
        t.typeText(title)
        let m = textInput("Nachricht")
        XCTAssertTrue(m.waitForExistence(timeout: 5), "Feld Nachricht fehlt")
        m.tap()
        m.typeText(message)
    }

    /// Zeile im Editor (Picker-Zeile): erst Knopf, sonst irgendein Element mit dem Text.
    private func row(_ title: String) -> XCUIElement {
        let button = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        return button.exists ? button : labelled(title)
    }

    private func rowText(_ title: String) -> String {
        let el = row(title)
        return "\(el.label) \((el.value as? String) ?? "")"
    }

    /// Waehlt in einem Picker-Menue (Zeile `title`) den Eintrag `option` (Knopf mit dem Text).
    private func choose(_ option: String, in title: String) {
        let r = row(title)
        scrollUntilHittable(r, "Zeile \(title)")
        r.tap()
        let item = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", option)).firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 10), "Menueeintrag \(option) fehlt")
        item.tap()
    }

    private func setActivity(_ name: String) {
        choose(name, in: "Aktivität")
        XCTAssertTrue(waitForText(row("Aktivität"), "Aktivität", containing: name), "Aktivitaet steht nicht auf \(name)")
    }

    private func waitForText(_ el: XCUIElement, _ title: String, containing part: String, timeout: TimeInterval = 10) -> Bool {
        let predicate = NSPredicate { _, _ in self.rowText(title).contains(part) }
        return XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: nil)], timeout: timeout) == .completed
    }

    private func assertTargetRow(contains part: String, _ what: String) {
        let r = row(targetRowTitle)
        scrollUntilHittable(r, "Zeile \(targetRowTitle)")
        XCTAssertTrue(waitForText(r, targetRowTitle, containing: part), "\(what): Zeile zeigt '\(rowText(targetRowTitle))', erwartet '\(part)'")
    }

    /// Oeffnet das Zielmenue und schliesst es wieder mit "Kein Ziel"; `inspect` laeuft bei offenem Menue.
    private func withOpenTargetMenu(_ inspect: () -> Void) {
        let r = row(targetRowTitle)
        scrollUntilHittable(r, "Zeile \(targetRowTitle)")
        r.tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", noTarget)).firstMatch
            .waitForExistence(timeout: 10), "Menue zeigt '\(noTarget)' nicht")
        inspect()
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", noTarget)).firstMatch.tap()
    }

    private func save() {
        let button = app.buttons["Speichern"]
        XCTAssertTrue(button.isHittable, "Speichern nicht antippbar")
        button.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: button)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 10), .completed, "Editor schliesst nicht")
    }

    private func cancel() {
        let button = app.buttons["Abbrechen"]
        XCTAssertTrue(button.waitForExistence(timeout: 5), "Abbrechen fehlt")
        button.tap()
    }

    private func startWithDelivery(_ names: Names, _ delivery: String) {
        launch(delivery: delivery)
        openSmartReminders()
    }

    // MARK: - AC-1 und AC-2

    /// Verhalten: Bei Aktivitaet Workout bietet das Zielmenue "Kein Ziel" und das Programm unter "Programme", keine Atemuebung.
    func testZielwahlWorkoutBietetProgramme() throws {
        let names = makeNames()
        startWithDelivery(names, programAndBreathDelivery(names))
        openNewReminderEditor()
        setActivity("Workout")
        withOpenTargetMenu {
            XCTAssertTrue(labelled("Programme").waitForExistence(timeout: 5), "Ueberschrift 'Programme' fehlt")
            XCTAssertTrue(labelled(names.program).waitForExistence(timeout: 5), "Programm \(names.program) fehlt im Menue")
            // Menueeintraege sind Buttons; die verdeckte Atem-Liste (Meditation-Tab) bleibt im Baum und gehoert nicht zum Menue.
            let breathOffered = app.buttons.matching(NSPredicate(
                format: "label CONTAINS %@ AND NOT (identifier BEGINSWITH 'atem.row.')", names.breath)).firstMatch
            XCTAssertFalse(breathOffered.exists, "Atemuebung darf bei Workout nicht angeboten werden")
        }
    }

    /// Verhalten: Bei Aktivitaet Meditation bietet das Zielmenue "Kein Ziel" und die Atemuebung unter "Atemübungen", kein Programm.
    func testZielwahlMeditationBietetAtemuebungen() throws {
        let names = makeNames()
        startWithDelivery(names, programAndBreathDelivery(names))
        openNewReminderEditor()
        setActivity("Meditation")
        withOpenTargetMenu {
            XCTAssertTrue(labelled("Atemübungen").waitForExistence(timeout: 5), "Ueberschrift 'Atemübungen' fehlt")
            XCTAssertTrue(labelled(names.breath).waitForExistence(timeout: 5), "Atemuebung \(names.breath) fehlt im Menue")
            XCTAssertFalse(labelled(names.program).exists, "Programm darf bei Meditation nicht angeboten werden")
        }
    }

    // MARK: - AC-3

    /// Verhalten: Bei Aktivitaet NoAlc gibt es die Zeile "Beim Antippen öffnen" nicht. (Tracker-Quelle: im Test kein
    /// aktiver Tracker vorhanden, nicht geprueft.)
    func testZielwahlUnsichtbarBeiNoAlc() throws {
        let names = makeNames()
        startWithDelivery(names, programAndBreathDelivery(names))
        openNewReminderEditor()
        setActivity("Workout")
        scrollUntilHittable(row(targetRowTitle), "Zeile \(targetRowTitle) bei Workout (Vorbedingung)")
        setActivity("NoAlc")
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: labelled(targetRowTitle))
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 5), .completed, "Zeile darf bei NoAlc nicht erscheinen")
    }

    // MARK: - AC-4

    /// Verhalten: Aktivitaet wechseln (Workout -> Meditation -> Workout) setzt das Ziel auf "Kein Ziel" zurueck.
    func testAktivitaetWechselSetztZielZurueck() throws {
        let names = makeNames()
        startWithDelivery(names, programAndBreathDelivery(names))
        openNewReminderEditor()
        setActivity("Workout")
        choose(names.program, in: targetRowTitle)
        assertTargetRow(contains: names.program, "Nach Programmwahl")
        setActivity("Meditation")
        setActivity("Workout")
        assertTargetRow(contains: noTarget, "Nach Aktivitaetswechsel")
    }

    // MARK: - AC-5

    /// Verhalten: Ein unbekanntes Ziel zeigt "Ziel nicht mehr vorhanden", bleibt beim Speichern erhalten und
    /// verschwindet erst nach der Wahl von "Kein Ziel".
    func testUnbekanntesZielBleibtBisZurNeuwahl() throws {
        let names = makeNames()
        launch(delivery: unknownTargetDelivery(names))
        app.terminate()
        startWithDelivery(names, programGoneDelivery(names))
        openEditor(of: names.reminderTitle)
        assertTargetRow(contains: unknownTarget, "Beim ersten Oeffnen")
        save()

        openEditor(of: names.reminderTitle)
        assertTargetRow(contains: unknownTarget, "Nach Speichern ohne Aenderung")
        choose(noTarget, in: targetRowTitle)
        assertTargetRow(contains: noTarget, "Nach Wahl von Kein Ziel")
        save()

        openEditor(of: names.reminderTitle)
        assertTargetRow(contains: noTarget, "Nach erneutem Oeffnen")
        withOpenTargetMenu {
            XCTAssertFalse(labelled(unknownTarget).exists, "Zusatzeintrag muss weg sein")
        }
    }

    // MARK: - AC-6

    /// Verhalten: Eine neue Erinnerung steht bei "Beim Antippen öffnen" auf "Kein Ziel".
    func testNeueErinnerungOhneZiel() throws {
        launch()
        openSmartReminders()
        openNewReminderEditor()
        assertTargetRow(contains: noTarget, "Neue Erinnerung")
    }

    // MARK: - AC-7

    /// Verhalten: Das gewaehlte Programm wird gespeichert und beim erneuten Oeffnen gezeigt; die Liste traegt
    /// nirgends den Text "von Claude".
    func testGewaehltesZielWirdGespeichert() throws {
        let names = makeNames()
        let delivery = programAndBreathDelivery(names)
        startWithDelivery(names, delivery)
        createdTitles.append(names.ownTitle)
        openNewReminderEditor()
        fill(title: names.ownTitle)
        setActivity("Workout")
        choose(names.program, in: targetRowTitle)
        assertTargetRow(contains: names.program, "Nach Programmwahl")
        save()

        openEditor(of: names.ownTitle)
        assertTargetRow(contains: names.program, "Nach erneutem Oeffnen")
        cancel()

        XCTAssertTrue(app.staticTexts[names.ownTitle].firstMatch.waitForExistence(timeout: 10), "Eigene Erinnerung fehlt in der Liste")
        // Atem-Liste (Meditation-Tab) liegt verdeckt weiter im Baum und traegt ihr eigenes Kennzeichen, nicht Teil der Erinnerungsliste.
        let withClaudeHint = app.descendants(matching: .any).matching(NSPredicate(
            format: "label CONTAINS %@ AND NOT (identifier BEGINSWITH 'atem.row.')", "von Claude"))
        XCTAssertEqual(withClaudeHint.count, 0, "Liste darf keinen Herkunftshinweis 'von Claude' zeigen")
    }

    // MARK: - AC-12

    /// Verhalten: Mit `uitest-reminders-list` ist die Liste trotz fehlender Rechte sichtbar und der Schalter bleibt an.
    func testListeTrotzFehlenderRechteSichtbar() throws {
        launch()
        openSmartReminders()
        XCTAssertTrue(app.buttons["Neue Erinnerung hinzufügen"].waitForExistence(timeout: 15), "Liste (Knopf Neue Erinnerung) nicht sichtbar")
        let toggle = app.switches["Smart Reminders aktivieren"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "Schalter Smart Reminders aktivieren fehlt")
        XCTAssertEqual(toggle.value as? String, "1", "Schalter muss eingeschaltet bleiben")
    }
}
