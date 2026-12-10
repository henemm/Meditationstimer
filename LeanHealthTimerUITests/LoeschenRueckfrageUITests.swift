//
//  LoeschenRueckfrageUITests.swift
//  LeanHealthTimerUITests
//
//  #210 (S3/11): Loeschen fragt nach (Atemuebung, Programm, Erinnerung); Mitgeliefertes ohne "Löschen".
//  Spec: DOCS/specs/features/feature-210-loeschen-beenden.md (AC-5, AC-6).
//  Aufruf: ./Scripts/run-uitests.sh LoeschenRueckfrageUITests/<Methode>
//
//  Lieferungen kommen aus den Beispieldateien unter `Contracts/deliveries/valid/` (breath.json, exercise-and-program.json,
//  reminder-breath.json), mit je Lauf eindeutigen Kennungen und Namen, eingespeist per `uitest-claude-apply`.
//  Atemuebung und Programm loescht man im Bearbeiten-Fenster, die Erinnerung per Wischen. Tab-Knoepfe haben keine
//  Kennung: positionsbasiert (0 = Meditation/Atem, 1 = Workout). Die Rueckfrage ist die Apple-Sprechblase; Abbruch ueber
//  `app.dismissQuestionBubble()` (DeleteConfirmHelper).
//
//  #229 Runde 3b (AC-17): laeuft in der Sprache des Simulators. Knoepfe ueber Kennungen (atem.editor.*, workout.setEditor.*,
//  reminder.delete, reminder.deleteConfirm, reminder.row.<itemId>), Namen aus der Lieferung, der Wortlaut der Rueckfrage
//  genau aus dem Katalog der App (`UITestCatalog`).
//

import XCTest

final class LoeschenRueckfrageUITests: XCTestCase {
    var app: XCUIApplication!
    private var packageIds: [String] = []
    /// #178: einzeln per itemId zurueckzunehmende Kennungen (Lieferungen aus Vertragsdateien ohne Paket).
    private var itemIds: [String] = []

