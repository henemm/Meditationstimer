//
//  ReminderLieferungUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #178 (S10/11, Epic #160): Erinnerung an jedem Inhalt, geliefert von Claude.
//  Spec: DOCS/specs/features/feature-178-erinnerung.md (AC-1, AC-2, AC-3, AC-10, AC-12, AC-14, AC-15).
//  Aufruf: ./Scripts/run-uitests.sh ReminderLieferungUITests/<Methode>
//
//  Lieferprobe zuerst: Jeder Test speist die `delivery` einer Beispieldatei aus `Contracts/deliveries/` ein
//  (Konstante je Test, `uitest-claude-apply`). Je Lauf wird nur `deliveryId` frisch gesetzt (die App merkt sich
//  angewandte Lieferungen); der Inhalt bleibt die Datei. Ausnahme AC-12 (siehe dort): Kennungen bekommen ein
//  Suffix und die Uhrzeit liegt kurz nach "jetzt", weil das Sitzungstagebuch Starts ueberdauert und die
//  Erinnerung heute noch anstehen muss.
//
//  Simulierter Tipp: `uitest-reminder-tap`, `UITEST_REMINDER_TARGET` = JSON wie `userInfo["target"]`:
//    meditation/breath + itemId -> {"type":"breath","id":<itemId>}, workout + itemId -> {"type":"workout","id":<itemId>},
//    card + itemId -> {"type":"card","id":<itemId>} (Vertrag: ReminderItemIdTests/ReminderRouteTests).
//  Rahmen: `reminder.highlight.<rowId>`, Karte `reminder.highlight.card-<itemId>`.
//
//  Diagnose (neu, nur DEBUG): `uitest-notifications-diag` blendet in der Erinnerungsliste das Element
//  `reminder.diag.pending` ein. Vertrag fuer dessen accessibilityValue: je geplanter Anfrage eine Zeile (Trenner "\n"),
//  Felder getrennt durch " | ":  <Erinnerungs-itemId> | <Wochentag englisch klein, z. B. monday> | <HH:mm> | <Text>
//  danach in beliebiger Reihenfolge: "target=<type>:<id>" (Ziel wie userInfo["target"], z. B. target=breath:claude.zazen-25,
//  card:claude.schlaf-check; ohne Kennung nur target=<type>; Spec AC-15 "nennt Zeitpunkt, Text und Ziel") und
//  "cancelledToday", wenn die Mitteilung des heutigen Tages entfaellt.
//  Adversary-Nachtrag (Entscheidung 11, AC-15): Die Diagnose gibt die TATSAECHLICH beim System angemeldeten Anfragen wieder
//  (`UNUserNotificationCenter.current().pendingNotificationRequests()`), keine Neuberechnung aus Erinnerungsliste oder
//  Bestand. Was die App nicht oder nicht mehr beim System angemeldet hat, steht nicht in der Diagnose; was sie dort
//  angemeldet hat, steht mit Kennung der Erinnerung, Wochentag, Uhrzeit, Text und Ziel (aus userInfo) darin.
//  Erst dadurch beweist z. B. `testDeletingZazenInAppRemovesPlannedRequestWithoutRestart` (AC-14), dass das Loeschen in
//  der App wirklich neu plant, und nicht nur, dass eine Neuberechnung die Erinnerung nicht mehr findet.
//
//  Tipp-Tests (AC-1, AC-2, AC-10 Ziel) pruefen zuerst ueber die Diagnose, dass die gelieferte Erinnerung angenommen und
//  geplant ist, und nehmen das Tipp-Ziel aus dem, was die App plant (Feld target=), nicht aus einer Testkonstante.
//
//  Sprache: Englisch erzwungen (CI englisch); gesucht wird ueber Kennungen, gelieferte Namen und Zustaende.
//  Hauptschalter `smartRemindersEnabled` per Startargument an (Claude-Erinnerungen nur dann geplant).
//  Tab-Knoepfe haben keine Kennung: positionsbasiert (0 Meditation, 1 Workout, 2 Tracker/Heute, 3 Erfolge).
//

import XCTest

final class ReminderLieferungUITests: XCTestCase {
    var app: XCUIApplication!
    /// Kennungen, die der Teardown per Ruecknahme entfernt (Erinnerungen und Inhalte).
    private var withdrawIds: [String] = []

