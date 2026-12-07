//
//  ReminderListUITests.swift
//  LeanHealthTimerUITests
//
//  Erinnerungsliste (Einstellungen -> Smart Reminders).
//  Urspruenglich TDD RED #61 Runde 61-3 (Zielwahl "Beim Antippen öffnen"). Mit #178 (S10/11, Epic #160) entfallen
//  Auswahlliste, Knopf "Add New Reminder" und Zielwahl im Editor (Spec DOCS/specs/features/feature-178-erinnerung.md,
//  Entscheidung 7, AC-7). Entfallen sind deshalb 7 von 8 Tests: testZielwahlWorkoutBietetProgramme,
//  testZielwahlMeditationBietetAtemuebungen, testZielwahlUnsichtbarBeiNoAlc, testAktivitaetWechselSetztZielZurueck,
//  testUnbekanntesZielBleibtBisZurNeuwahl, testNeueErinnerungOhneZiel, testGewaehltesZielWirdGespeichert.
//  Bleibt: testListeTrotzFehlenderRechteSichtbar (ohne Bezug auf den Anlege-Knopf). Neu (AC-7):
//  testListHasNoAddButtonAndNoTargetPicker, testEditTimeAndDaysStillWorks, testDeleteOwnReminderStillWorks.
//  Aufruf: ./Scripts/run-uitests.sh ReminderListUITests/<Methode>
//
//  Start mit `enable-testing` und `uitest-reminders-list` (Liste trotz fehlender Rechte sichtbar). Die neuen Tests laufen
//  englisch (CI englisch) und pruefen ueber gelieferte Titel, Zustand und die Diagnose `reminder.diag.pending`
//  (`uitest-notifications-diag`, Zeilenformat siehe ReminderLieferungUITests). Neue Erinnerungen lassen sich in der App
//  nicht mehr anlegen; die Erinnerung fuer Bearbeiten/Loeschen kommt daher ueber den Lieferweg.
//

import XCTest

