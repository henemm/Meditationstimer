//
//  ReminderListUITests.swift
//  LeanHealthTimerUITests
//
//  Erinnerungsliste (Einstellungen -> Smart Reminders).
//  Urspruenglich TDD RED #61 Runde 61-3; mit #178 (S10/11) entfielen Anlegen und Zielwahl (Spec feature-178, AC-7).
//  #238 (S10b, Spec DOCS/specs/features/feature-238-s10b-erinnerung.md): Lieferungen nur noch aus den Paaren
//  `Contracts/deliveries/vertrag/s10b-zazen-25-2000.json` und `vertrag/s10b-schlaf-check-taeglich.json` (Feld `delivery`,
//  AC-4), keine erzwungene Sprache und Suche ueber Kennungen (AC-8), neu `testChangeKindInEditorDropsOldTarget` (AC-5).
//  Aufruf: ./Scripts/run-uitests.sh ReminderListUITests/<Methode>
//
//  Vorgegebene Kennungen (#238, der Developer setzt sie in SmartRemindersView.swift; keine sichtbare Aenderung):
//    reminder.row.<id>                Zeile einer Erinnerung in der Liste; <id> = `claude.itemId`, bei eigenen die UUID
//    reminder.editor.activity         Picker "Activity" im Editor
//    reminder.editor.weekday.<tag>    Schalter je Wochentag (Weekday.rawValue, z. B. wednesday)
//    reminder.editor.save             Knopf "Save"
//  Bestehend: reminder.diag.pending (Format siehe ReminderLieferungUITests, Feld target=<type>:<id>).
//    settings.smartReminders          Zeile in den Einstellungen (#229, AC-17)
//  Ohne Kennung bleiben Systemabfragen und die Wisch-Aktion Loeschen samt Rueckfrage; dort stehen beide Sprachen.
//

import XCTest

final class ReminderListUITests: XCTestCase {
    var app: XCUIApplication!
    private var withdrawIds: [String] = []