    // Beispieldateien (Spec, Abschnitt "Beispielinhalte")
    private let zazen = "valid/reminder-zazen-25.json"
    private let zazen2000 = "valid/reminder-zazen-25-2000.json"
    private let kraft = "valid/reminder-kraft-zu-hause.json"
    private let schlafCheck = "valid/reminder-schlaf-check.json"
    private let wennDann = "valid/reminder-wenn-dann-anker.json"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        if !withdrawIds.isEmpty {
            if app.state != .notRunning { app.terminate() }
            let items = withdrawIds.map { ["kind": "withdrawal", "itemId": $0] }
            launch(delivery: json(["format": "hhhaven.delivery/2", "deliveryId": UUID().uuidString.lowercased(),
                                   "source": "claude", "createdAt": "2026-12-06T10:00:00Z", "why": "UI-Test Ruecknahme",
                                   "items": items]))
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
            withdrawIds = []
        }
        super.tearDown()
    }

    // MARK: - Lieferungen aus den Beispieldateien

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

    private func items(_ delivery: Json) -> [Json] { (delivery["items"] as? [Json]) ?? [] }

    private func reminderItem(_ delivery: Json) throws -> Json {
        try XCTUnwrap(items(delivery).first { $0["kind"] as? String == "reminder" }, "keine Erinnerung in der Lieferung")
    }

    /// Die Lieferung der Datei mit frischer deliveryId; alle Kennungen kommen in die Ruecknahme.
    private func deliveryString(_ delivery: Json) -> String {
        var d = delivery
        d["deliveryId"] = UUID().uuidString.lowercased()
        for item in items(d) {
            if let id = item["itemId"] as? String, !withdrawIds.contains(id) { withdrawIds.append(id) }
        }
        return json(d)
    }

    private struct ReminderInfo {
        let itemId: String
        let targetType: String
        let targetItemId: String
        let time: String
        let weekdays: [String]
        let message: String
    }

    private func info(_ delivery: Json) throws -> ReminderInfo {
        let r = try reminderItem(delivery)
        let t = try XCTUnwrap(r["target"] as? Json)
        return ReminderInfo(itemId: try XCTUnwrap(r["itemId"] as? String), targetType: try XCTUnwrap(t["type"] as? String),
                            targetItemId: try XCTUnwrap(t["itemId"] as? String, "Ziel ohne itemId"),
                            time: try XCTUnwrap(r["time"] as? String), weekdays: (r["weekdays"] as? [String]) ?? [],
                            message: try XCTUnwrap(r["message"] as? String))
    }

    /// `userInfo["target"]` der Mitteilung, wie die App es fuer dieses Ziel plant.
    private func tapTarget(_ r: ReminderInfo) -> String {
        let type = (r.targetType == "meditation") ? "breath" : r.targetType
        return json(["type": type, "id": r.targetItemId])
    }

    /// Tab und Zeile des Ziels: Name aus der Lieferung.
    private func targetRow(_ delivery: Json, _ r: ReminderInfo) throws -> (tab: Int, rowId: String, row: XCUIElement) {
        let content = try XCTUnwrap(items(delivery).first { $0["itemId"] as? String == r.targetItemId },
                                    "Inhalt \(r.targetItemId) fehlt in der Lieferung")
        let name = (content["name"] as? String) ?? ""
        switch r.targetType {
        case "workout": return (1, r.targetItemId, element("workout.programRow.\(name).start"))
        case "card": return (2, "card-\(r.targetItemId)", element("challengeCard_card-\(r.targetItemId)"))
        default: return (0, r.targetItemId, app.staticTexts[name].firstMatch)
        }
    }

    // MARK: - Start und Hilfen

    private var launchedAt = Date()

    private func launch(delivery: String? = nil, target: String? = nil, delay: Int = 0, diag: Bool = false,
                        diskStore: Bool = false, resetStore: Bool = false, seedItem: String? = nil) {
        app.launchArguments = ["enable-testing", "uitest-reminders-list", "-AppleLanguages", "(en)", "-AppleLocale", "en_GB",
                               "-smartRemindersEnabled", "YES"]
        app.launchEnvironment = [:]
        if diag { app.launchArguments.append("uitest-notifications-diag") }
        if diskStore { app.launchArguments.append("uitest-disk-store") }
        if resetStore { app.launchArguments.append("uitest-reset-store") }
        if let delivery {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery
        }
        if let target {
            app.launchArguments.append("uitest-reminder-tap")
            app.launchEnvironment["UITEST_REMINDER_TARGET"] = target
            if delay > 0 { app.launchEnvironment["UITEST_REMINDER_DELAY"] = String(delay) }
        }
        if let seedItem {
            app.launchArguments.append("uitest-seed-session")
            app.launchEnvironment["UITEST_SEED_ITEM"] = seedItem
        }
        app.launch()
        launchedAt = Date()
        allowNotificationsIfAsked()
    }

    /// Mitteilungs-Rueckfrage erlauben (geplante Anfragen brauchen das Recht); Health-Blaetter ablehnen.
    private func allowNotificationsIfAsked() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons.matching(NSPredicate(format: "label == 'Allow' OR label == 'Erlauben'")).firstMatch
        if allow.waitForExistence(timeout: 3) { allow.tap() }
        app.dismissHealthSheetIfAny()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private var highlights: XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'reminder.highlight.'"))
    }

    private func selectedTab() -> Int? {
        let buttons = app.tabBars.buttons
        for i in 0..<buttons.count where buttons.element(boundBy: i).isSelected { return i }
        return nil
    }

    private func pause(_ seconds: TimeInterval) {
        let never = XCTestExpectation(description: "Wartezeit")
        never.isInverted = true
        _ = XCTWaiter().wait(for: [never], timeout: seconds)
    }

    private func assertSelectedTab(_ index: Int, _ what: String, timeout: TimeInterval = 20) {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline, selectedTab() != index { pause(0.5) }
        XCTAssertEqual(selectedTab(), index, what)
    }

    /// Genau diese Zeile ist gerahmt (keine andere) und ohne eigenes Scrollen sichtbar: bereit zum Start.
    private func assertOnlyHighlighted(_ rowId: String, row: XCUIElement, _ what: String) {
        XCTAssertTrue(element("reminder.highlight.\(rowId)").waitForExistence(timeout: 20),
                      "\(what): Rahmen reminder.highlight.\(rowId) fehlt")
        XCTAssertEqual(highlights.count, 1, "\(what): nur die Zeile des Ziels darf gerahmt sein")
        let hittable = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isHittable == true"), object: row)
        XCTAssertEqual(XCTWaiter().wait(for: [hittable], timeout: 10), .completed, "\(what): Zeile nicht im Bild")
        XCTAssertTrue(app.tabBars.firstMatch.exists, "\(what): es darf nichts gestartet sein")
    }

    /// Liefert die Datei und liest aus der Diagnose, was die App fuer die Erinnerung plant: Die Erinnerung muss
    /// angenommen und geplant sein, ihr geplantes Ziel muss genau der gelieferte Inhalt sein. Gibt das geplante Ziel
    /// als JSON wie userInfo["target"] zurueck (Eingabe fuer `uitest-reminder-tap`).
    private func deliverAndPlannedTapTarget(_ delivery: Json, _ r: ReminderInfo, _ what: String) throws -> String {
        let planned = try deliverAndReadDiag(delivery, "\(what): gelieferte Erinnerung \(r.itemId) angenommen und geplant", persistStore: true)
        let target = try XCTUnwrap(planned.compactMap(\.target).first, "\(what): Diagnose nennt kein Ziel (target=)")
        XCTAssertTrue(planned.allSatisfy { $0.target == target }, "\(what): uneinheitliches Ziel \(planned)")
        let parts = target.split(separator: ":", maxSplits: 1).map(String.init)
        XCTAssertEqual(parts.count, 2, "\(what): geplantes Ziel ohne Kennung: \(target)")
        XCTAssertEqual(json(["type": parts[0], "id": parts.count > 1 ? parts[1] : ""]), tapTarget(r),
                       "\(what): geplantes Ziel \(target) ist nicht der gelieferte Inhalt \(r.targetItemId)")
        app.terminate()
        return json(["type": parts[0], "id": parts.count > 1 ? parts[1] : ""])
    }

    /// Liefert die Datei (Annahme und Planung per Diagnose belegt) und tippt dann im Kaltstart auf das geplante Ziel:
    /// Tab und Rahmen genau am Inhalt.
    private func deliverAndTap(_ path: String, _ what: String) throws {
        let delivery = try file(path)
        let r = try info(delivery)
        let target = try targetRow(delivery, r)
        let planned = try deliverAndPlannedTapTarget(delivery, r, what)
        launch(target: planned, diskStore: true)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        assertSelectedTab(target.tab, "\(what): falscher Tab")
        assertOnlyHighlighted(target.rowId, row: target.row, what)
    }

    // MARK: - Diagnose der geplanten Mitteilungen

    private struct DiagLine: Equatable {
        let itemId: String, weekday: String, time: String, text: String, cancelledToday: Bool, target: String?
    }

    private func diagLines() -> [DiagLine] {
        let value = (element("reminder.diag.pending").value as? String) ?? ""
        return value.split(separator: "\n").compactMap { raw in
            let f = raw.components(separatedBy: " | ")
            guard f.count >= 4 else { return nil }
            let extra = f.dropFirst(4)
            let target = extra.first { $0.hasPrefix("target=") }.map { String($0.dropFirst("target=".count)) }
            return DiagLine(itemId: f[0], weekday: f[1], time: f[2], text: f[3],
                            cancelledToday: extra.contains("cancelledToday"), target: target)
        }
    }

    private func lines(_ itemId: String) -> [DiagLine] { diagLines().filter { $0.itemId == itemId } }

    /// Einstellungen (Zahnrad) -> "Smart Reminders"; Diagnose-Element muss erscheinen.
    private func openSmartRemindersDiag() {
        let gear = app.buttons["gearshape"]
        XCTAssertTrue(gear.waitForExistence(timeout: 30), "Einstellungen-Knopf fehlt")
        gear.tap()
        let link = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Smart Reminders'")).firstMatch
        for _ in 0..<10 where !link.exists { app.swipeUp() }
        for _ in 0..<5 where !link.isHittable { app.swipeUp() }
        XCTAssertTrue(link.isHittable, "Zeile Smart Reminders nicht antippbar")
        link.tap()
        let diag = element("reminder.diag.pending")
        for _ in 0..<6 where !diag.waitForExistence(timeout: 3) { app.swipeUp() }
        XCTAssertTrue(diag.exists, "Diagnose reminder.diag.pending fehlt (uitest-notifications-diag)")
    }

    /// Wartet, bis die Diagnose die Bedingung erfuellt (Planung laeuft asynchron).
    @discardableResult
    private func waitForDiag(_ what: String, timeout: TimeInterval = 20,
                             _ condition: ([DiagLine]) -> Bool) -> [DiagLine] {
        let deadline = Date().addingTimeInterval(timeout)
        var current = diagLines()
        while !condition(current), Date() < deadline {
            pause(0.5)
            current = diagLines()
        }
        XCTAssertTrue(condition(current), "\(what); Diagnose: \(current)")
        return current
    }

    private var todayName: String {
        ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"][Calendar.current.component(.weekday, from: Date()) - 1]
    }

    /// Liefert die Datei, oeffnet die Diagnose und gibt die Zeilen der Erinnerung zurueck (mindestens eine).
    private func deliverAndReadDiag(_ delivery: Json, _ what: String, persistStore: Bool = false) throws -> [DiagLine] {
        let r = try info(delivery)
        if app.state != .notRunning { app.terminate() }
        launch(delivery: deliveryString(delivery), diag: true, diskStore: persistStore, resetStore: persistStore)
        openSmartRemindersDiag()
        let all = waitForDiag(what) { !$0.filter { $0.itemId == r.itemId }.isEmpty }
        return all.filter { $0.itemId == r.itemId }
    }

    /// Nimmt die Erinnerung zurueck (gleiche itemId wird danach neu geliefert).
    private func withdrawReminder(_ itemId: String) {
        if app.state != .notRunning { app.terminate() }
        launch(delivery: json(["format": "hhhaven.delivery/2", "deliveryId": UUID().uuidString.lowercased(),
                               "source": "claude", "createdAt": "2026-12-06T10:00:00Z", "why": "UI-Test",
                               "items": [["kind": "withdrawal", "itemId": itemId]]]))
        _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
        app.terminate()
    }

    // MARK: - AC-1 Lieferprobe (erster roter Test)

    /// Verhalten: Zazen 25 samt Erinnerung geliefert; der simulierte Tipp oeffnet ohne Zutun genau "Zazen 25"
    /// (Tab Meditation, Zeile gerahmt, bereit zum Start), im Kaltstart und bei laufender App.
    func testTapZazen25ReminderOpensZazen25() throws {
        let delivery = try file(zazen)
        let r = try info(delivery)
        let target = try targetRow(delivery, r)
        XCTAssertEqual(r.targetItemId, "claude.zazen-25")

        // Lieferung angenommen und geplant; Tipp-Ziel ist das, was die App fuer die Erinnerung plant.
        let planned = try deliverAndPlannedTapTarget(delivery, r, "Zazen 25")

        // Kaltstart: Tipp vor der Oberflaeche
        launch(target: planned, diskStore: true)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        assertSelectedTab(0, "Kaltstart: Tab Meditation erwartet")
        assertOnlyHighlighted(target.rowId, row: target.row, "Kaltstart Zazen 25")
        app.terminate()

        // Laufende App: erst Tab Workout, dann kommt der Tipp an. Start samt Health-/Mitteilungs-Blaettern dauert bis
        // ~30 s; 60 s Verzoegerung lassen genug Abstand fuer den Tabwechsel davor.
        let delay = 60
        launch(target: planned, delay: delay, diskStore: true)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        app.tabBars.buttons.element(boundBy: 1).tap()
        assertSelectedTab(1, "Aufbau: vor dem Tipp Tab Workout", timeout: 5)
        XCTAssertGreaterThan(launchedAt.addingTimeInterval(TimeInterval(delay)).timeIntervalSinceNow, 0,
                             "Aufbau: Tipp kam schon vor dem Tabwechsel an")
        assertSelectedTab(0, "Laufende App: Tipp muss Meditation oeffnen",
                          timeout: max(5, launchedAt.addingTimeInterval(TimeInterval(delay) + 20).timeIntervalSinceNow))
        assertOnlyHighlighted(target.rowId, row: target.row, "Laufende App Zazen 25")
    }

    // MARK: - AC-2 Raster

    /// Verhalten: Die Erinnerung an "Kraft zu Hause" oeffnet Workout und rahmt genau dieses Programm.
    func testTapKraftZuHauseReminderOpensProgram() throws {
        try deliverAndTap(kraft, "Kraft zu Hause")
    }

    /// Verhalten: Die Erinnerung an die Karte "Schlaf-Check" oeffnet "Heute" (Tab Tracker) und rahmt die Karte.
    func testTapSchlafCheckReminderOpensCard() throws {
        let r = try info(try file(schlafCheck))
        XCTAssertEqual(r.targetType, "card")
        try deliverAndTap(schlafCheck, "Schlaf-Check")
        XCTAssertTrue(element("reminder.highlight.card-\(r.targetItemId)").exists)
    }

    // MARK: - AC-3 Wenn-dann-Anker

    /// Verhalten: Geplant ist genau der Satz "Nach dem Zähneputzen eine Minute atmen" zur gelieferten Uhrzeit an den
    /// gelieferten Wochentagen.
    func testWennDannAnkerPlannedRequestInDiagnosis() throws {
        let delivery = try file(wennDann)
        let r = try info(delivery)
        XCTAssertEqual(r.message, "Nach dem Zähneputzen eine Minute atmen")
        let planned = try deliverAndReadDiag(delivery, "Wenn-dann-Anker geplant")
        XCTAssertEqual(Set(planned.map(\.weekday)), Set(r.weekdays), "Wochentage")
        XCTAssertEqual(planned.count, r.weekdays.count, "je Wochentag genau eine Anfrage")
        XCTAssertTrue(planned.allSatisfy { $0.time == r.time && $0.text == r.message }, "Uhrzeit/Text: \(planned)")
    }

    // MARK: - AC-15 Diagnose zeigt die geplante Anfrage

    /// Verhalten: Fuer Zazen 25 ist je gelieferten Wochentag eine Anfrage mit Uhrzeit und Text geplant.
    func testDiagShowsPlannedZazenRequest() throws {
        let delivery = try file(zazen)
        let r = try info(delivery)
        let planned = try deliverAndReadDiag(delivery, "Zazen 25 geplant")
        XCTAssertEqual(Set(planned.map(\.weekday)), Set(r.weekdays))
        XCTAssertTrue(planned.allSatisfy { $0.time == r.time && $0.text == r.message }, "\(planned)")
    }

    // MARK: - AC-14 Inhalt geloescht

    /// Verhalten: Wird Zazen 25 entfernt (Ruecknahme des Inhalts), ist fuer die Erinnerung nichts mehr geplant.
    func testDeletedZazenLeavesNoPlannedRequest() throws {
        let delivery = try file(zazen)
        let r = try info(delivery)
        XCTAssertFalse(try deliverAndReadDiag(delivery, "Vorher geplant").isEmpty)
        app.terminate()
        launch(delivery: json(["format": "hhhaven.delivery/2", "deliveryId": UUID().uuidString.lowercased(),
                               "source": "claude", "createdAt": "2026-12-06T10:00:00Z", "why": "UI-Test",
                               "items": [["kind": "withdrawal", "itemId": r.targetItemId]]]), diag: true)
        openSmartRemindersDiag()
        waitForDiag("Nach dem Entfernen von Zazen 25 darf fuer \(r.itemId) nichts geplant sein") {
            $0.allSatisfy { $0.itemId != r.itemId }
        }
    }

    /// Verhalten (Adversary, AC-14, Entscheidung 8): Zazen 25 samt Erinnerung ist geliefert und geplant; wird das Preset in
    /// der App geloescht (Meditation-Reiter, Bearbeiten, Loeschen, Rueckfrage bestaetigen), zeigt die Diagnose OHNE
    /// Neustart keine Zeile mit der Erinnerungs-itemId mehr (die angemeldeten Anfragen sind abgeraeumt).
    func testDeletingZazenInAppRemovesPlannedRequestWithoutRestart() throws {
        let delivery = try file(zazen)
        let r = try info(delivery)
        let content = try XCTUnwrap(items(delivery).first { $0["itemId"] as? String == r.targetItemId })
        let name = try XCTUnwrap(content["name"] as? String)
        XCTAssertFalse(try deliverAndReadDiag(delivery, "Vorher geplant", persistStore: true).isEmpty)

        // Zurueck zu den Reitern (ohne Neustart)
        let tabs = app.tabBars.firstMatch
        for _ in 0..<4 where !tabs.isHittable {
            let back = app.navigationBars.buttons.element(boundBy: 0)
            if back.exists && back.isHittable { back.tap() } else { app.swipeDown() }
            _ = tabs.waitForExistence(timeout: 2)
        }
        XCTAssertTrue(tabs.isHittable, "Reiter-Leiste nicht erreichbar")
        app.tabBars.buttons.element(boundBy: 0).tap()

        // Preset in der App loeschen
        let title = app.staticTexts[name].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 20), "Zazen 25 fehlt im Meditation-Reiter")
        for _ in 0..<10 where !title.isHittable { app.swipeUp() }
        if !title.isHittable { for _ in 0..<10 where !title.isHittable { app.swipeDown() } }
        XCTAssertTrue(title.isHittable, "Zazen 25 nicht sichtbar/antippbar")
        let edit = app.buttons.matching(identifier: "Bearbeiten").allElementsBoundByIndex
            .filter { $0.isHittable && $0.frame.midY > title.frame.midY && $0.frame.midY - title.frame.midY < 150 }
            .min { $0.frame.midY < $1.frame.midY }
        XCTAssertNotNil(edit, "Bearbeiten-Knopf unter \(name) fehlt")
        edit?.tap()
        // Sprache Englisch: Editor erkennt man am Knopf "Cancel", Loeschen heisst "Delete" (Rueckfrage `Delete “<Name>”?`)
        XCTAssertTrue(app.buttons["Cancel"].waitForExistence(timeout: 10), "Atem-Editor oeffnet nicht")
        let delete = app.buttons["Delete"].firstMatch
        for _ in 0..<8 where !(delete.exists && delete.isHittable) { app.swipeUp() }
        XCTAssertTrue(delete.exists && delete.isHittable, "Delete fehlt im Editor")
        let formFrame = delete.frame
        delete.tap()
        let question = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Delete “'")).firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 10), "Rueckfrage 'Delete “\(name)”?' fehlt")
        app.questionButton("Delete", excluding: formFrame)?.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: app.staticTexts[name].firstMatch)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 15), .completed, "Preset nach dem Loeschen noch da")

        // Diagnose ohne Neustart erneut lesen
        openSmartRemindersDiag()
        waitForDiag("Nach dem Loeschen in der App darf fuer \(r.itemId) nichts mehr angemeldet sein (ohne Neustart)") {
            $0.allSatisfy { $0.itemId != r.itemId }
        }
    }

    // MARK: - AC-12 Echter Weg: Sitzung von Zazen 25, Neustart

    /// Zazen-25-Lieferung (20:00) mit eindeutigen Kennungen und einer Uhrzeit kurz nach jetzt, an allen Tagen.
    private func zazenToday(_ suffix: String, shortSections: Bool = false) throws -> (Json, ReminderInfo, String) {
        var delivery = try file(zazen2000)
        let now = Date()
        let soon = Calendar.current.date(byAdding: .minute, value: 30, to: now)!
        guard Calendar.current.isDate(soon, inSameDayAs: now) else {
            throw XCTSkip("Zu nah an Mitternacht: die Erinnerung stuende heute nicht mehr an")
        }
        let c = Calendar.current.dateComponents([.hour, .minute], from: soon)
        let time = String(format: "%02d:%02d", c.hour!, c.minute!)
        let original = try info(delivery)
        let contentId = "\(original.targetItemId)-s10\(suffix)"
        var list = items(delivery)
        for i in list.indices {
            if list[i]["kind"] as? String == "reminder" {
                list[i]["itemId"] = "\(original.itemId)-s10\(suffix)"
                list[i]["time"] = time
                list[i]["weekdays"] = ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"]
                var t = (list[i]["target"] as? Json) ?? [:]
                t["itemId"] = contentId
                list[i]["target"] = t
            } else if list[i]["itemId"] as? String == original.targetItemId {
                list[i]["itemId"] = contentId
                list[i]["name"] = "Zazen 25 S10\(suffix)"
                if shortSections, var sections = list[i]["sections"] as? [Json] {
                    for s in sections.indices { sections[s]["seconds"] = s == 0 ? 10 : 5 }
                    list[i]["sections"] = sections
                }
            }
        }
        delivery["items"] = list
        return (delivery, try info(delivery), contentId)
    }

    /// Verhalten: Eine per Seed gespeicherte Sitzung von Zazen 25 laesst die heutige Mitteilung entfallen; nach einem
    /// Neustart bleibt das so, die anderen Tage bleiben geplant.
    func testRealSessionOfZazenCancelsTodaysNotificationAndSurvivesRestart() throws {
        let suffix = String(UUID().uuidString.prefix(6)).lowercased()
        let (delivery, r, contentId) = try zazenToday(suffix)

        launch(delivery: deliveryString(delivery), diag: true, diskStore: true, resetStore: true)
        openSmartRemindersDiag()
        waitForDiag("Vorher: Anfrage fuer heute geplant") { lines in
            lines.contains { $0.itemId == r.itemId && $0.weekday == self.todayName && !$0.cancelledToday }
        }
        app.terminate()

        launch(diag: true, diskStore: true, seedItem: contentId)
        openSmartRemindersDiag()
        waitForDiag("Nach der Sitzung: heute entfaellt (cancelledToday)") { lines in
            lines.contains { $0.itemId == r.itemId && $0.weekday == self.todayName && $0.cancelledToday }
        }
        app.terminate()

        launch(diag: true, diskStore: true)
        openSmartRemindersDiag()
        let after = waitForDiag("Nach Neustart: heute weiter entfallen") { lines in
            lines.contains { $0.itemId == r.itemId && $0.weekday == self.todayName && $0.cancelledToday }
        }
        let others = after.filter { $0.itemId == r.itemId && $0.weekday != todayName }
        XCTAssertEqual(others.count, 6, "die anderen Tage bleiben geplant: \(others)")
        XCTAssertTrue(others.allSatisfy { !$0.cancelledToday }, "morgen weiter geplant")
    }

    /// Verhalten: Eine ueber die Oberflaeche gespielte (kurze) Sitzung von Zazen 25 laesst die heutige Mitteilung
    /// entfallen. Abschnitte fuer den Simulator auf 10 s und 5 s gekuerzt.
    func testPlayedZazenSessionCancelsTodaysNotification() throws {
        let suffix = String(UUID().uuidString.prefix(6)).lowercased()
        let (delivery, r, _) = try zazenToday(suffix, shortSections: true)
        launch(delivery: deliveryString(delivery), diag: true)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30))
        app.tabBars.buttons.element(boundBy: 0).tap()

        let title = app.staticTexts["Zazen 25 S10\(suffix)"].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 30), "Gelieferte Meditation fehlt in der Liste")
        for _ in 0..<10 where !title.isHittable { app.swipeUp() }
        let rowY = title.frame.midY
        let start = app.buttons.matching(NSPredicate(format: "label == 'Start'")).allElementsBoundByIndex
            .first { $0.isHittable && abs($0.frame.midY - rowY) < 60 }
        try XCTUnwrap(start, "Start-Knopf neben der Meditation fehlt").tap()
        app.handleProgramStartHealthPrompts()
        let section = element("atem.session.sectionLabel")
        XCTAssertTrue(section.waitForExistence(timeout: 20), "Sitzung startet nicht")
        let ended = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: section)
        XCTAssertEqual(XCTWaiter().wait(for: [ended], timeout: 90), .completed, "Sitzung endet nicht von selbst")
        app.dismissHealthSheetIfAny()

        // Planung nach dem Neustart liest das Tagebuch (die Sitzung ist dort mit Kennung gespeichert).
        app.terminate()
        launch(diag: true)
        openSmartRemindersDiag()
        waitForDiag("Nach der gespielten Sitzung: heute entfaellt") { lines in
            lines.contains { $0.itemId == r.itemId && $0.weekday == self.todayName && $0.cancelledToday }
        }
    }

    // MARK: - AC-10 Wirkung je Angabe

    /// Liefert a, liest die Diagnose, nimmt die Erinnerung zurueck, liefert b, liest erneut.
    private func pair(_ name: String) throws -> (a: [DiagLine], b: [DiagLine], ra: ReminderInfo, rb: ReminderInfo) {
        let da = try file("valid/reminder-wirkung-\(name)-a.json"), db = try file("valid/reminder-wirkung-\(name)-b.json")
        let ra = try info(da), rb = try info(db)
        let a = try deliverAndReadDiag(da, "\(name)-a geplant")
        withdrawReminder(ra.itemId)
        let b = try deliverAndReadDiag(db, "\(name)-b geplant")
        return (a, b, ra, rb)
    }

    /// Verhalten: Nur die Uhrzeit verschieden -> verschiedene geplante Zeit, sonst gleich.
    func testTimeDifferenceShowsInDiagnosis() throws {
        let p = try pair("uhrzeit")
        XCTAssertNotEqual(p.ra.time, p.rb.time, "Aufbau: Uhrzeiten gleich")
        XCTAssertTrue(p.a.allSatisfy { $0.time == p.ra.time })
        XCTAssertTrue(p.b.allSatisfy { $0.time == p.rb.time })
        XCTAssertEqual(Set(p.a.map(\.weekday)), Set(p.b.map(\.weekday)))
    }

    /// Verhalten: Nur die Wochentage verschieden -> verschiedene geplante Tage.
    func testWeekdaysDifferenceShowsInDiagnosis() throws {
        let p = try pair("wochentage")
        XCTAssertNotEqual(Set(p.ra.weekdays), Set(p.rb.weekdays), "Aufbau: Wochentage gleich")
        XCTAssertEqual(Set(p.a.map(\.weekday)), Set(p.ra.weekdays))
        XCTAssertEqual(Set(p.b.map(\.weekday)), Set(p.rb.weekdays))
    }

    /// Verhalten: Nur der Text verschieden -> verschiedener Mitteilungstext.
    func testTextDifferenceShowsInDiagnosis() throws {
        let p = try pair("text")
        XCTAssertNotEqual(p.ra.message, p.rb.message, "Aufbau: Texte gleich")
        XCTAssertTrue(p.a.allSatisfy { $0.text == p.ra.message })
        XCTAssertTrue(p.b.allSatisfy { $0.text == p.rb.message })
    }

    /// Verhalten: Ziel Meditation -> Antippen oeffnet genau diese Meditation (Tab und Zeile gerahmt).
    func testTapTargetMeditationOpensThatMeditation() throws {
        try deliverAndTap("valid/reminder-wirkung-ziel-meditation.json", "Ziel Meditation")
    }

    /// Verhalten: Ziel Atemuebung -> Antippen oeffnet genau diese Atemuebung.
    func testTapTargetBreathOpensThatBreath() throws {
        try deliverAndTap("valid/reminder-wirkung-ziel-atem.json", "Ziel Atemuebung")
    }

    /// Verhalten: Ziel Workout-Programm -> Antippen oeffnet genau dieses Programm.
    func testTapTargetWorkoutOpensThatProgram() throws {
        try deliverAndTap("valid/reminder-wirkung-ziel-workout.json", "Ziel Programm")
    }

    /// Verhalten: Ziel Karte -> Antippen oeffnet "Heute" und rahmt genau diese Karte.
    func testTapTargetCardOpensThatCard() throws {
        try deliverAndTap("valid/reminder-wirkung-ziel-karte.json", "Ziel Karte")
    }
}