    /// Mitgelieferte Atemuebung.
    private let boxBreathing = "Box Breathing"
    /// Roter Knopf der Rueckfrage je Bereich.
    private let breathConfirm = "atem.editor.deleteConfirm"
    private let programConfirm = "workout.setEditor.deleteConfirm"
    private let reminderConfirm = "reminder.deleteConfirm"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        for id in packageIds {
            if app.state != .notRunning { app.terminate() }
            launch(delivery: withdrawalJSON(packageId: id))
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
        }
        packageIds = []
        if !itemIds.isEmpty {
            if app.state != .notRunning { app.terminate() }
            launch(delivery: json(["format": "hhhaven.delivery/2", "deliveryId": UUID().uuidString.lowercased(),
                                   "source": "claude", "createdAt": "2026-12-06T10:00:00Z", "why": "UI-Test Ruecknahme",
                                   "items": itemIds.map { ["kind": "withdrawal", "itemId": $0] }]))
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
            itemIds = []
        }
        super.tearDown()
    }

    // MARK: - Lieferungen aus den Beispieldateien

    private struct Names {
        let suffix: String
        var packageId: String { "claude.uitest-lr-paket-\(suffix)" }
        var breathId: String { "claude.uitest-lr-atem-\(suffix)" }
        var breath: String { "UITest LR Atem \(suffix)" }
        var exerciseId: String { "claude.uitest-lr-uebung-\(suffix)" }
        var programId: String { "claude.uitest-lr-prog-\(suffix)" }
        var program: String { "UITest LR Prog \(suffix)" }
        var reminderId: String { "claude.uitest-lr-erinnerung-\(suffix)" }
        var reminder: String { "UITest LR Erinnerung \(suffix)" }
    }

    private func makeNames() -> Names {
        let n = Names(suffix: String(UUID().uuidString.prefix(6)).lowercased())
        packageIds.append(n.packageId)
        return n
    }

    private func json(_ object: [String: Any]) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: object), as: UTF8.self)
    }

    private func sampleDelivery(_ name: String, file: StaticString = #filePath) throws -> [String: Any] {
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/valid/\(name)").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any], "\(name) nicht lesbar")
        return try XCTUnwrap(root["delivery"] as? [String: Any], "\(name): delivery fehlt")
    }

    private func items(_ sample: String) throws -> [[String: Any]] {
        try XCTUnwrap(try sampleDelivery(sample)["items"] as? [[String: Any]])
    }

    /// Atemuebung aus breath.json mit eigener Kennung und eigenem Namen.
    private func breathItem(_ names: Names, name: String? = nil, id: String? = nil) throws -> [String: Any] {
        var item = try items("breath.json")[0]
        item["itemId"] = id ?? names.breathId
        item["name"] = name ?? names.breath
        return item
    }

    /// Uebung und Programm aus exercise-and-program.json, Bezuege innerhalb der Lieferung umgeschrieben.
    private func programItems(_ names: Names) throws -> [[String: Any]] {
        var list = try items("exercise-and-program.json")
        list[0]["itemId"] = names.exerciseId
        list[0]["name"] = "UITest LR Uebung \(names.suffix)"
        list[0]["nameEn"] = "UITest LR Move \(names.suffix)"
        list[1]["itemId"] = names.programId
        list[1]["name"] = names.program
        var steps = try XCTUnwrap(list[1]["steps"] as? [[String: Any]])
        steps[0]["exerciseId"] = names.exerciseId
        list[1]["steps"] = steps
        return list
    }

    /// Erinnerung aus reminder-breath.json, Ziel: die mitgelieferte Atemuebung dieser Lieferung.
    private func reminderItem(_ names: Names) throws -> [String: Any] {
        var item = try items("reminder-breath.json")[0]
        item["itemId"] = names.reminderId
        item["title"] = names.reminder
        item["target"] = ["type": "breath", "breathId": names.breathId]
        return item
    }

    /// Alle Inhalte eines Laufs liegen in einem Paket; der Teardown nimmt das Paket zurueck.
    private func delivery(_ items: [[String: Any]], _ names: Names) throws -> String {
        var d = try sampleDelivery("breath.json")
        d["deliveryId"] = UUID().uuidString.lowercased()
        d["items"] = items
        d["package"] = ["packageId": names.packageId, "name": "UITest Paket \(names.suffix)"]
        return json(d)
    }

    private func withdrawalJSON(packageId: String) -> String {
        json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-12-05T16:00:00Z", "why": "UI-Test Ruecknahme",
              "items": [["kind": "withdrawal", "packageId": packageId]]])
    }

    // MARK: - Start und Navigation

    private func launch(delivery: String? = nil, diag: Bool = false) {
        app.launchArguments = ["enable-testing", "uitest-reminders-list"]
        if diag { app.launchArguments += ["uitest-notifications-diag", "-smartRemindersEnabled", "YES"] }
        app.launchEnvironment = [:]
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

    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }

    private func button(_ id: String) -> XCUIElement { app.buttons.matching(identifier: id).firstMatch }

    private func scrollUntilHittable(_ el: XCUIElement, _ what: String) {
        XCTAssertTrue(el.waitForExistence(timeout: 20), "\(what) fehlt")
        for _ in 0..<10 where !el.isHittable { app.swipeUp() }
        if !el.isHittable { for _ in 0..<10 where !el.isHittable { app.swipeDown() } }
        XCTAssertTrue(el.isHittable, "\(what) nicht sichtbar/antippbar")
    }

    private func waitUntilGone(_ el: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: el)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    private func restart() {
        app.terminate()
        launch()
    }

    // MARK: - Atemuebung (Meditation-Reiter)

    private func editButton(belowTitleAt rowY: CGFloat) -> XCUIElement? {
        app.buttons.matching(identifier: "Bearbeiten").allElementsBoundByIndex
            .filter { $0.isHittable && $0.frame.midY > rowY && $0.frame.midY - rowY < 150 }
            .min { $0.frame.midY < $1.frame.midY }
    }

    /// Oeffnet das Bearbeiten-Fenster der Atemuebung, deren Titel `title` ist.
    private func openBreathEditor(_ title: XCUIElement, _ name: String) {
        scrollUntilHittable(title, "Atemuebung \(name)")
        let edit = editButton(belowTitleAt: title.frame.midY)
        XCTAssertNotNil(edit, "Bearbeiten-Knopf unter \(name) fehlt")
        edit?.tap()
        XCTAssertTrue(button("atem.editor.save").waitForExistence(timeout: 10), "Atem-Editor oeffnet nicht")
        XCTAssertEqual(button("atem.editor.save").label, UITestCatalog.text("Save"), "Beschriftung von 'Speichern'")
    }

    /// Scrollt zum "Löschen"-Knopf (Kennung `id`) am Ende des Formulars (Lazy-Liste).
    private func deleteButton(_ id: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let delete = button(id)
        for _ in 0..<8 where !(delete.exists && delete.isHittable) { app.swipeUp() }
        if delete.exists {
            XCTAssertEqual(delete.label, UITestCatalog.text("Delete"), "Beschriftung von 'Löschen'", file: file, line: line)
        }
        return delete
    }

    /// Weder der Knopf mit der Kennung `id` noch irgendein Knopf mit dem Text "Löschen" der laufenden Sprache.
    private func assertNoDelete(_ id: String, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(button(id).exists, what, file: file, line: line)
        XCTAssertFalse(app.buttons[UITestCatalog.text("Delete")].exists, what, file: file, line: line)
    }

    /// Prueft Titel (mit Namen), Text und roten Knopf der Rueckfrage woertlich in der laufenden Sprache.
    private func assertQuestion(for name: String, confirm id: String, file: StaticString = #filePath, line: UInt = #line) {
        let title = UITestCatalog.text("„%@“ löschen?", name)
        let message = UITestCatalog.text("Das lässt sich nicht rückgängig machen.")
        XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 10), "Rueckfrage '\(title)' fehlt", file: file, line: line)
        XCTAssertTrue(app.staticTexts[message].exists, "Text '\(message)' fehlt", file: file, line: line)
        let confirm = button(id)
        XCTAssertTrue(confirm.exists, "Roter Knopf \(id) fehlt in der Rueckfrage", file: file, line: line)
        XCTAssertEqual(confirm.label, UITestCatalog.text("Delete"), "Beschriftung des roten Knopfs", file: file, line: line)
    }

    // MARK: - Erinnerung (Einstellungen -> Smart Reminders)

    private func openSmartReminders() {
        let gear = app.buttons["gearshape"]
        XCTAssertTrue(gear.waitForExistence(timeout: 30), "Einstellungen-Knopf fehlt")
        gear.tap()
        let link = element("settings.smartReminders")
        for _ in 0..<10 where !link.exists { app.swipeUp() }
        scrollUntilHittable(link, "Zeile Smart Reminders")
        link.tap()
        // #178: Der Knopf "Neue Erinnerung hinzufügen" entfaellt; die Seite erkennt man am Hauptschalter.
        XCTAssertTrue(app.switches.firstMatch.waitForExistence(timeout: 15), "Smart-Reminders-Seite oeffnet nicht")
    }

    private func reminderRow(_ itemId: String) -> XCUIElement { element("reminder.row.\(itemId)") }

    /// Wischt die Zeile der Erinnerung (Kennung, zeigt `title`) und gibt den Wisch-Knopf "Löschen" zurueck.
    private func swipeToDelete(_ itemId: String, _ title: String) -> XCUIElement {
        let row = reminderRow(itemId)
        scrollUntilHittable(row, "Erinnerung \(title)")
        XCTAssertTrue(row.label.contains(title), "Zeile zeigt '\(title)' nicht, ist: \(row.label)")
        row.swipeLeft()
        let delete = button("reminder.delete")
        XCTAssertTrue(delete.waitForExistence(timeout: 5), "Wisch-Aktion 'Löschen' fehlt")
        XCTAssertEqual(delete.label, UITestCatalog.text("Delete"), "Beschriftung der Wisch-Aktion")
        return delete
    }

    // MARK: - AC-5

    /// Verhalten: Loeschen einer gelieferten Atemuebung fragt nach (Titel mit Namen, Text, roter Knopf); erst "Löschen"
    /// entfernt sie, auch nach Neustart; Mitgeliefertes ("Box Breathing") bleibt in der Liste.
    func testAtemuebungLoeschenFragtNach() throws {
        let n = makeNames()
        launch(delivery: try delivery([breathItem(n)], n))
        openTab(0)
        openBreathEditor(app.staticTexts[n.breath].firstMatch, n.breath)

        let delete = deleteButton("atem.editor.delete")
        XCTAssertTrue(delete.exists && delete.isHittable, "Löschen fehlt im Editor einer gelieferten Atemuebung")
        let asked = app.tapDeleteConfirmingIfAsked(delete, wait: 5)
        XCTAssertTrue(asked, "Loeschen muss nachfragen (keine Rueckfrage erschienen)")

        XCTAssertTrue(waitUntilGone(app.staticTexts[n.breath].firstMatch, timeout: 15), "Atemuebung muss nach Bestaetigung weg sein")
        XCTAssertTrue(app.staticTexts[boxBreathing].firstMatch.exists, "Mitgeliefertes muss in der Liste bleiben")
        restart()
        openTab(0)
        XCTAssertTrue(app.staticTexts[boxBreathing].firstMatch.waitForExistence(timeout: 20), "Liste nicht geladen")
        XCTAssertFalse(app.staticTexts[n.breath].firstMatch.exists, "Atemuebung darf nach Neustart nicht zurueckkommen")
    }

    /// Verhalten: Wortlaut der Rueckfrage beim Loeschen einer Atemuebung steht woertlich da; der Knopf im Formular
    /// ist nicht der der Rueckfrage.
    func testAtemuebungRueckfrageWortlaut() throws {
        let n = makeNames()
        launch(delivery: try delivery([breathItem(n)], n))
        openTab(0)
        openBreathEditor(app.staticTexts[n.breath].firstMatch, n.breath)
        let delete = deleteButton("atem.editor.delete")
        XCTAssertTrue(delete.exists, "Löschen fehlt im Editor")
        delete.tap()
        assertQuestion(for: n.breath, confirm: breathConfirm)
        app.dismissQuestionBubble()
        XCTAssertTrue(waitUntilGone(app.deleteQuestionTitle(n.breath)), "Rueckfrage bleibt nach Abbruch")
    }

    /// Verhalten: Loeschen eines gelieferten Programms fragt nach; erst "Löschen" entfernt es; Mitgeliefertes bleibt.
    func testProgrammLoeschenFragtNach() throws {
        let n = makeNames()
        launch(delivery: try delivery(programItems(n), n))
        openTab(1)
        let edit = element("workout.programRow.\(n.program).edit")
        scrollUntilHittable(edit, "Bearbeiten-Knopf von \(n.program)")
        edit.tap()
        XCTAssertTrue(element("workout.setEditor.save").waitForExistence(timeout: 10), "Programm-Editor oeffnet nicht")

        let delete = deleteButton("workout.setEditor.delete")
        XCTAssertTrue(delete.exists && delete.isHittable, "Löschen fehlt im Editor eines gelieferten Programms")
        delete.tap()
        assertQuestion(for: n.program, confirm: programConfirm)
        button(programConfirm).tap()

        XCTAssertTrue(waitUntilGone(element("workout.programRow.\(n.program).edit"), timeout: 15), "Programm muss nach Bestaetigung weg sein")
        scrollUntilHittable(element("workout.programRow.Tabata Classic.edit"), "Mitgeliefertes Programm Tabata Classic")
        restart()
        openTab(1)
        XCTAssertTrue(element("workout.programRow.Tabata Classic.edit").waitForExistence(timeout: 20), "Liste nicht geladen")
        XCTAssertFalse(element("workout.programRow.\(n.program).edit").exists, "Programm darf nach Neustart nicht zurueckkommen")
    }

    /// Verhalten: Wischen und "Löschen" an einer gelieferten Erinnerung fragt nach; erst der rote Knopf entfernt sie.
    func testErinnerungLoeschenFragtNach() throws {
        let n = makeNames()
        launch(delivery: try delivery([breathItem(n), reminderItem(n)], n))
        openSmartReminders()

        swipeToDelete(n.reminderId, n.reminder).tap()
        assertQuestion(for: n.reminder, confirm: reminderConfirm)
        button(reminderConfirm).tap()

        XCTAssertTrue(waitUntilGone(reminderRow(n.reminderId), timeout: 15), "Erinnerung muss nach Bestaetigung weg sein")
        XCTAssertFalse(app.staticTexts[n.reminder].firstMatch.exists, "Titel der Erinnerung steht noch in der Liste")
        restart()
        openSmartReminders()
        XCTAssertFalse(reminderRow(n.reminderId).exists || app.staticTexts[n.reminder].firstMatch.exists,
                       "Erinnerung darf nach Neustart nicht zurueckkommen")
    }

    /// Verhalten: Tippt Henning neben die Rueckfrage, bleibt alles wie es war: Atemuebung, Programm und Erinnerung
    /// sind danach (auch nach Neustart) noch da.
    func testRueckfrageAbbrechenBehaeltElement() throws {
        let n = makeNames()
        launch(delivery: try delivery(programItems(n) + [breathItem(n), reminderItem(n)], n))

        // Atemuebung
        openTab(0)
        openBreathEditor(app.staticTexts[n.breath].firstMatch, n.breath)
        let breathDelete = deleteButton("atem.editor.delete")
        XCTAssertTrue(breathDelete.exists, "Löschen fehlt im Atem-Editor")
        breathDelete.tap()
        XCTAssertTrue(app.deleteQuestionTitle(n.breath).waitForExistence(timeout: 10), "Rueckfrage (Atemuebung) fehlt")
        app.dismissQuestionBubble()
        XCTAssertTrue(waitUntilGone(app.deleteQuestionTitle(n.breath)), "Rueckfrage bleibt nach Abbruch")
        XCTAssertTrue(button("atem.editor.save").exists, "Editor muss nach Abbruch offen bleiben")

        // Programm
        restart()
        openTab(1)
        let edit = element("workout.programRow.\(n.program).edit")
        scrollUntilHittable(edit, "Bearbeiten-Knopf von \(n.program)")
        edit.tap()
        let programDelete = deleteButton("workout.setEditor.delete")
        XCTAssertTrue(programDelete.exists, "Löschen fehlt im Programm-Editor")
        programDelete.tap()
        XCTAssertTrue(app.deleteQuestionTitle(n.program).waitForExistence(timeout: 10), "Rueckfrage (Programm) fehlt")
        app.dismissQuestionBubble()
        XCTAssertTrue(waitUntilGone(app.deleteQuestionTitle(n.program)), "Rueckfrage bleibt nach Abbruch")

        // Erinnerung
        restart()
        openSmartReminders()
        swipeToDelete(n.reminderId, n.reminder).tap()
        XCTAssertTrue(app.deleteQuestionTitle(n.reminder).waitForExistence(timeout: 10), "Rueckfrage (Erinnerung) fehlt")
        app.dismissQuestionBubble()
        XCTAssertTrue(waitUntilGone(app.deleteQuestionTitle(n.reminder)), "Rueckfrage bleibt nach Abbruch")
        XCTAssertTrue(reminderRow(n.reminderId).exists, "Erinnerung muss nach Abbruch in der Liste bleiben")
        XCTAssertTrue(reminderRow(n.reminderId).label.contains(n.reminder), "Zeile der Erinnerung zeigt ihren Titel nicht mehr")

        // Alles ueberlebt einen Neustart
        restart()
        openTab(0)
        XCTAssertTrue(app.staticTexts[n.breath].firstMatch.waitForExistence(timeout: 20), "Atemuebung fehlt nach Abbruch")
        openTab(1)
        XCTAssertTrue(element("workout.programRow.\(n.program).edit").waitForExistence(timeout: 20), "Programm fehlt nach Abbruch")
    }

    // MARK: - AC-6

    /// Verhalten: Im Bearbeiten-Fenster der mitgelieferten Atemuebung "Box Breathing" gibt es kein "Löschen".
    func testMitgelieferteAtemuebungOhneLoeschen() throws {
        launch()
        openTab(0)
        // Die erste Zeile liegt anfangs unter der Tab-Leiste: ueber den Info-Knopf der Zeile (Kennung) ins Bild scrollen,
        // der Bearbeiten-Knopf der Zeile liegt auf gleicher Hoehe.
        let info = element("atem.row.Box Breathing.info")
        scrollUntilHittable(info, "Zeile Box Breathing")
        let edit = app.buttons.matching(identifier: "Bearbeiten").allElementsBoundByIndex
            .first { $0.isHittable && abs($0.frame.midY - info.frame.midY) < 30 }
        XCTAssertNotNil(edit, "Bearbeiten-Knopf der Zeile Box Breathing fehlt")
        edit?.tap()
        XCTAssertTrue(button("atem.editor.save").waitForExistence(timeout: 10), "Atem-Editor oeffnet nicht")
        for _ in 0..<8 { app.swipeUp() }
        XCTAssertTrue(button("atem.editor.save").exists || button("atem.editor.cancel").exists, "Vorbedingung: Editor ist offen")
        assertNoDelete("atem.editor.delete", "Mitgelieferte Atemuebung darf kein 'Löschen' zeigen")
    }

    /// Verhalten: Im Bearbeiten-Fenster des mitgelieferten Programms "Tabata Classic" gibt es kein "Löschen".
    func testMitgeliefertesProgrammOhneLoeschen() throws {
        launch()
        openTab(1)
        let edit = element("workout.programRow.Tabata Classic.edit")
        scrollUntilHittable(edit, "Bearbeiten-Knopf von Tabata Classic")
        edit.tap()
        XCTAssertTrue(element("workout.setEditor.save").waitForExistence(timeout: 10), "Programm-Editor oeffnet nicht")
        for _ in 0..<8 { app.swipeUp() }
        XCTAssertTrue(element("workout.setEditor.save").exists, "Vorbedingung: Editor ist offen")
        assertNoDelete("workout.setEditor.delete", "Mitgeliefertes Programm darf kein 'Löschen' zeigen")
    }

    /// Verhalten: Eine gelieferte Atemuebung, die ebenfalls "Box Breathing" heisst (andere Kennung), behaelt "Löschen";
    /// die Erkennung laeuft ueber die id, nicht ueber den Namen. (Absicherung: darf schon vor der Umsetzung gruen sein.)
    func testGelieferteGleichnamigeBehaeltLoeschen() throws {
        let n = makeNames()
        launch(delivery: try delivery([breathItem(n, name: boxBreathing)], n))
        openTab(0)
        let titles = app.staticTexts.matching(identifier: boxBreathing)
        XCTAssertTrue(titles.firstMatch.waitForExistence(timeout: 20), "Keine Zeile 'Box Breathing'")
        var rows = titles.allElementsBoundByIndex.filter { $0.exists }
        for _ in 0..<10 where rows.count < 2 {
            app.swipeUp()
            rows = titles.allElementsBoundByIndex.filter { $0.exists }
        }
        XCTAssertEqual(rows.count, 2, "Vorbedingung: mitgelieferte und gelieferte 'Box Breathing' stehen beide in der Liste")
        let delivered = try XCTUnwrap(rows.max { $0.frame.minY < $1.frame.minY })
        openBreathEditor(delivered, "Box Breathing (geliefert)")
        let delete = deleteButton("atem.editor.delete")
        XCTAssertTrue(delete.exists && delete.isHittable, "Gelieferte 'Box Breathing' (andere id) muss 'Löschen' behalten")
    }

    // MARK: - #178 (S10) AC-8: gelieferte Zazen-Erinnerung loeschen

    /// Verhalten: Die mit Zazen 25 gelieferte Erinnerung wird ueber den Weg aus S3 geloescht (Wischen, Rueckfrage):
    /// danach ist sie aus der Liste weg, fuer sie ist keine Mitteilung mehr geplant (`reminder.diag.pending`), und
    /// "Zazen 25" steht weiter in der Liste der Meditationen.
    func testDeleteDeliveredZazenReminderRemovesItAndNotification() throws {
        let path = "valid/reminder-zazen-25.json"
        let url = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries").standardized.appendingPathComponent(path)
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: try Data(contentsOf: url)) as? [String: Any])
        var d = try XCTUnwrap(root["delivery"] as? [String: Any], "delivery fehlt")
        d["deliveryId"] = UUID().uuidString.lowercased()
        let list = (d["items"] as? [[String: Any]]) ?? []
        let reminder = try XCTUnwrap(list.first { $0["kind"] as? String == "reminder" })
        let reminderId = try XCTUnwrap(reminder["itemId"] as? String)
        let title = try XCTUnwrap(reminder["title"] as? String)
        let target = try XCTUnwrap(reminder["target"] as? [String: Any])
        let contentId = try XCTUnwrap(target["itemId"] as? String)
        let content = try XCTUnwrap(list.first { $0["itemId"] as? String == contentId }, "Zazen 25 fehlt in der Lieferung")
        let meditation = try XCTUnwrap(content["name"] as? String)
        itemIds += [reminderId, contentId]

        launch(delivery: json(d), diag: true)
        openSmartReminders()
        let diag = element("reminder.diag.pending")
        XCTAssertTrue(diag.waitForExistence(timeout: 15), "Diagnose reminder.diag.pending fehlt")
        func planned() -> Bool {
            ((diag.value as? String) ?? "").split(separator: "\n").contains { $0.hasPrefix("\(reminderId) | ") }
        }
        let scheduled = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in planned() }, object: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [scheduled], timeout: 20), .completed, "Vorher: Mitteilung fuer \(reminderId) geplant")

        swipeToDelete(reminderId, title).tap()
        assertQuestion(for: title, confirm: reminderConfirm)
        button(reminderConfirm).tap()

        XCTAssertTrue(waitUntilGone(reminderRow(reminderId), timeout: 15), "Erinnerung muss nach Bestaetigung weg sein")
        let unplanned = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in !planned() }, object: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [unplanned], timeout: 20), .completed, "Nachher: keine Mitteilung fuer \(reminderId)")

        app.terminate()
        launch()
        openTab(0)
        XCTAssertTrue(app.staticTexts[meditation].firstMatch.waitForExistence(timeout: 20), "\(meditation) muss bleiben")
    }
}