    private let zazen2000 = "vertrag/s10b-zazen-25-2000.json"
    private let schlafCheck = "vertrag/s10b-schlaf-check-taeglich.json"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        if !withdrawIds.isEmpty {
            if app.state != .notRunning { app.terminate() }
            launch(delivery: withdrawalString(withdrawIds))
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
            withdrawIds = []
        }
        super.tearDown()
    }

    // MARK: - Lieferungen aus den Paaren

    private typealias Json = [String: Any]

    private func json(_ object: Any) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: object), as: UTF8.self)
    }

    private func file(_ relativePath: String, file: StaticString = #filePath) throws -> Json {
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries").standardized.appendingPathComponent(relativePath)
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: try Data(contentsOf: url)) as? Json)
        return try XCTUnwrap(root["delivery"] as? Json, "\(relativePath): delivery fehlt")
    }

    private func reminderItem(_ delivery: Json) throws -> Json {
        try XCTUnwrap(((delivery["items"] as? [Json]) ?? []).first { $0["kind"] as? String == "reminder" })
    }

    /// Die `delivery` des Paars mit frischer deliveryId; alle Kennungen kommen in die Ruecknahme.
    private func deliveryString(_ path: String) throws -> (String, Json) {
        var d = try file(path)
        d["deliveryId"] = UUID().uuidString.lowercased()
        for item in (d["items"] as? [Json]) ?? [] {
            if let id = item["itemId"] as? String, !withdrawIds.contains(id) { withdrawIds.append(id) }
        }
        return (json(d), try reminderItem(d))
    }

    /// Ruecknahme; Umschlag (Fassung, Quelle) aus dem Paar, kein handgeschriebenes Format.
    private func withdrawalString(_ ids: [String]) -> String {
        var d = (try? file(zazen2000)) ?? [:]
        d["deliveryId"] = UUID().uuidString.lowercased()
        d["why"] = "UI-Test Ruecknahme"
        d["items"] = ids.map { ["kind": "withdrawal", "itemId": $0] }
        return json(d)
    }

    // MARK: - Start und Hilfen

    private func launch(delivery: String? = nil, diag: Bool = false, forceEnabled: Bool = true) {
        app.launchArguments = ["enable-testing", "uitest-reminders-list"]
        if forceEnabled { app.launchArguments += ["-smartRemindersEnabled", "YES"] }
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
        let alert = springboard.alerts.firstMatch
        if alert.waitForExistence(timeout: 3), alert.buttons.count == 2 {
            // Mitteilungs-Abfrage: zweiter Knopf erlaubt, erster lehnt ab (in jeder Sprache)
            alert.buttons.element(boundBy: allowNotifications ? 1 : 0).tap()
        }
        app.dismissHealthSheetIfAny()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func row(_ itemId: String) -> XCUIElement { element("reminder.row.\(itemId)") }

    private func scrollUntilHittable(_ el: XCUIElement, _ what: String) {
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

    private func waitGone(_ el: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: el)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    /// Einstellungen (Zahnrad) -> `settings.smartReminders`; Seite am Hauptschalter erkannt.
    private func openSmartReminders() {
        let gear = app.buttons["gearshape"]
        XCTAssertTrue(gear.waitForExistence(timeout: 30), "Einstellungen-Knopf fehlt")
        gear.tap()
        let link = element("settings.smartReminders")
        for _ in 0..<10 where !link.exists { app.swipeUp() }
        scrollUntilHittable(link, "Zeile Smart Reminders")
        link.tap()
        XCTAssertTrue(app.switches.firstMatch.waitForExistence(timeout: 15), "Smart-Reminders-Seite oeffnet nicht")
    }

    private func openEditor(_ itemId: String) {
        let r = row(itemId)
        scrollUntilHittable(r, "Zeile reminder.row.\(itemId)")
        r.tap()
        XCTAssertTrue(element("reminder.editor.save").waitForExistence(timeout: 10), "Editor oeffnet nicht (reminder.editor.save)")
    }

    private func save() {
        let save = element("reminder.editor.save")
        for _ in 0..<4 where !save.isHittable { app.swipeDown() }
        save.tap()
        XCTAssertTrue(waitGone(save), "Editor schliesst nicht")
    }

    /// Knoepfe der Erinnerungsliste ohne bekannte Herkunft, je Zelle: nicht die Zeile einer Erinnerung, nicht der Hinweis auf
    /// fehlende Rechte (Zelle mit dem Warnsymbol).
    private func unknownListButtons() -> [String] {
        let prefix = "reminder.row."
        let known = NSPredicate(format: "identifier BEGINSWITH %@", prefix)
        return app.cells.allElementsBoundByIndex.filter { cell in
            cell.buttons.count > 0 && !cell.identifier.hasPrefix(prefix)
                && cell.descendants(matching: .any).matching(known).count == 0
                && cell.images.matching(identifier: "exclamationmark.triangle.fill").count == 0
        }.map { "\($0.buttons.firstMatch.label) [\($0.buttons.firstMatch.identifier)]" }
    }

    /// Auswahlfelder des Editors ohne die Aktivitaet und die Uhrzeit: Zellen mit Knopf, ohne Kennung `reminder.editor.…` und
    /// ohne Datumsfeld. Die Liste hinter dem Editor bleibt im Baum; ihr Hinweis auf fehlende Rechte (Zelle mit dem Warnsymbol)
    /// zaehlt nicht mit.
    private func otherEditorChoices() -> [String] {
        let prefix = "reminder.editor."
        let known = NSPredicate(format: "identifier BEGINSWITH %@", prefix)
        return app.cells.allElementsBoundByIndex.filter { cell in
            cell.buttons.count > 0 && cell.datePickers.count == 0 && cell.switches.count == 0
                && !cell.identifier.hasPrefix(prefix) && cell.descendants(matching: .any).matching(known).count == 0
                && cell.images.matching(identifier: "exclamationmark.triangle.fill").count == 0
        }.map { "\($0.buttons.firstMatch.label) [\($0.buttons.firstMatch.identifier)]" }
    }

    // MARK: Diagnose (Format: <itemId> | <wochentag> | <HH:mm> | <Text> | target=… [| cancelledToday] | next=…)

    /// Nur Woche-1-Zeilen: Leiterstufen (#243, Wochentag-Feld `<wochentag>+w<k>`) zaehlen hier nicht mit.
    private func diagLines(_ itemId: String) -> [[String]] {
        let value = (element("reminder.diag.pending").value as? String) ?? ""
        return value.split(separator: "\n").map { $0.components(separatedBy: " | ") }
            .filter { $0.first == itemId && !($0.count > 1 && $0[1].contains("+w")) }
    }

    private func target(_ line: [String]) -> String? {
        line.dropFirst(4).first { $0.hasPrefix("target=") }.map { String($0.dropFirst("target=".count)) }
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

    /// Loescht eine Zeile per Wischen und Bestaetigung der Rueckfrage; liefert, ob die Zeile danach weg ist.
    private func deleteReminderViaUI(_ itemId: String) -> Bool {
        let r = row(itemId)
        guard r.waitForExistence(timeout: 5) else { return false }
        r.swipeLeft()
        // #229 Runde 6 (F001): Wisch-Aktion und Rueckfrage ueber ihre Kennungen, nie ueber Text.
        let swipeDelete = element("reminder.delete")
        guard swipeDelete.waitForExistence(timeout: 5) else { return false }
        swipeDelete.tap()
        let confirm = element("reminder.deleteConfirm")
        guard confirm.waitForExistence(timeout: 10) else { return false }
        confirm.tap()
        return waitGone(r, timeout: 15)
    }

    /// Die bearbeitete Erinnerung gilt als vom Nutzer geaendert (Ueberschreibschutz): der Test raeumt sie selbst weg.
    private func cleanUpEdited(_ itemId: String, removed: @escaping () -> Bool) {
        addTeardownBlock { [self] in
            guard !removed() else { return }
            if app.state != .notRunning { app.terminate() }
            launch()
            openSmartReminders()
            if row(itemId).waitForExistence(timeout: 3) { _ = deleteReminderViaUI(itemId) }
            app.terminate()
        }
    }

    // MARK: - AC-7 (#178): keine Auswahlliste, kein Anlegen, keine Zielwahl

    /// Verhalten: Die Erinnerungsliste zeigt die gelieferte Erinnerung, hat aber keinen Knopf zum Anlegen; der Editor hat
    /// keine Zielwahl, die Uhrzeit bleibt bearbeitbar.
    func testListHasNoAddButtonAndNoTargetPicker() throws {
        let (delivery, reminder) = try deliveryString(schlafCheck)
        let itemId = try XCTUnwrap(reminder["itemId"] as? String)
        launch(delivery: delivery)
        openSmartReminders()
        scrollUntilHittable(row(itemId), "Gelieferte Erinnerung")
        // Kein Anlege-Knopf, ohne Textsuche: ausser den Zeilen selbst und dem Hinweis auf fehlende Rechte (erkannt an seinem
        // Warnsymbol) traegt die Liste keinen Knopf, und die Titelleiste nur den Zurueck-Knopf.
        XCTAssertEqual(app.navigationBars.firstMatch.buttons.count, 1, "Titelleiste der Liste hat nur den Zurueck-Knopf")
        for _ in 0..<4 { app.swipeDown() }
        for step in 0..<5 {
            XCTAssertEqual(unknownListButtons(), [], "Knopf zum Anlegen muss entfallen (Bildschirm \(step))")
            app.swipeUp()
        }

        openEditor(itemId)
        // Keine Zielwahl, ohne Textsuche: Aktivitaet, Uhrzeit und Rueckblick (#342) tragen Kennungen, eine weitere Auswahl
        // gibt es im Editor nicht.
        XCTAssertTrue(element("reminder.editor.lookback").waitForExistence(timeout: 5), "Rueckblick fehlt im Editor")
        XCTAssertEqual(otherEditorChoices(), [], "Zielwahl im Editor muss entfallen")
        XCTAssertTrue(app.datePickers.firstMatch.exists, "Uhrzeit bleibt bearbeitbar")
    }

    /// Verhalten: Uhrzeit und Wochentage einer Erinnerung lassen sich weiter bearbeiten; die geplante Mitteilung folgt und
    /// ueberdauert einen Neustart.
    func testEditTimeAndDaysStillWorks() throws {
        let (delivery, reminder) = try deliveryString(zazen2000)
        let itemId = try XCTUnwrap(reminder["itemId"] as? String)
        let time = try XCTUnwrap(reminder["time"] as? String)
        let hour = String(time.prefix(2))
        var removed = false
        cleanUpEdited(itemId) { removed }

        launch(delivery: delivery, diag: true)
        openSmartReminders()
        waitForDiag(itemId, "Vorher: alle Tage um \(time)") { lines in
            lines.count == 7 && lines.allSatisfy { $0.count > 2 && $0[2] == time }
        }
        openEditor(itemId)

        // Uhrzeit: Minute auf 45 stellen
        let picker = app.datePickers.firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 5), "Uhrzeit-Feld fehlt")
        picker.tap()
        let wheels = app.pickerWheels
        XCTAssertTrue(wheels.firstMatch.waitForExistence(timeout: 5), "Uhrzeit-Auswahl oeffnet nicht")
        wheels.element(boundBy: 1).adjust(toPickerWheelValue: "45")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()   // Auswahl schliessen

        // Wochentag Mittwoch ausschalten
        let wednesday = element("reminder.editor.weekday.wednesday")
        scrollUntilHittable(wednesday, "Schalter reminder.editor.weekday.wednesday")
        for _ in 0..<4 where wednesday.frame.midY > app.frame.height * 0.8 { app.swipeUp() }
        if (wednesday.value as? String) == "1" {
            wednesday.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        }
        XCTAssertEqual(wednesday.value as? String, "0", "Mittwoch nicht ausgeschaltet")
        save()

        let expected = "\(hour):45"
        let sixDays: Set<String> = ["monday", "tuesday", "thursday", "friday", "saturday", "sunday"]
        waitForDiag(itemId, "Nachher: ohne Mittwoch um \(expected)") { lines in
            Set(lines.map { $0.count > 1 ? $0[1] : "" }) == sixDays && lines.allSatisfy { $0.count > 2 && $0[2] == expected }
        }
        app.terminate()
        launch(diag: true)
        openSmartReminders()
        waitForDiag(itemId, "Nach Neustart: Aenderung bleibt") { lines in
            Set(lines.map { $0.count > 1 ? $0[1] : "" }) == sixDays && lines.allSatisfy { $0.count > 2 && $0[2] == expected }
        }
        XCTAssertTrue(deleteReminderViaUI(itemId), "Aufraeumen: Erinnerung liess sich nicht loeschen")
        removed = true
    }

    /// Verhalten: Eine Erinnerung laesst sich weiter per Wischen loeschen (mit Rueckfrage); danach ist sie weg und nichts
    /// mehr dafuer geplant, auch nach einem Neustart.
    func testDeleteOwnReminderStillWorks() throws {
        let (delivery, reminder) = try deliveryString(zazen2000)
        let itemId = try XCTUnwrap(reminder["itemId"] as? String)
        launch(delivery: delivery, diag: true)
        openSmartReminders()
        waitForDiag(itemId, "Vorher geplant") { !$0.isEmpty }

        scrollUntilHittable(row(itemId), "Gelieferte Erinnerung")
        XCTAssertTrue(deleteReminderViaUI(itemId), "Erinnerung muss nach Bestaetigung weg sein")
        waitForDiag(itemId, "Nach dem Loeschen nichts mehr geplant") { $0.isEmpty }
        app.terminate()
        launch()
        openSmartReminders()
        XCTAssertFalse(row(itemId).waitForExistence(timeout: 3), "Erinnerung darf nach Neustart nicht zurueckkommen")
    }

    // MARK: - AC-5 (#238): Artwechsel im Editor

    /// Verhalten: Eine gelieferte Erinnerung an Zazen 25 (Art Meditation) wird im Editor auf Workout umgestellt und
    /// gespeichert; die geplante Mitteilung zeigt danach nicht mehr auf Zazen 25 (Diagnose target=).
    func testChangeKindInEditorDropsOldTarget() throws {
        let (delivery, reminder) = try deliveryString(zazen2000)
        let itemId = try XCTUnwrap(reminder["itemId"] as? String)
        let oldTarget = try XCTUnwrap((reminder["target"] as? Json)?["itemId"] as? String)
        var removed = false
        cleanUpEdited(itemId) { removed }

        launch(delivery: delivery, diag: true)
        openSmartReminders()
        waitForDiag(itemId, "Vorher: Ziel \(oldTarget)") { lines in
            !lines.isEmpty && lines.allSatisfy { (self.target($0) ?? "").hasSuffix(":\(oldTarget)") }
        }
        openEditor(itemId)
        let activity = element("reminder.editor.activity")
        scrollUntilHittable(activity, "Picker reminder.editor.activity")
        activity.tap()
        // #229 Runde 6 (F001): Auswahl "Workout" ueber ihre Kennung.
        let workout = element("reminder.editor.activity.workout")
        XCTAssertTrue(workout.waitForExistence(timeout: 5), "Auswahl Workout fehlt")
        workout.tap()
        save()

        waitForDiag(itemId, "Nach dem Artwechsel: kein Ziel \(oldTarget) mehr") { lines in
            !lines.isEmpty && lines.allSatisfy { !(self.target($0) ?? "").contains(oldTarget) }
        }
        XCTAssertTrue(deleteReminderViaUI(itemId), "Aufraeumen: Erinnerung liess sich nicht loeschen")
        removed = true
    }

    // MARK: - AC-12 (#61-3, bleibt)

    /// Verhalten: Mit `uitest-reminders-list` ist die Liste trotz fehlender Rechte sichtbar und der Schalter bleibt an.
    func testListeTrotzFehlenderRechteSichtbar() throws {
        let (delivery, reminder) = try deliveryString(schlafCheck)
        let itemId = try XCTUnwrap(reminder["itemId"] as? String)
        launch(delivery: delivery, forceEnabled: false)
        openSmartReminders()
        let toggle = app.switches.firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "Hauptschalter fehlt")
        XCTAssertEqual(toggle.value as? String, "1", "Schalter muss eingeschaltet bleiben")
        XCTAssertTrue(row(itemId).waitForExistence(timeout: 10), "Liste (Zeile reminder.row.\(itemId)) nicht sichtbar")
    }

    // MARK: - #287: Karten-Erinnerung nennt ihre Bedingung

    /// Verhalten (#287, AC-1): Die Zeile der Erinnerung an die Karte "Schlaf-Check" sagt, dass sie kommt, solange an dem Tag
    /// noch kein Eintrag da ist, und nichts ueber Meditation.
    func testKartenErinnerungNenntKartenBedingung() throws {
        let (delivery, reminder) = try deliveryString(schlafCheck)
        let itemId = try XCTUnwrap(reminder["itemId"] as? String)
        launch(delivery: delivery)
        openSmartReminders()
        scrollUntilHittable(row(itemId), "Gelieferte Erinnerung")
        // Bild zuerst, damit es auch bei Rot vorliegt.
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "erinnerungsliste-\(UITestCatalog.language)"
        shot.lifetime = .keepAlways
        add(shot)

        let label = row(itemId).label
        // Zuerst die falsche Aussage: Heute steht dort "keine Meditation".
        XCTAssertFalse(label.contains(UITestCatalog.text("no meditation in the last %d hours", 12)),
                       "Karten-Erinnerung spricht von Meditation: \(label)")
        XCTAssertFalse(label.contains(UITestCatalog.text("no meditation in the last hour")),
                       "Karten-Erinnerung spricht von Meditation: \(label)")
        XCTAssertTrue(label.contains(UITestCatalog.text("there is no entry for that day yet")),
                      "Karten-Bedingung fehlt in: \(label)")
    }
}