final class ReminderListUITests: XCTestCase {
    var app: XCUIApplication!
    private var withdrawals: [String] = []

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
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
        var breath: String { "UITest RL Atem \(suffix)" }
        var breathId: String { "claude.uitest-rl-atem-\(suffix)" }
        var reminderId: String { "claude.uitest-rl-erinnerung-\(suffix)" }
        var reminderTitle: String { "UITest RL Erinnerung \(suffix)" }
    }

    private func makeNames() -> Names { Names(suffix: String(UUID().uuidString.prefix(6)).lowercased()) }

    private func json(_ object: [String: Any]) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: object), as: UTF8.self)
    }

    private func withdrawalJSON(_ itemId: String) -> String {
        json(["format": "hhhaven.delivery/2", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-12-06T10:15:00Z", "why": "UI-Test Ruecknahme",
              "items": [["kind": "withdrawal", "itemId": itemId]]])
    }

    /// Atemuebung samt Erinnerung (18:00, Mo und Do) mit Ziel auf diese Atemuebung (Form `itemId`, S10).
    private func reminderDelivery(_ names: Names) -> String {
        withdrawals.append(withdrawalJSON(names.reminderId))
        withdrawals.append(withdrawalJSON(names.breathId))
        return json(["format": "hhhaven.delivery/2", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
                     "createdAt": "2026-12-06T10:15:00Z", "why": "UI-Test Liste",
                     "items": [
                        ["kind": "breath", "itemId": names.breathId, "revision": 1, "name": names.breath, "symbol": "🌙",
                         "inhaleSeconds": 4, "holdInSeconds": 2, "exhaleSeconds": 6, "holdOutSeconds": 0, "rounds": 10],
                        ["kind": "reminder", "itemId": names.reminderId, "revision": 1, "title": names.reminderTitle,
                         "message": "Nachricht", "time": "18:00", "weekdays": ["monday", "thursday"], "lookbackHours": 12,
                         "target": ["type": "breath", "itemId": names.breathId]]]])
    }

    // MARK: - Start und Hilfen

    private func launch(delivery: String? = nil, english: Bool = false, diag: Bool = false) {
        app.launchArguments = ["enable-testing", "uitest-reminders-list"]
        app.launchArguments += english ? ["-AppleLanguages", "(en)", "-AppleLocale", "en_GB", "-smartRemindersEnabled", "YES"]
                                       : ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        if diag { app.launchArguments.append("uitest-notifications-diag") }
        app.launchEnvironment = [:]
        if let delivery {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery
        }
        app.launch()
        dismissSystemAlertsIfAny(allowNotifications: diag)
    }

    private func dismissSystemAlertsIfAny(allowNotifications: Bool = false) {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        if allowNotifications {
            let allow = springboard.buttons.matching(NSPredicate(format: "label == 'Allow' OR label == 'Erlauben'")).firstMatch
            if allow.waitForExistence(timeout: 3) { allow.tap() }
        }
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

    private func scrollUntilHittable(_ el: XCUIElement, _ what: String) {
        // Zeilen ausserhalb des Bildschirms stehen in der faulen Liste nicht im Baum: erst blaettern, bis sie existieren.
        for _ in 0..<10 where !el.exists { app.swipeUp() }
        XCTAssertTrue(el.waitForExistence(timeout: 5), "\(what) fehlt")
        for _ in 0..<8 where !el.isHittable { app.swipeUp() }
        if !el.isHittable { for _ in 0..<8 where !el.isHittable { app.swipeDown() } }
        XCTAssertTrue(el.isHittable, "\(what) nicht sichtbar/antippbar")
    }

    private func pause(_ seconds: TimeInterval) {
        let never = XCTestExpectation(description: "Wartezeit")
        never.isInverted = true
        _ = XCTWaiter().wait(for: [never], timeout: seconds)
    }

    /// Einstellungen (Zahnrad) -> "Smart Reminders"; die Seite erkennt man am Schalter des Hauptschalters.
    private func openSmartReminders() {
        let gear = app.buttons["gearshape"]
        XCTAssertTrue(gear.waitForExistence(timeout: 30), "Einstellungen-Knopf fehlt")
        gear.tap()
        let link = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Smart Reminders'")).firstMatch
        // Zeilen ausserhalb des Bildschirms stehen in der Liste nicht im Baum: erst blaettern, dann pruefen.
        for _ in 0..<10 where !link.exists { app.swipeUp() }
        scrollUntilHittable(link, "Zeile Smart Reminders")
        link.tap()
        XCTAssertTrue(app.switches.firstMatch.waitForExistence(timeout: 15), "Smart-Reminders-Seite oeffnet nicht")
    }

    // MARK: Diagnose (Format: <itemId> | <wochentag> | <HH:mm> | <Text>[ | cancelledToday])

    private func diagLines(_ itemId: String) -> [[String]] {
        let value = (element("reminder.diag.pending").value as? String) ?? ""
        return value.split(separator: "\n").map { $0.components(separatedBy: " | ") }.filter { $0.first == itemId }
    }

    @discardableResult
    private func waitForDiag(_ itemId: String, _ what: String, timeout: TimeInterval = 20,
                             _ condition: ([[String]]) -> Bool) -> [[String]] {
        let diag = element("reminder.diag.pending")
        for _ in 0..<6 where !diag.waitForExistence(timeout: 3) { app.swipeUp() }
        XCTAssertTrue(diag.exists, "Diagnose reminder.diag.pending fehlt")
        let deadline = Date().addingTimeInterval(timeout)
        var lines = diagLines(itemId)
        while !condition(lines), Date() < deadline {
            pause(0.5)
            lines = diagLines(itemId)
        }
        XCTAssertTrue(condition(lines), "\(what); Diagnose: \(lines)")
        return lines
    }

    // MARK: - AC-7 (#178): keine Auswahlliste, kein Anlegen, keine Zielwahl

    /// Verhalten: Die Erinnerungsliste hat keinen Knopf zum Anlegen; der Editor einer Erinnerung hat keine Zielwahl
    /// ("Open on tap") und keine Auswahlliste der Ziele.
    func testListHasNoAddButtonAndNoTargetPicker() throws {
        let names = makeNames()
        launch(delivery: reminderDelivery(names), english: true)
        openSmartReminders()
        let row = app.staticTexts[names.reminderTitle].firstMatch
        scrollUntilHittable(row, "Gelieferte Erinnerung")
        XCTAssertFalse(app.buttons["Add New Reminder"].exists, "Knopf zum Anlegen muss entfallen")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Add New Reminder'")).firstMatch.exists)

        row.tap()
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 10), "Editor oeffnet nicht")
        for _ in 0..<4 { app.swipeUp() }
        let targetPicker = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH 'Open on tap' OR label BEGINSWITH 'Beim Antippen öffnen'")).firstMatch
        XCTAssertFalse(targetPicker.exists, "Zielwahl im Editor muss entfallen")
        let targetChoices = app.buttons.matching(NSPredicate(format: "label CONTAINS 'No target' OR label CONTAINS 'Kein Ziel'")).firstMatch
        XCTAssertFalse(targetChoices.exists, "Auswahlliste der Ziele muss entfallen")
        XCTAssertTrue(app.datePickers.firstMatch.exists, "Uhrzeit bleibt bearbeitbar")
    }

    /// Verhalten: Uhrzeit und Wochentage einer Erinnerung lassen sich weiter bearbeiten; die geplante Mitteilung folgt.
    func testEditTimeAndDaysStillWorks() throws {
        let names = makeNames()
        // Die bearbeitete Erinnerung gilt als vom Nutzer geaendert; die Ruecknahme im tearDown wird deshalb abgelehnt
        // (Ueberschreibschutz). Darum raeumt der Test sie selbst weg, auch nach einem Fehlschlag.
        var removed = false
        addTeardownBlock { [self] in
            guard !removed else { return }
            if app.state != .notRunning { app.terminate() }
            launch(english: true)
            openSmartReminders()
            let leftover = app.staticTexts[names.reminderTitle].firstMatch
            if leftover.waitForExistence(timeout: 3) { _ = deleteReminderViaUI(leftover) }
            app.terminate()
        }
        launch(delivery: reminderDelivery(names), english: true, diag: true)
        openSmartReminders()
        waitForDiag(names.reminderId, "Vorher: Mo und Do um 18:00") { lines in
            Set(lines.map { $0.count > 1 ? $0[1] : "" }) == ["monday", "thursday"] && lines.allSatisfy { $0.count > 2 && $0[2] == "18:00" }
        }

        let row = app.staticTexts[names.reminderTitle].firstMatch
        scrollUntilHittable(row, "Gelieferte Erinnerung")
        row.tap()
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 10), "Editor oeffnet nicht")

        // Uhrzeit: Minute auf 45 stellen
        let picker = app.datePickers.firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 5), "Uhrzeit-Feld fehlt")
        picker.tap()
        let wheels = app.pickerWheels
        XCTAssertTrue(wheels.firstMatch.waitForExistence(timeout: 5), "Uhrzeit-Auswahl oeffnet nicht")
        wheels.element(boundBy: 1).adjust(toPickerWheelValue: "45")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()   // Auswahl schliessen

        // Wochentag Mittwoch einschalten
        let wednesday = app.switches["Wednesday"].firstMatch
        scrollUntilHittable(wednesday, "Schalter Wednesday")
        // Der Schalter kann halb unter der Unterkante stehen (Mitte ausserhalb des Bildschirms): erst in die Mitte holen.
        for _ in 0..<4 where wednesday.frame.midY > app.frame.height * 0.8 { app.swipeUp() }
        if (wednesday.value as? String) != "1" {
            wednesday.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()   // Schalter rechts, nicht die Beschriftung
        }
        XCTAssertEqual(wednesday.value as? String, "1", "Mittwoch nicht eingeschaltet")

        let save = app.buttons["Save"]
        for _ in 0..<4 where !save.isHittable { app.swipeDown() }
        save.tap()
        XCTAssertTrue(waitGone(save), "Editor schliesst nicht")

        waitForDiag(names.reminderId, "Nachher: Mo, Mi, Do um 18:45") { lines in
            Set(lines.map { $0.count > 1 ? $0[1] : "" }) == ["monday", "wednesday", "thursday"]
                && lines.allSatisfy { $0.count > 2 && $0[2] == "18:45" }
        }
        // Ueberdauert einen Neustart
        app.terminate()
        launch(english: true, diag: true)
        openSmartReminders()
        waitForDiag(names.reminderId, "Nach Neustart: Aenderung bleibt") { lines in
            Set(lines.map { $0.count > 1 ? $0[1] : "" }) == ["monday", "wednesday", "thursday"]
                && lines.allSatisfy { $0.count > 2 && $0[2] == "18:45" }
        }

        // Aufraeumen ueber die Oberflaeche: Wischen -> Delete -> Bestaetigung in der Rueckfrage
        let editedRow = app.staticTexts[names.reminderTitle].firstMatch
        scrollUntilHittable(editedRow, "Bearbeitete Erinnerung zum Aufraeumen")
        XCTAssertTrue(deleteReminderViaUI(editedRow), "Aufraeumen: Erinnerung liess sich nicht loeschen")
        removed = true
    }

    /// Loescht eine Zeile per Wischen und Bestaetigung der Rueckfrage; liefert, ob die Zeile danach weg ist.
    private func deleteReminderViaUI(_ row: XCUIElement) -> Bool {
        row.swipeLeft()
        let swipeDelete = app.buttons["Delete"].firstMatch
        guard swipeDelete.waitForExistence(timeout: 5) else { return false }
        let formFrame = swipeDelete.frame
        swipeDelete.tap()
        var confirm: XCUIElement?
        let deadline = Date().addingTimeInterval(10)
        while confirm == nil, Date() < deadline {
            if let b = app.questionButton("Delete", excluding: formFrame), b.exists, b.frame != formFrame { confirm = b } else { pause(0.5) }
        }
        guard let confirm else { return false }
        confirm.tap()
        return waitGone(row, timeout: 15)
    }

    /// Verhalten: Eine Erinnerung laesst sich weiter per Wischen loeschen (mit Rueckfrage); danach ist sie weg und
    /// nichts mehr dafuer geplant.
    func testDeleteOwnReminderStillWorks() throws {
        let names = makeNames()
        launch(delivery: reminderDelivery(names), english: true, diag: true)
        openSmartReminders()
        waitForDiag(names.reminderId, "Vorher geplant") { !$0.isEmpty }

        let row = app.staticTexts[names.reminderTitle].firstMatch
        scrollUntilHittable(row, "Gelieferte Erinnerung")
        row.swipeLeft()
        let swipeDelete = app.buttons["Delete"].firstMatch
        XCTAssertTrue(swipeDelete.waitForExistence(timeout: 5), "Wisch-Aktion Delete fehlt")
        let formFrame = swipeDelete.frame
        swipeDelete.tap()
        var confirm: XCUIElement?
        let deadline = Date().addingTimeInterval(10)
        while confirm == nil, Date() < deadline {
            if let b = app.questionButton("Delete", excluding: formFrame), b.exists, b.frame != formFrame { confirm = b } else { pause(0.5) }
        }
        try XCTUnwrap(confirm, "Rueckfrage mit Delete erscheint nicht").tap()

        XCTAssertTrue(waitGone(row, timeout: 15), "Erinnerung muss nach Bestaetigung weg sein")
        waitForDiag(names.reminderId, "Nach dem Loeschen nichts mehr geplant") { $0.isEmpty }
        app.terminate()
        launch(english: true)
        openSmartReminders()
        XCTAssertFalse(app.staticTexts[names.reminderTitle].firstMatch.waitForExistence(timeout: 3),
                       "Erinnerung darf nach Neustart nicht zurueckkommen")
    }

    private func waitGone(_ el: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: el)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    // MARK: - AC-12 (#61-3, bleibt)

    /// Verhalten: Mit `uitest-reminders-list` ist die Liste trotz fehlender Rechte sichtbar und der Schalter bleibt an.
    func testListeTrotzFehlenderRechteSichtbar() throws {
        launch()
        openSmartReminders()
        let toggle = app.switches["Smart Reminders aktivieren"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "Schalter Smart Reminders aktivieren fehlt")
        XCTAssertEqual(toggle.value as? String, "1", "Schalter muss eingeschaltet bleiben")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label == 'Erinnerungen' OR label == 'ERINNERUNGEN' OR label == 'Reminders' OR label == 'REMINDERS'"))
                        .firstMatch.waitForExistence(timeout: 10), "Liste (Abschnitt Erinnerungen) nicht sichtbar")
    }
}
