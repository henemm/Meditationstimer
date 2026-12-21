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
//  #238 (S10b, Epic #160, Spec DOCS/specs/features/feature-238-s10b-erinnerung.md): Folgewoche nach "erledigt" (AC-1,
//  Lieferprobe zuerst), Neuplanen bei Vordergrund und Tageswechsel (AC-2), item_update am echten Speicher (AC-3),
//  Kette (AC-4: alle Lieferungen kommen aus `Contracts/deliveries/vertrag/<datei>.json`, Feld `delivery` bzw.
//  `update.delivery`; auch Ruecknahmen nehmen ihre Fassung aus dem Paar), Mitternacht ohne Ueberspringen (AC-6, Entscheidung 10:
//  Uhrzeit relativ zur Testzeit, Erwartung aus derselben Kalenderrechnung) und keine erzwungene Sprache (AC-8).
//  Diagnose-Zeile seit #238 (Entscheidung 6): am Ende `| next=<ISO-Datum>` aus `nextTriggerDate()` des Triggers, `next=-`
//  bei nil. Einmal-Anfrage (heute erledigt, Ausloesung steht noch an) = next am selben Wochentag in 7 Tagen.
//  Das Sitzungstagebuch ueberdauert Starts: Tests mit Sitzung geben Inhalt und Erinnerung ein Suffix (sonst waere ein
//  frueherer Lauf von heute schon "erledigt").
//  `testYesterdayDoneDoesNotSuppressToday` setzt voraus, dass `UITEST_SEED_DAYS_AGO` auch fuer `UITEST_SEED_ITEM` gilt
//  (Sitzung N Tage zurueck, 12:00 Ortszeit, wie bei den Health-Einheiten #229).
//
//  #243 (S10c, Epic #160, Spec DOCS/specs/features/feature-243-s10c-erinnerung-dauerhaft.md): Leiter nach "erledigt"
//  (AC-1 Lieferprobe `vertrag/s10c-abendruhe-taeglich.json`, AC-3 `vertrag/s10c-sechs-taeglich.json`, AC-5 update/withdraw/
//  Loeschen). Diagnose-Zeile seit #243 (Entscheidung 7): Wochentag-Feld `<wochentag>` fuer Woche 1, `<wochentag>+w<k>` fuer
//  Leiterstufe k; `DiagLine.weekday` ist immer der reine Wochentag, `DiagLine.week` die Stufe. Helfer, die je Wochentag genau
//  eine Zeile erwarten (`matchesDone`, Zaehlvergleiche), werten nur Woche 1 aus.
//
//  #246 (S12 Schnitt 4, Epic #160, Spec DOCS/specs/features/feature-246-s12d-erinnerung-systemgrenze.md): Systemgrenze.
//  `testSixClaudePlusOwnDailyStayWithinSystemLimit` (Lieferprobe, `vertrag/s10c-sechs-taeglich.json` plus vier eigene taegliche
//  Erinnerungen aus dem Altbestand): Startargument `uitest-seed-own-reminders` mit `UITEST_OWN_REMINDERS=<n>` (nur DEBUG, legt n
//  eigene Erinnerungen ohne Ziel idempotent im echten Speicher an, Diagnose-itemId `-`); Diagnose zaehlt hoechstens 60 Zeilen.
//
//  Sprache: keine erzwungen (CI englisch, lokal evtl. deutsch); gesucht wird ueber Kennungen, gelieferte Namen und
//  Zustaende. Wo die App keine Kennung hat (Systemabfrage, Loeschen-Knopf, Start-Knopf), stehen beide Sprachen.
//  Hauptschalter `smartRemindersEnabled` per Startargument an (Claude-Erinnerungen nur dann geplant).
//  Tab-Knoepfe haben keine Kennung: positionsbasiert (0 Meditation, 1 Workout, 2 Tracker/Heute, 3 Erfolge).
//

import XCTest

final class ReminderLieferungUITests: XCTestCase {
    var app: XCUIApplication!
    /// Kennungen, die der Teardown per Ruecknahme entfernt (Erinnerungen und Inhalte).
    private var withdrawIds: [String] = []
    /// #246: Test hat Altbestand eigener Erinnerungen angelegt; der Teardown raeumt ihn (`UITEST_OWN_REMINDERS=0`).
    private var seededOwnReminders = false

    // Beispieldateien (Spec, Abschnitt "Beispielinhalte")
    private let zazen = "vertrag/s10-zazen-25-erinnerung.json"
    private let zazen2000 = "vertrag/s10b-zazen-25-2000.json"
    private let kraft = "vertrag/s10-kraft-zu-hause-erinnerung.json"
    private let schlafCheck = "vertrag/s10-schlaf-check-erinnerung.json"
    private let wennDann = "vertrag/s10-wenn-dann-anker.json"
    private let abendruhe = "vertrag/s10c-abendruhe-taeglich.json"
    private let kraftFolgewoche = "vertrag/s10b-kraft-zu-hause-folgewoche.json"
    private let sechsTaeglich = "vertrag/s10c-sechs-taeglich.json"
    private let cal = Calendar.current

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        if !withdrawIds.isEmpty || seededOwnReminders {
            if app.state != .notRunning { app.terminate() }
            // Ruecknahme der Lieferung und (falls angelegt) Altbestand eigener Erinnerungen entfernen, im selben Start
            launch(delivery: withdrawIds.isEmpty ? nil : withdrawalString(withdrawIds), ownReminders: seededOwnReminders ? 0 : nil)
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
            withdrawIds = []
            seededOwnReminders = false
        }
        super.tearDown()
    }

    // MARK: - Lieferungen aus den Beispieldateien

    private typealias Json = [String: Any]

    private func json(_ object: Any) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: object), as: UTF8.self)
    }

    /// Ganze Paar-Datei unter `Contracts/deliveries/`.
    private func root(_ relativePath: String, file: StaticString = #filePath) throws -> Json {
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries").standardized.appendingPathComponent(relativePath)
        return try XCTUnwrap(try JSONSerialization.jsonObject(with: try Data(contentsOf: url)) as? Json)
    }

    /// Feld `delivery` der Paar-Datei.
    private func file(_ relativePath: String) throws -> Json {
        try XCTUnwrap(try root(relativePath)["delivery"] as? Json, "\(relativePath): delivery fehlt")
    }

    /// Ruecknahme der Kennungen; Umschlag (Fassung, Quelle) aus dem Paar der Lieferprobe, kein handgeschriebenes Format.
    private func withdrawalString(_ ids: [String]) -> String {
        var d = (try? file(zazen2000)) ?? [:]
        d["deliveryId"] = UUID().uuidString.lowercased()
        d["why"] = "UI-Test Ruecknahme"
        d["items"] = ids.map { ["kind": "withdrawal", "itemId": $0] }
        return json(d)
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
        default: return (0, r.targetItemId, element("atem.row.\(name).info"))
        }
    }

    // MARK: - Start und Hilfen

    private var launchedAt = Date()

    private func launch(delivery: String? = nil, target: String? = nil, delay: Int = 0, diag: Bool = false,
                        diskStore: Bool = false, resetStore: Bool = false, seedItem: String? = nil, seedDaysAgo: Int? = nil,
                        seedMeditationMinutes: Int? = nil, ownReminders: Int? = nil) {
        app.launchArguments = ["enable-testing", "uitest-reminders-list", "-smartRemindersEnabled", "YES"]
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
            if let seedDaysAgo { app.launchEnvironment["UITEST_SEED_DAYS_AGO"] = String(seedDaysAgo) }
        }
        if let seedMeditationMinutes {   // #246: eigene Erinnerungen ohne Ziel werden ueber eine Health-Einheit von heute erledigt
            app.launchArguments.append("uitest-seed-session")
            app.launchEnvironment["UITEST_SEED_KIND"] = "meditation"
            app.launchEnvironment["UITEST_SEED_MINUTES"] = String(seedMeditationMinutes)
        }
        if let ownReminders {   // #246 Entscheidung 7: Altbestand eigener Erinnerungen
            app.launchArguments.append("uitest-seed-own-reminders")
            app.launchEnvironment["UITEST_OWN_REMINDERS"] = String(ownReminders)
        }
        app.launch()
        launchedAt = Date()
        allowNotificationsIfAsked()
    }

    /// Mitteilungs-Rueckfrage erlauben (geplante Anfragen brauchen das Recht); Health-Blaetter ablehnen.
    private func allowNotificationsIfAsked() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        // Mitteilungs-Abfrage: zweiter Knopf = Erlauben (in jeder Sprache)
        let alert = springboard.alerts.firstMatch
        if alert.waitForExistence(timeout: 3), alert.buttons.count == 2 { alert.buttons.element(boundBy: 1).tap() }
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
        /// `weekday`: reiner Wochentag (englisch klein); `week`: 1 ohne Zusatz, k bei Feld `<wochentag>+w<k>` (#243).
        let itemId: String, weekday: String, week: Int, time: String, text: String, cancelledToday: Bool, target: String?
        /// Feld `next=` (#238): Rohwert, nil = Feld fehlt; "-" = Trigger ohne naechste Ausloesung.
        let nextRaw: String?
        var next: Date? { nextRaw.flatMap(ReminderLieferungUITests.parseISO) }
    }

    static func parseISO(_ raw: String) -> Date? {
        let f = ISO8601DateFormatter()
        for options in [ISO8601DateFormatter.Options.withInternetDateTime, [.withInternetDateTime, .withFractionalSeconds]] {
            f.formatOptions = options
            if let d = f.date(from: raw) { return d }
        }
        return nil
    }

    private func diagLines() -> [DiagLine] {
        let value = (element("reminder.diag.pending").value as? String) ?? ""
        return value.split(separator: "\n").compactMap { raw in
            let f = raw.components(separatedBy: " | ")
            guard f.count >= 4 else { return nil }
            let extra = f.dropFirst(4)
            let target = extra.first { $0.hasPrefix("target=") }.map { String($0.dropFirst("target=".count)) }
            let next = extra.first { $0.hasPrefix("next=") }.map { String($0.dropFirst("next=".count)) }
            // #243 Entscheidung 7: Wochentag-Feld `<wochentag>` (Woche 1) oder `<wochentag>+w<k>` (Leiterstufe k)
            var day = f[1], week = 1
            if let plus = f[1].range(of: "+w") {
                day = String(f[1][..<plus.lowerBound])
                week = Int(f[1][plus.upperBound...]) ?? 0
            }
            return DiagLine(itemId: f[0], weekday: day, week: week, time: f[2], text: f[3],
                            cancelledToday: extra.contains("cancelledToday"), target: target, nextRaw: next)
        }
    }

    private func lines(_ itemId: String) -> [DiagLine] { diagLines().filter { $0.itemId == itemId } }

    /// Einstellungen (Zahnrad) -> "Smart Reminders"; Diagnose-Element muss erscheinen.
    private func openSmartRemindersDiag() {
        let gear = app.buttons["gearshape"]
        XCTAssertTrue(gear.waitForExistence(timeout: 30), "Einstellungen-Knopf fehlt")
        gear.tap()
        let link = element("settings.smartReminders")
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

    private static let dayNames = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]

    private func dayName(_ date: Date) -> String { Self.dayNames[cal.component(.weekday, from: date) - 1] }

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
        launch(delivery: withdrawalString([itemId]))
        _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
        app.terminate()
    }

    // MARK: - #238 Lieferprobe und Folgewoche (Spec feature-238, AC-1, AC-2, AC-3, AC-6)

    /// Lieferprobe aus `vertrag/s10b-zazen-25-2000.json`: Uhrzeit, Kennungen und erwartete Ausloesung.
    private struct Probe {
        let delivery: Json
        let info: ReminderInfo
        let contentId: String
        let contentName: String
        /// Naechste Ausloesung ab Bau der Probe (aus derselben Kalenderrechnung wie die Uhrzeit).
        let occ: Date
        let hour: Int
        let minute: Int
        /// Liegt die naechste Ausloesung heute (dann macht "erledigt" daraus die Folgewoche)?
        var occIsToday: Bool { Calendar.current.isDateInToday(occ) }
    }

    /// Baut die Probe aus dem Paar. Uhrzeit bleibt die des Paars (20:00), wenn sie heute noch ansteht und eine Sitzung von
    /// jetzt im Rueckblick (`lookbackHours`) davor liegt; sonst jetzt + 30 min (Entscheidung 10; nach 23:29 faellt sie auf den
    /// fruehen Morgen von morgen, erwartet wird dann, was dieselbe Rechnung ergibt). Kennungen bekommen ein Suffix, weil
    /// das Tagebuch Starts ueberdauert. `forceRelative`: immer jetzt + 30 min.
    private func probe(_ suffix: String, forceRelative: Bool = false, shortSections: Bool = false) throws -> Probe {
        var delivery = try file(zazen2000)
        let original = try info(delivery)
        let raw = try reminderItem(delivery)
        let lookback = TimeInterval(((raw["lookbackHours"] as? Int) ?? 12) * 3600)
        let parts = original.time.split(separator: ":").compactMap { Int($0) }
        let now = Date()
        var hm = (parts.first ?? 20, parts.count > 1 ? parts[1] : 0)
        if let pairOcc = cal.nextDate(after: now, matching: DateComponents(hour: hm.0, minute: hm.1), matchingPolicy: .nextTime),
           !forceRelative, cal.isDateInToday(pairOcc), pairOcc.timeIntervalSince(now) > 300,
           pairOcc.timeIntervalSince(now) < lookback - 300 {
            // Paar unveraendert (nur Kennungen)
        } else {
            let soon = now.addingTimeInterval(30 * 60)
            let c = cal.dateComponents([.hour, .minute], from: soon)
            hm = (c.hour ?? 0, c.minute ?? 0)
        }
        let time = String(format: "%02d:%02d", hm.0, hm.1)
        let contentId = "\(original.targetItemId)-s10b\(suffix)"
        let contentName = "Zazen 25 S10b\(suffix)"
        var list = items(delivery)
        for i in list.indices {
            if list[i]["kind"] as? String == "reminder" {
                list[i]["itemId"] = "\(original.itemId)-\(suffix)"
                list[i]["time"] = time
                var t = (list[i]["target"] as? Json) ?? [:]
                t["itemId"] = contentId
                list[i]["target"] = t
            } else if list[i]["itemId"] as? String == original.targetItemId {
                list[i]["itemId"] = contentId
                list[i]["name"] = contentName
                if shortSections, var sections = list[i]["sections"] as? [Json] {
                    for s in sections.indices { sections[s]["seconds"] = s == 0 ? 10 : 5 }
                    list[i]["sections"] = sections
                }
            }
        }
        delivery["items"] = list
        let occ = try XCTUnwrap(cal.nextDate(after: Date(), matching: DateComponents(hour: hm.0, minute: hm.1), matchingPolicy: .nextTime))
        return Probe(delivery: delivery, info: try info(delivery), contentId: contentId, contentName: contentName,
                     occ: occ, hour: hm.0, minute: hm.1)
    }

    /// Naechste Ausloesung eines Wochentags um hh:mm ab jetzt (wiederholende Anfrage).
    private func occurrence(_ weekday: String, _ p: Probe) -> Date? {
        guard let n = Self.dayNames.firstIndex(of: weekday) else { return nil }
        return cal.nextDate(after: Date(), matching: DateComponents(hour: p.hour, minute: p.minute, weekday: n + 1),
                            matchingPolicy: .nextTime)
    }

    private func same(_ a: Date?, _ b: Date?) -> Bool {
        guard let a, let b else { return false }
        return abs(a.timeIntervalSince(b)) < 90
    }

    /// Erwartete Zeilen nach "erledigt" jetzt: je Wochentag genau eine; der Wochentag von `occ` mit next = occ + 7 Tage,
    /// falls `occ` heute liegt, sonst occ; alle anderen Wochentage wiederholend (next = naechste Ausloesung).
    /// Seit #243 nur Woche-1-Zeilen (ohne `+w<k>`); die Leiter der folgenden Wochen pruefen die #243-Tests.
    private func matchesDone(_ lines: [DiagLine], _ p: Probe, doneNow: Bool) -> Bool {
        let mine = lines.filter { $0.itemId == p.info.itemId && $0.week == 1 }
        guard mine.count == 7, Set(mine.map(\.weekday)).count == 7 else { return false }
        let occDay = dayName(p.occ)
        return mine.allSatisfy { line in
            if line.weekday == occDay {
                let expected = doneNow && p.occIsToday ? cal.date(byAdding: .day, value: 7, to: p.occ) : p.occ
                return same(line.next, expected)
            }
            return same(line.next, occurrence(line.weekday, p))
        }
    }

    /// Verhalten (AC-1, Lieferprobe, erster roter Test): Zazen 25 um 20:00 an allen Tagen geliefert (Paar s10b). Vorher ist
    /// heute die wiederholende Anfrage geplant. Nach einer Sitzung von Zazen 25 (heute erledigt) steht fuer den heutigen
    /// Wochentag weiter genau eine Zeile, deren naechste Ausloesung derselbe Wochentag in sieben Tagen zur selben Uhrzeit
    /// ist; die anderen Wochentage bleiben wiederholend.
    func testDoneTodayKeepsSameWeekdayNextWeek() throws {
        let p = try probe(String(UUID().uuidString.prefix(6)).lowercased())
        launch(delivery: deliveryString(p.delivery), diag: true, diskStore: true, resetStore: true)
        openSmartRemindersDiag()
        waitForDiag("Vorher: je Wochentag eine Anfrage mit next= naechste Ausloesung (\(p.occ))") {
            self.matchesDone($0, p, doneNow: false)
        }
        app.terminate()

        launch(diag: true, diskStore: true, seedItem: p.contentId)
        openSmartRemindersDiag()
        let expected = p.occIsToday ? cal.date(byAdding: .day, value: 7, to: p.occ)! : p.occ
        waitForDiag("Nach der Sitzung: \(dayName(p.occ)) genau einmal mit next=\(expected), andere Tage wiederholend") {
            self.matchesDone($0, p, doneNow: true)
        }
    }

    /// Verhalten (AC-2): Nach "erledigt" geht die App in den Hintergrund und wird wieder aktiv (Neuplanen beim Vordergrund);
    /// die Diagnose zeigt weiter je Wochentag genau eine Anfrage, heute die Folgewoche.
    func testReactivationReplansAfterDayChange() throws {
        let p = try probe(String(UUID().uuidString.prefix(6)).lowercased())
        launch(delivery: deliveryString(p.delivery), diag: true, diskStore: true, resetStore: true)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30))
        app.terminate()
        launch(diag: true, diskStore: true, seedItem: p.contentId)
        openSmartRemindersDiag()
        waitForDiag("Nach der Sitzung: Folgewoche geplant") { self.matchesDone($0, p, doneNow: true) }

        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10) || app.state == .runningBackgroundSuspended,
                      "App nicht im Hintergrund")
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10), "App nicht wieder aktiv")
        if !element("reminder.diag.pending").waitForExistence(timeout: 5) { openSmartRemindersDiag() }
        waitForDiag("Nach Rueckkehr in den Vordergrund: weiter genau eine Anfrage je Wochentag, heute Folgewoche") {
            self.matchesDone($0, p, doneNow: true)
        }
    }

    /// Verhalten (AC-2, Tageswechsel am echten Speicher): Eine Sitzung von gestern laesst die Mitteilung von heute nicht
    /// entfallen; alle Wochentage sind wiederholend geplant, heute mit der kommenden Ausloesung.
    func testYesterdayDoneDoesNotSuppressToday() throws {
        let p = try probe(String(UUID().uuidString.prefix(6)).lowercased(), forceRelative: true)
        launch(delivery: deliveryString(p.delivery), diag: true, diskStore: true, resetStore: true)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30))
        app.terminate()
        launch(diag: true, diskStore: true, seedItem: p.contentId, seedDaysAgo: 1)
        openSmartRemindersDiag()
        waitForDiag("Sitzung gestern: heute (\(dayName(p.occ))) wiederholend mit next=\(p.occ)") {
            self.matchesDone($0, p, doneNow: false)
        }
    }

    /// Verhalten (AC-3): `item_update` (zweite Lieferung des Paars, gleiche itemId, Revision 2, andere Uhrzeit) aendert die
    /// beim System angemeldeten Anfragen: die Diagnose zeigt die neue Uhrzeit und nicht mehr die alte.
    func testItemUpdateChangesRealPendingRequest() throws {
        let pair = try root(zazen2000)
        let first = try file(zazen2000)
        let update = try XCTUnwrap((pair["update"] as? Json)?["delivery"] as? Json, "\(zazen2000): update.delivery fehlt")
        let r1 = try info(first)
        let newTime = try XCTUnwrap(try reminderItem(update)["time"] as? String)
        XCTAssertNotEqual(newTime, r1.time, "Aufbau: update muss die Uhrzeit aendern")
        XCTAssertEqual(try reminderItem(update)["itemId"] as? String, r1.itemId, "Aufbau: gleiche itemId")

        let before = try deliverAndReadDiag(first, "Vorher: \(r1.time) geplant")
        XCTAssertTrue(before.allSatisfy { $0.time == r1.time }, "\(before)")
        app.terminate()
        launch(delivery: deliveryString(update), diag: true)
        openSmartRemindersDiag()
        let after = waitForDiag("Nach item_update: nur noch \(newTime), je Wochentag eine Anfrage") { lines in
            let mine = lines.filter { $0.itemId == r1.itemId }
            return mine.filter { $0.week == 1 }.count == r1.weekdays.count && mine.allSatisfy { $0.time == newTime }
        }
        XCTAssertFalse(after.contains { $0.itemId == r1.itemId && $0.time == r1.time }, "alte Uhrzeit noch angemeldet")
    }

    // MARK: - #243 Leiter nach "erledigt" (Spec feature-243, AC-1, AC-3, AC-5)

    /// Uhrzeit, die heute noch ansteht und deren Rueckblick eine Sitzung von jetzt enthaelt: die Uhrzeit des Paars, sonst
    /// jetzt + 30 min (wie `probe`, #238 Entscheidung 10; nach 23:29 faellt sie auf morgen, erwartet wird dann, was dieselbe
    /// Rechnung ergibt: keine Leiter).
    private struct Slot {
        let hour: Int, minute: Int
        let occ: Date
        var time: String { String(format: "%02d:%02d", hour, minute) }
        var occIsToday: Bool { Calendar.current.isDateInToday(occ) }
    }

    private func slot(_ pairTime: String, lookbackHours: Int) throws -> Slot {
        let parts = pairTime.split(separator: ":").compactMap { Int($0) }
        let now = Date()
        let lookback = TimeInterval(lookbackHours * 3600)
        var hm = (parts.first ?? 20, parts.count > 1 ? parts[1] : 0)
        let pairOcc = cal.nextDate(after: now, matching: DateComponents(hour: hm.0, minute: hm.1), matchingPolicy: .nextTime)
        if let pairOcc, cal.isDateInToday(pairOcc), pairOcc.timeIntervalSince(now) > 300,
           pairOcc.timeIntervalSince(now) < lookback - 300 {
            // Uhrzeit des Paars bleibt
        } else {
            let c = cal.dateComponents([.hour, .minute], from: now.addingTimeInterval(30 * 60))
            hm = (c.hour ?? 0, c.minute ?? 0)
        }
        let occ = try XCTUnwrap(cal.nextDate(after: now, matching: DateComponents(hour: hm.0, minute: hm.1), matchingPolicy: .nextTime))
        return Slot(hour: hm.0, minute: hm.1, occ: occ)
    }

    /// Die Lieferung mit Suffix an allen Kennungen (Inhalte, Erinnerungen, Ziele) und am Namen der Inhalte, weil das
    /// Tagebuch Starts ueberdauert. `retime(<itemId der Erinnerung im Paar>)` setzt die Uhrzeit (nil = Uhrzeit des Paars).
    private func suffixed(_ delivery: Json, _ suffix: String, retime: (String) -> String? = { _ in nil }) -> Json {
        var d = delivery
        d["items"] = items(delivery).map { item -> Json in
            var i = item
            let id = (item["itemId"] as? String) ?? ""
            i["itemId"] = "\(id)-\(suffix)"
            if item["kind"] as? String == "reminder" {
                if let t = retime(id) { i["time"] = t }
                var target = (item["target"] as? Json) ?? [:]
                if let tid = target["itemId"] as? String { target["itemId"] = "\(tid)-\(suffix)" }
                i["target"] = target
            } else if let name = item["name"] as? String {
                i["name"] = "\(name) \(suffix)"
            }
            return i
        }
        return d
    }

    private func lookbackHours(_ delivery: Json) throws -> Int { (try reminderItem(delivery)["lookbackHours"] as? Int) ?? 12 }

    /// Planungslage aus der Diagnose (nur Zeilen mit gueltigem Wochentag = Erinnerungs-Anfragen): w1 = Woche-1-Zeilen,
    /// n = Erinnerung/Wochentag-Paare mit Leiter (`+w<k>`), r = w1 - n wiederholende; k = clamp(floor((60 - r) / n), 1, 52).
    private struct Lage: CustomStringConvertible {
        let total: Int, w1: Int, n: Int
        var r: Int { w1 - n }
        var k: Int { n == 0 ? 1 : max(1, min((60 - r) / n, 52)) }
        var description: String { "Lage(gesamt \(total), Woche 1 \(w1), R \(r), n \(n), K \(k))" }
    }

    private func lage(_ lines: [DiagLine]) -> Lage {
        let mine = lines.filter { Self.dayNames.contains($0.weekday) }
        let ladders = Set(mine.filter { $0.week >= 2 }.map { "\($0.itemId)|\($0.weekday)" })
        return Lage(total: mine.count, w1: mine.filter { $0.week == 1 }.count, n: ladders.count)
    }

    /// Leiter einer Erinnerung am Wochentag von `occ` (heute erledigt): Woche 1 genau eine Zeile mit next = occ + 7 Tage,
    /// Wochen 2...K lueckenlos mit next = occ + 7k Tage, K >= 2 und K nach Budget aus der Lage; die anderen Wochentage je
    /// genau eine Zeile ohne Leiter; alles zusammen hoechstens 60 Anfragen.
    private func ladderProblems(_ lines: [DiagLine], itemId: String, occ: Date, time: String? = nil) -> [String] {
        var p: [String] = []
        let day = dayName(occ)
        let mine = lines.filter { $0.itemId == itemId }
        let today = mine.filter { $0.weekday == day }.sorted { $0.week < $1.week }
        let weeks = today.map(\.week)
        let k = weeks.max() ?? 0
        let l = lage(lines)
        if today.filter({ $0.week == 1 }).count != 1 { p.append("\(day): nicht genau eine Zeile ohne +w (Woche 1)") }
        if k < 2 { p.append("\(day): keine Zeile \(day)+w2 (Leiter fehlt, nur \(weeks.count) Zeile(n))") }
        if weeks != Array(1...max(k, 1)) { p.append("\(day): Wochen nicht lueckenlos 1...\(k): \(weeks)") }
        for line in today {
            let expected = cal.date(byAdding: .day, value: 7 * line.week, to: occ)
            if !same(line.next, expected) { p.append("\(day) Woche \(line.week): next=\(line.nextRaw ?? "fehlt") statt \(String(describing: expected))") }
        }
        if k >= 2, k != l.k { p.append("\(day): K=\(k) statt K nach Budget \(l)") }
        for other in Self.dayNames where other != day {
            let hits = mine.filter { $0.weekday == other }
            if !hits.isEmpty, hits.count != 1 || hits[0].week != 1 { p.append("\(other): \(hits.count) Zeilen statt einer ohne +w") }
        }
        if l.total > 60 { p.append("ueber dem Budget: \(l)") }
        if let time, !mine.allSatisfy({ $0.time == time }) { p.append("nicht alle Zeilen um \(time): \(Set(mine.map(\.time)))") }
        return p
    }

    /// Wartet auf die Leiter; scheitert mit den Befunden (nicht mit der ganzen Diagnose vorneweg).
    @discardableResult
    private func waitForLadder(_ what: String, itemId: String, occ: Date, time: String? = nil) -> [DiagLine] {
        let deadline = Date().addingTimeInterval(20)
        var current = diagLines()
        while !ladderProblems(current, itemId: itemId, occ: occ, time: time).isEmpty, Date() < deadline {
            pause(0.5)
            current = diagLines()
        }
        let problems = ladderProblems(current, itemId: itemId, occ: occ, time: time)
        XCTAssertTrue(problems.isEmpty, "\(what): \(problems.joined(separator: "; ")); \(lage(current)); Zeilen von \(itemId): "
                      + current.filter { $0.itemId == itemId }.map { "\($0.weekday)+w\($0.week) next=\($0.nextRaw ?? "-")" }.joined(separator: ", "))
        return current
    }

    /// Liefert das Paar s10c (Suffix, Uhrzeit heute bevorstehend), markiert den Inhalt als heute erledigt (Seed-Sitzung)
    /// und liest die Diagnose. Gibt Kennungen und Slot zurueck.
    private func deliverAbendruheAndMarkDone(_ suffix: String) throws -> (r: ReminderInfo, slot: Slot) {
        let pair = try file(abendruhe)
        let s = try slot(try info(pair).time, lookbackHours: try lookbackHours(pair))
        let delivery = suffixed(pair, suffix) { _ in s.time }
        let r = try info(delivery)
        launch(delivery: deliveryString(delivery), diag: true, diskStore: true, resetStore: true)
        openSmartRemindersDiag()
        waitForDiag("Vorher: \(r.itemId) je Wochentag geplant") { lines in
            lines.filter { $0.itemId == r.itemId && $0.week == 1 }.count == r.weekdays.count
        }
        app.terminate()
        launch(diag: true, diskStore: true, seedItem: r.targetItemId)
        openSmartRemindersDiag()
        return (r, s)
    }

    /// Verhalten (AC-1, Lieferprobe, ERSTER roter Test #243): "Abendruhe 12" samt taeglicher Erinnerung (Paar s10c, gab es
    /// vorher nie) ist geliefert, heute steht die Ausloesung noch an, die Meditation ist heute erledigt. Dann ist fuer den
    /// heutigen Wochentag nicht nur die Folgewoche geplant, sondern eine Leiter: Woche 1 (next in 7 Tagen, Wochentag-Feld
    /// ohne Zusatz), Woche 2 als `<wochentag>+w2` (next in 14 Tagen) und so weiter bis K nach Budget.
    func testDoneTodayBuildsLadderOfFollowingWeeks() throws {
        let (r, s) = try deliverAbendruheAndMarkDone(String(UUID().uuidString.prefix(6)).lowercased())
        guard s.occIsToday else {
            // Nach 23:29: die Ausloesung liegt morgen, "erledigt" betrifft sie nicht (Entscheidung 10 aus #238)
            waitForDiag("Ausloesung morgen: keine Leiter") { $0.filter { $0.itemId == r.itemId }.allSatisfy { $0.week == 1 } }
            return
        }
        waitForLadder("Nach der Sitzung: Leiter fuer \(dayName(s.occ)) ab \(s.occ)", itemId: r.itemId, occ: s.occ)
    }

    /// Verhalten (AC-3, an der echten Planung): Sechs taegliche Erinnerungen von Claude (Paar s10c-sechs-taeglich, Grenze 6)
    /// sind geliefert; eine davon ("Abendruhe 6") ist heute erledigt. Die Diagnose zeigt hoechstens 60 Anfragen, und die
    /// Leiter der erledigten Erinnerung hat genau K = clamp(floor((60 - R) / n), 1, 52) Wochen, mit R und n aus der
    /// tatsaechlich geplanten Lage (sechs Claude-Erinnerungen plus ggf. eigene taegliche, z. B. R = 48, n = 1 -> K = 12).
    func testSixDailyClaudeRemindersStayWithinBudget() throws {
        let pair = try file(sechsTaeglich)
        let reminders = items(pair).filter { $0["kind"] as? String == "reminder" }
        XCTAssertEqual(reminders.count, 6, "Aufbau: sechs Erinnerungen im Paar")
        let done = try reminderItem(pair)   // die erste: an Abendruhe 6, wird erledigt
        let doneId = try XCTUnwrap(done["itemId"] as? String)
        let s = try slot(try XCTUnwrap(done["time"] as? String), lookbackHours: try lookbackHours(pair))
        let suffix = String(UUID().uuidString.prefix(6)).lowercased()
        let delivery = suffixed(pair, suffix) { $0 == doneId ? s.time : nil }
        let r = try info(delivery)
        let ids = items(delivery).filter { $0["kind"] as? String == "reminder" }.compactMap { $0["itemId"] as? String }

        launch(delivery: deliveryString(delivery), diag: true, diskStore: true, resetStore: true)
        openSmartRemindersDiag()
        waitForDiag("Vorher: alle sechs Erinnerungen an allen Tagen geplant") { lines in
            ids.allSatisfy { id in lines.filter { $0.itemId == id && $0.week == 1 }.count == 7 }
        }
        app.terminate()

        launch(diag: true, diskStore: true, seedItem: r.targetItemId)
        openSmartRemindersDiag()
        guard s.occIsToday else {
            waitForDiag("Ausloesung morgen: keine Leiter") { $0.allSatisfy { $0.week == 1 } }
            return
        }
        let lines = waitForLadder("Sechs taegliche, eine erledigt: Leiter nach Budget", itemId: r.itemId, occ: s.occ)
        let l = lage(lines)
        XCTAssertLessThanOrEqual(l.total, 60, "hoechstens 60 Anfragen: \(l)")
        XCTAssertLessThanOrEqual(l.total + 4, 64, "mit Reserve hoechstens 64: \(l)")
        XCTAssertGreaterThanOrEqual(l.w1, 42, "sechs taegliche = mindestens 42 Woche-1-Anfragen: \(l)")
        XCTAssertEqual(l.total, l.w1 + l.n * (l.k - 1), "Leiterstufen = n x (K - 1): \(l)")
        for id in ids where id != r.itemId {
            XCTAssertFalse(lines.contains { $0.itemId == id && $0.week >= 2 }, "\(id) ist nicht erledigt, darf keine Leiter haben")
        }
    }

    /// Verhalten (AC-1 #246, Lieferprobe, ERSTER roter Test): Sechs taegliche Erinnerungen von Claude (Paar s10c-sechs-taeglich)
    /// und vier eigene taegliche aus dem Altbestand (`uitest-seed-own-reminders`, `UITEST_OWN_REMINDERS=4`), alles heute
    /// erledigt (Claude je Inhalt per Tagebuch-Sitzung, eigene per Health-Einheit). Die echte Planung (Diagnose) zeigt
    /// (i) die eigenen Erinnerungen (itemId `-`, mindestens vier Uhrzeiten), (ii) hoechstens 60 Zeilen und (iii) keine
    /// Leiterstufe `+w<k>`, solange eine wiederholende Zeile der anderen Wochentage fehlt (Vorrang: wiederholend zuerst).
    func testSixClaudePlusOwnDailyStayWithinSystemLimit() throws {
        try sixClaudePlusOwnDailyStayWithinSystemLimit(own: 4)
    }

    /// Verhalten (AC-1, wie oben): zehn eigene taegliche Erinnerungen statt vier; dieselben Pruefungen.
    func testSixClaudePlusTenOwnDailyStayWithinSystemLimit() throws {
        try sixClaudePlusOwnDailyStayWithinSystemLimit(own: 10)
    }

    private func sixClaudePlusOwnDailyStayWithinSystemLimit(own: Int) throws {
        let pair = try file(sechsTaeglich)
        let suffix = String(UUID().uuidString.prefix(6)).lowercased()
        let delivery = suffixed(pair, suffix)
        let claudeIds = items(delivery).filter { $0["kind"] as? String == "reminder" }.compactMap { $0["itemId"] as? String }
        XCTAssertEqual(claudeIds.count, 6, "Aufbau: sechs Erinnerungen im Paar")
        let targets = Array(Set(items(delivery).filter { $0["kind"] as? String == "reminder" }
            .compactMap { ($0["target"] as? Json)?["itemId"] as? String })).sorted()
        XCTAssertEqual(targets.count, 2, "Aufbau: zwei Inhalte (abendruhe-6, tagesmitte-8)")
        seededOwnReminders = true   // Teardown startet mit UITEST_OWN_REMINDERS=0

        // 1. Lieferung plus Altbestand: alles geplant
        launch(delivery: deliveryString(delivery), diag: true, diskStore: true, resetStore: true, ownReminders: own)
        openSmartRemindersDiag()
        waitForDiag("Vorher: jede der sechs Claude-Erinnerungen angemeldet, hoechstens 60 Anfragen (Systemgrenze)") { lines in
            lines.count <= 60
                && claudeIds.allSatisfy { id in lines.contains { $0.itemId == id && $0.week == 1 } }
        }
        app.terminate()

        // 2. heute erledigt: je Inhalt eine Tagebuch-Sitzung, dann die eigenen ueber eine Health-Einheit
        for target in targets {
            launch(diag: true, diskStore: true, seedItem: target, ownReminders: own)
            openSmartRemindersDiag()   // Sitzung ist nach der Freigabe geschrieben, Planung gelaufen
            app.terminate()
        }
        launch(diag: true, diskStore: true, seedMeditationMinutes: 5, ownReminders: own)
        openSmartRemindersDiag()

        // (i) eigene Erinnerungen sind in der Planung (sonst fehlt der Altbestand, `uitest-seed-own-reminders` wirkt nicht)
        let ownLines = waitForDiag("Altbestand fehlt: keine eigene Erinnerung (itemId -) in der Diagnose, mindestens \(own) "
                                   + "verschiedene Uhrzeiten erwartet (Startargument uitest-seed-own-reminders)") { lines in
            Set(lines.filter { $0.itemId == "-" }.map(\.time)).count >= own
        }.filter { $0.itemId == "-" }
        let ownTimes = Set(ownLines.map(\.time))

        // (ii) hoechstens 60 Anfragen bei iOS (Systemgrenze 64 mit Sicherheitsabstand)
        let all = waitForDiag("Mehr als 60 angemeldete Anfragen (Systemgrenze 64, Budget 60)") { $0.count <= 60 }
        XCTAssertLessThanOrEqual(all.count, 60, "hoechstens 60 Zeilen, ist \(all.count)")

        // (iii) alle wiederholenden Zeilen der anderen Wochentage stehen vor jeder Leiterstufe
        let today = dayName(Date())
        let expected = Self.dayNames.filter { $0 != today }.flatMap { day in
            claudeIds.map { "\($0)|\(day)" } + ownTimes.map { "-|\(day)|\($0)" }
        }
        let present = Set(all.filter { $0.week == 1 }.map { $0.itemId == "-" ? "-|\($0.weekday)|\($0.time)" : "\($0.itemId)|\($0.weekday)" })
        let missing = expected.filter { !present.contains($0) }
        let ladder = all.filter { $0.week >= 2 }
        XCTAssertTrue(missing.isEmpty || ladder.isEmpty,
                      "Leiterstufe(n) \(ladder.map { "\($0.itemId) \($0.weekday)+w\($0.week)" }) angemeldet, obwohl \(missing.count) "
                      + "wiederholende Zeile(n) fehlen: \(missing.prefix(5))")

        // (iv) Ist gekappt worden, loest keine fehlende wiederholende Zeile frueher aus als eine vorhandene (Kappung nach Naehe)
        guard !missing.isEmpty else { return }
        let presentNexts = all.compactMap(\.next)
        let latestPresent = try XCTUnwrap(presentNexts.max(), "Diagnose ohne next=-Felder")
        for key in missing {
            let f = key.split(separator: "|").map(String.init)
            let day = f[1]
            let time = f[0] == "-" ? f[2] : (all.first { $0.itemId == f[0] }?.time ?? "")
            let hm = time.split(separator: ":").compactMap { Int($0) }
            guard hm.count == 2, let weekdayIndex = Self.dayNames.firstIndex(of: day) else {
                XCTFail("Uhrzeit/Wochentag der fehlenden Zeile \(key) nicht bestimmbar (Zeit '\(time)')"); continue
            }
            let comps = DateComponents(hour: hm[0], minute: hm[1], weekday: weekdayIndex + 1)
            let missingNext = try XCTUnwrap(cal.nextDate(after: Date(), matching: comps, matchingPolicy: .nextTime))
            XCTAssertGreaterThanOrEqual(missingNext, latestPresent.addingTimeInterval(-60),
                "fehlende Zeile \(key) loest \(missingNext) aus, frueher als eine vorhandene (spaeteste \(latestPresent)); "
                + "Kappung muss die fernsten Ausloesungen verwerfen")
        }
    }

    /// Verhalten (AC-5): Die Leiter folgt Aenderung, Ruecknahme und Loeschen ohne verwaiste `+w<k>`-Anfragen:
    /// nach `item_update` (andere Uhrzeit, Revision 2) zeigen alle Zeilen samt Leiter die neue Uhrzeit, keine die alte;
    /// nach `item_withdraw` und nach dem Loeschen in der App steht fuer die Erinnerung keine Zeile mehr in der Diagnose.
    func testLadderFollowsUpdateWithdrawAndDelete() throws {
        // 1. Leiter steht
        let (r, s) = try deliverAbendruheAndMarkDone(String(UUID().uuidString.prefix(6)).lowercased())
        XCTAssertTrue(s.occIsToday, "Aufbau: Ausloesung heute noetig (nach 23:29 nicht pruefbar)")
        waitForLadder("Vorher: Leiter steht", itemId: r.itemId, occ: s.occ)
        app.terminate()

        // 2. item_update: andere Uhrzeit (2 min spaeter, bleibt heute und im Rueckblick der Sitzung)
        let pair = try root(abendruhe)
        let update = try XCTUnwrap((pair["update"] as? Json)?["delivery"] as? Json, "\(abendruhe): update.delivery fehlt")
        XCTAssertEqual(try reminderItem(update)["revision"] as? Int, 2, "Aufbau: update mit Revision 2")
        let newOcc = s.occ.addingTimeInterval(120)
        let c = cal.dateComponents([.hour, .minute], from: newOcc)
        let newTime = String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
        let suffix = String(r.itemId.split(separator: "-").last ?? "")
        launch(delivery: deliveryString(suffixed(update, suffix) { _ in newTime }), diag: true, diskStore: true)
        openSmartRemindersDiag()
        waitForLadder("Nach item_update: Leiter um \(newTime), keine Zeile um \(r.time)", itemId: r.itemId, occ: newOcc, time: newTime)
        app.terminate()

        // 3. item_withdraw: keine Zeile mehr, auch keine Leiterstufe
        launch(delivery: withdrawalString([r.itemId]), diag: true, diskStore: true)
        openSmartRemindersDiag()
        waitForDiag("Nach item_withdraw: keine Zeile fuer \(r.itemId), auch kein +w<k>") { $0.allSatisfy { $0.itemId != r.itemId } }
        app.terminate()

        // 4. Loeschen in der App (Wischen, Rueckfrage): neue Erinnerung mit Leiter, dann loeschen
        let (r2, s2) = try deliverAbendruheAndMarkDone(String(UUID().uuidString.prefix(6)).lowercased())
        waitForLadder("Vor dem Loeschen: Leiter steht", itemId: r2.itemId, occ: s2.occ)
        XCTAssertTrue(deleteReminderViaUI(r2.itemId), "Erinnerung \(r2.itemId) laesst sich nicht loeschen")
        openSmartRemindersDiagIfNeeded()
        waitForDiag("Nach dem Loeschen: keine Zeile fuer \(r2.itemId), auch kein +w<k>") { $0.allSatisfy { $0.itemId != r2.itemId } }
    }

    private func openSmartRemindersDiagIfNeeded() {
        let diag = element("reminder.diag.pending")
        for _ in 0..<6 where !diag.waitForExistence(timeout: 3) { app.swipeUp() }
        if !diag.exists { openSmartRemindersDiag() }
    }

    /// Loescht die Erinnerungszeile `reminder.row.<itemId>` per Wischen und bestaetigt die Rueckfrage (Muster
    /// ReminderListUITests); liefert, ob die Zeile danach weg ist.
    private func deleteReminderViaUI(_ itemId: String) -> Bool {
        let row = element("reminder.row.\(itemId)")
        for _ in 0..<10 where !row.exists { app.swipeDown() }
        guard row.waitForExistence(timeout: 5) else { return false }
        for _ in 0..<8 where !row.isHittable { app.swipeDown() }
        row.swipeLeft()
        // #229 Runde 6 (F001): Wisch-Aktion und Rueckfrage ueber ihre Kennungen, nie ueber Text.
        let swipeDelete = element("reminder.delete")
        guard swipeDelete.waitForExistence(timeout: 5) else { return false }
        swipeDelete.tap()
        let confirm = element("reminder.deleteConfirm")
        guard confirm.waitForExistence(timeout: 10) else { return false }
        confirm.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: row)
        return XCTWaiter().wait(for: [gone], timeout: 15) == .completed
    }

    // MARK: - AC-1 (#178) Tipp oeffnet den Inhalt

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

    // MARK: - Runde 7 (AC-48, AC-4b): Folgewoche des Paars s10b-kraft-zu-hause-folgewoche

    /// Verhalten (Runde 7, AC-4b): Das Paar `s10b-kraft-zu-hause-folgewoche` (Workout-Programm samt Erinnerung, drei Wochentage)
    /// wird eingespeist (Uhrzeit heute bevorstehend, heutiger Wochentag gehoert zu den Tagen, Kennungen mit Suffix). Vorher steht
    /// in `reminder.diag.pending` je Wochentag eine Woche-1-Zeile mit Ziel dieses Programms und der heutigen Ausloesung als
    /// `next=`. Nach der Einheit des Programms von heute ist die Anfrage des heutigen Wochentags die Folgewoche (`next=` sieben
    /// Tage spaeter), die anderen Tage bleiben wiederholend.
    func testKraftFolgewocheStehtNachErledigtInDerDiagnose() throws {
        let pair = try file(kraftFolgewoche)
        let s = try slot(try XCTUnwrap(try reminderItem(pair)["time"] as? String), lookbackHours: try lookbackHours(pair))
        let today = dayName(s.occ)
        var delivery = suffixed(pair, String(UUID().uuidString.prefix(6)).lowercased()) { _ in s.time }
        delivery["items"] = items(delivery).map { item -> Json in
            var i = item
            if item["kind"] as? String == "reminder" {
                var days = (item["weekdays"] as? [String]) ?? []
                if !days.contains(today) { days.append(today) }
                i["weekdays"] = days
            }
            return i
        }
        let r = try info(delivery)
        func nextOccurrence(_ weekday: String) -> Date? {
            guard let n = Self.dayNames.firstIndex(of: weekday) else { return nil }
            return cal.nextDate(after: Date(), matching: DateComponents(hour: s.hour, minute: s.minute, weekday: n + 1), matchingPolicy: .nextTime)
        }

        launch(delivery: deliveryString(delivery), diag: true, diskStore: true, resetStore: true)
        openSmartRemindersDiag()
        let before = waitForDiag("Vorher: je Wochentag genau eine Woche-1-Zeile, heute mit next=\(s.occ)") { lines in
            let mine = lines.filter { $0.itemId == r.itemId && $0.week == 1 }
            return mine.count == r.weekdays.count && Set(mine.map(\.weekday)) == Set(r.weekdays)
                && mine.allSatisfy { self.same($0.next, nextOccurrence($0.weekday)) }
        }
        XCTAssertTrue(before.filter { $0.itemId == r.itemId }.allSatisfy { $0.target?.hasSuffix(":\(r.targetItemId)") == true },
                      "Ziel der Anfragen ist das gelieferte Programm \(r.targetItemId): \(before)")
        app.terminate()

        launch(diag: true, diskStore: true, seedItem: r.targetItemId)
        openSmartRemindersDiag()
        guard s.occIsToday else {
            waitForDiag("Ausloesung morgen: keine Folgewoche") { $0.filter { $0.itemId == r.itemId }.allSatisfy { $0.week == 1 } }
            return
        }
        let folgewoche = cal.date(byAdding: .day, value: 7, to: s.occ)
        waitForDiag("Nach der Einheit: \(today) mit next=\(String(describing: folgewoche)), andere Tage wiederholend") { lines in
            let mine = lines.filter { $0.itemId == r.itemId && $0.week == 1 }
            guard mine.count == r.weekdays.count else { return false }
            return mine.allSatisfy { line in
                line.weekday == today ? self.same(line.next, folgewoche) : self.same(line.next, nextOccurrence(line.weekday))
            }
        }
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
        XCTAssertEqual(planned.filter { $0.week == 1 }.count, r.weekdays.count, "je Wochentag genau eine Anfrage (Woche 1)")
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
        launch(delivery: withdrawalString([r.targetItemId]), diag: true)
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
        let title = element("atem.row.\(name).info")
        XCTAssertTrue(title.waitForExistence(timeout: 20), "Zazen 25 fehlt im Meditation-Reiter")
        for _ in 0..<10 where !title.isHittable { app.swipeUp() }
        if !title.isHittable { for _ in 0..<10 where !title.isHittable { app.swipeDown() } }
        XCTAssertTrue(title.isHittable, "Zazen 25 nicht sichtbar/antippbar")
        let edit = app.buttons.matching(identifier: "Bearbeiten").allElementsBoundByIndex
            // Info- und Bearbeiten-Knopf stehen in derselben Zeile (AtemView-HStack): gleiche Höhe, nicht darunter.
            .filter { $0.isHittable && abs($0.frame.midY - title.frame.midY) < 30 }
            .min { abs($0.frame.midY - title.frame.midY) < abs($1.frame.midY - title.frame.midY) }
        XCTAssertNotNil(edit, "Bearbeiten-Knopf in der Zeile von \(name) fehlt")
        edit?.tap()
        // #229 Runde 6 (F001): Loeschen und Rueckfrage ueber die Kennungen des Editors, nie ueber Text.
        let delete = element("atem.editor.delete")
        XCTAssertTrue(delete.waitForExistence(timeout: 10), "Loeschen fehlt (Menue bzw. Editor)")
        for _ in 0..<8 where !(delete.exists && delete.isHittable) { app.swipeUp() }
        XCTAssertTrue(delete.exists && delete.isHittable, "Delete fehlt im Editor")
        delete.tap()
        let confirm = element("atem.editor.deleteConfirm")
        XCTAssertTrue(confirm.waitForExistence(timeout: 10), "Rueckfrage zum Loeschen von \(name) fehlt")
        confirm.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element("atem.row.\(name).info"))
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 15), .completed, "Preset nach dem Loeschen noch da")

        // Diagnose ohne Neustart erneut lesen
        openSmartRemindersDiag()
        waitForDiag("Nach dem Loeschen in der App darf fuer \(r.itemId) nichts mehr angemeldet sein (ohne Neustart)") {
            $0.allSatisfy { $0.itemId != r.itemId }
        }
    }

    // MARK: - AC-12 Echter Weg: Sitzung von Zazen 25, Neustart (seit #238: Folgewoche statt Luecke)

    /// Verhalten: Eine per Seed gespeicherte Sitzung von Zazen 25 macht aus der heutigen Mitteilung die Folgewoche; nach
    /// einem Neustart bleibt das so, die anderen Tage bleiben wiederholend geplant.
    func testRealSessionOfZazenCancelsTodaysNotificationAndSurvivesRestart() throws {
        let p = try probe(String(UUID().uuidString.prefix(6)).lowercased(), forceRelative: true)
        launch(delivery: deliveryString(p.delivery), diag: true, diskStore: true, resetStore: true)
        openSmartRemindersDiag()
        waitForDiag("Vorher: Anfrage fuer \(dayName(p.occ)) mit naechster Ausloesung") { self.matchesDone($0, p, doneNow: false) }
        app.terminate()

        launch(diag: true, diskStore: true, seedItem: p.contentId)
        openSmartRemindersDiag()
        waitForDiag("Nach der Sitzung: heute Folgewoche") { self.matchesDone($0, p, doneNow: true) }
        app.terminate()

        launch(diag: true, diskStore: true)
        openSmartRemindersDiag()
        waitForDiag("Nach Neustart: weiter Folgewoche, andere Tage wiederholend") { self.matchesDone($0, p, doneNow: true) }
    }

    /// Verhalten: Eine ueber die Oberflaeche gespielte (kurze) Sitzung von Zazen 25 macht aus der heutigen Mitteilung die
    /// Folgewoche. Abschnitte fuer den Simulator auf 10 s und 5 s gekuerzt.
    func testPlayedZazenSessionCancelsTodaysNotification() throws {
        let p = try probe(String(UUID().uuidString.prefix(6)).lowercased(), forceRelative: true, shortSections: true)
        launch(delivery: deliveryString(p.delivery), diag: true)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30))
        app.tabBars.buttons.element(boundBy: 0).tap()

        let row = element("atem.row.\(p.contentName).info")
        XCTAssertTrue(row.waitForExistence(timeout: 30), "Gelieferte Meditation fehlt in der Liste")
        for _ in 0..<10 where !row.isHittable { app.swipeUp() }
        // #229 Runde 6 (F001): Start-Knopf ueber seine Kennung `atem.row.<Name>.start`.
        let start = element("atem.row.\(p.contentName).start")
        XCTAssertTrue(start.waitForExistence(timeout: 10), "Start-Knopf neben der Meditation fehlt")
        app.meditationTap(start.frame)
        app.handleProgramStartHealthPrompts()
        let section = element("atem.session.sectionLabel")
        XCTAssertTrue(section.waitForExistence(timeout: 20), "Sitzung startet nicht")
        let ended = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: section)
        XCTAssertEqual(XCTWaiter().wait(for: [ended], timeout: 90), .completed, "Sitzung endet nicht von selbst")
        app.dismissHealthSheetIfAny()

        app.terminate()
        launch(diag: true)
        openSmartRemindersDiag()
        waitForDiag("Nach der gespielten Sitzung: heute Folgewoche") { self.matchesDone($0, p, doneNow: true) }
    }

    // MARK: - AC-10 Wirkung je Angabe

    /// Liefert a, liest die Diagnose, nimmt die Erinnerung zurueck, liefert b, liest erneut.
    private func pair(_ name: String) throws -> (a: [DiagLine], b: [DiagLine], ra: ReminderInfo, rb: ReminderInfo) {
        let da = try file("vertrag/reminder-wirkung-\(name)-a.json"), db = try file("vertrag/reminder-wirkung-\(name)-b.json")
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
        try deliverAndTap("vertrag/reminder-wirkung-ziel-meditation.json", "Ziel Meditation")
    }

    /// Verhalten: Ziel Atemuebung -> Antippen oeffnet genau diese Atemuebung.
    func testTapTargetBreathOpensThatBreath() throws {
        try deliverAndTap("vertrag/reminder-wirkung-ziel-atem.json", "Ziel Atemuebung")
    }

    /// Verhalten: Ziel Workout-Programm -> Antippen oeffnet genau dieses Programm.
    func testTapTargetWorkoutOpensThatProgram() throws {
        try deliverAndTap("vertrag/reminder-wirkung-ziel-workout.json", "Ziel Programm")
    }

    /// Verhalten: Ziel Karte -> Antippen oeffnet "Heute" und rahmt genau diese Karte.
    func testTapTargetCardOpensThatCard() throws {
        try deliverAndTap("vertrag/reminder-wirkung-ziel-karte.json", "Ziel Karte")
    }
    // MARK: - #342 Runde 342-1: Erinnerung ohne Ziel (Fassung 3), AC-1 Lieferprobe, AC-2 Antippen

    private let ohneZiel = "vertrag/reminder-wirkung-ohne-ziel.json"

    /// Liefert die Erinnerung ohne Ziel (Paar-Datei, Fassung 3), oeffnet Liste und Diagnose und gibt die Diagnosezeilen zurueck.
    private func deliverOhneZiel(persistStore: Bool = false) throws -> (delivery: Json, item: Json, lines: [DiagLine]) {
        let delivery = try file(ohneZiel)
        let item = try reminderItem(delivery)
        XCTAssertNil(item["target"], "Aufbau: Beispiel hat kein target")
        let itemId = try XCTUnwrap(item["itemId"] as? String)
        if app.state != .notRunning { app.terminate() }
        launch(delivery: deliveryString(delivery), diag: true, diskStore: persistStore, resetStore: true)
        openSmartRemindersDiag()
        let all = waitForDiag("Erinnerung ohne Ziel \(itemId) angenommen und geplant") { !$0.filter { $0.itemId == itemId }.isEmpty }
        return (delivery, item, all.filter { $0.itemId == itemId })
    }

    /// Verhalten (#342 AC-1, Lieferprobe zuerst): Eine Erinnerung von Claude ohne Ziel steht in der Liste "Smart Reminders"
    /// und ist zur gelieferten Zeit an den gelieferten Tagen geplant, ohne Sprungziel.
    func testErinnerungOhneZielStehtInListeUndIstGeplant() throws {
        let (_, item, planned) = try deliverOhneZiel()
        let itemId = try XCTUnwrap(item["itemId"] as? String)
        let time = try XCTUnwrap(item["time"] as? String)
        let weekdays = (item["weekdays"] as? [String]) ?? []
        XCTAssertEqual(time, "09:30")
        let row = element("reminder.row.\(itemId)")
        for _ in 0..<6 where !row.waitForExistence(timeout: 3) { app.swipeUp() }
        XCTAssertTrue(row.exists, "Zeile reminder.row.\(itemId) fehlt in der Liste")
        XCTAssertEqual(Set(planned.map(\.weekday)), Set(weekdays), "Wochentage")
        XCTAssertEqual(planned.filter { $0.week == 1 }.count, weekdays.count, "je Wochentag genau eine Anfrage")
        XCTAssertTrue(planned.allSatisfy { $0.time == time && $0.text == (item["message"] as? String) }, "Zeit/Text: \(planned)")
        XCTAssertTrue(planned.allSatisfy { $0.target == nil }, "ohne Ziel: kein target= in der Diagnose: \(planned)")
        withdrawIds = [itemId]
    }

    /// Verhalten (#342 AC-2): Antippen der Mitteilung einer Erinnerung ohne Ziel oeffnet die App ohne Sprungziel:
    /// Reiter bleibt Meditation, kein Rahmen, kein Absturz (wie `testOhneZielBleibtAlles`).
    func testAntippenErinnerungOhneZielOeffnetOhneSprungziel() throws {
        let (_, item, planned) = try deliverOhneZiel(persistStore: true)
        XCTAssertTrue(planned.allSatisfy { $0.target == nil }, "Aufbau: geplant ohne Ziel")
        withdrawIds = [try XCTUnwrap(item["itemId"] as? String)]
        app.terminate()
        // Die Mitteilung traegt kein Ziel: userInfo ohne `target` = leeres Ziel.
        launch(target: "{}", delay: 3, diskStore: true)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        XCTAssertFalse(highlights.firstMatch.waitForExistence(timeout: 8), "Kein Rahmen erwartet")
        XCTAssertEqual(selectedTab(), 0, "Reiter bleibt Meditation")
        XCTAssertEqual(app.state, .runningForeground, "App ist abgestuerzt")
    }

    // MARK: - #342 Nachtrag 2, AC-24: Editor ohne Rueckblick bei ungekoppelter Erinnerung

    /// Oeffnet den Editor der gelieferten Erinnerung (Zeile `reminder.row.<itemId>`), Editor offen, wenn `reminder.editor.save` da ist.
    private func openEditorOf(_ itemId: String) {
        let row = element("reminder.row.\(itemId)")
        for _ in 0..<10 where !row.exists { app.swipeUp() }
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Zeile reminder.row.\(itemId) fehlt")
        for _ in 0..<8 where !row.isHittable { app.swipeUp() }
        if !row.isHittable { for _ in 0..<8 where !row.isHittable { app.swipeDown() } }
        XCTAssertTrue(row.isHittable, "Zeile nicht antippbar")
        row.tap()
        XCTAssertTrue(element("reminder.editor.save").waitForExistence(timeout: 10), "Editor oeffnet nicht (reminder.editor.save)")
    }

    /// Scrollt vom Anfang bis zu den Wochentagen und merkt sich bei jedem Schritt, ob Rueckblick und Hinweis im Baum stehen.
    /// Die Form ist lazy: Vorbeigescrolltes kann wieder verschwinden, eine Pruefung nur am Ende waere falsch gruen.
    private func rueckblickBisWochentage() -> (lookback: Bool, hint: Bool) {
        _ = zumPickerZurueck()
        let tag = element("reminder.editor.weekday.monday")
        var seen = (lookback: false, hint: false)
        for _ in 0..<12 {
            if element("reminder.editor.lookback").exists { seen.lookback = true }
            if element("reminder.editor.lookbackHint").exists { seen.hint = true }
            if tag.exists && tag.isHittable { return seen }
            app.swipeUp()
        }
        XCTFail("Wochentage (reminder.editor.weekday.monday) nicht erreichbar")
        return seen
    }

    private func zumPickerZurueck() -> XCUIElement {
        let picker = element("reminder.editor.activity")
        for _ in 0..<12 where !picker.isHittable { app.swipeDown() }
        return picker
    }

    /// Verhalten (#342 AC-24): Der Editor einer ungekoppelten Claude-Erinnerung zeigt keinen Rueckblick und keinen Hinweis;
    /// nach dem Umstellen auf Workout erscheinen beide. Fehlen und Erscheinen im selben Test, sonst wuerde das Fehlen allein
    /// auch bei nie vorhandenen Kennungen gruen.
    func testEditorOhneZielZeigtRueckblickErstNachArtwechsel() throws {
        let (_, item, _) = try deliverOhneZiel()
        let itemId = try XCTUnwrap(item["itemId"] as? String)
        withdrawIds = [itemId]
        openEditorOf(itemId)

        let vorher = rueckblickBisWochentage()
        XCTAssertFalse(vorher.lookback, "ungekoppelt: kein Rueckblick (reminder.editor.lookback)")
        XCTAssertFalse(vorher.hint, "ungekoppelt: kein Hinweis (reminder.editor.lookbackHint)")

        let picker = zumPickerZurueck()
        XCTAssertTrue(picker.isHittable, "Picker reminder.editor.activity nicht antippbar")
        picker.tap()
        let workout = element("reminder.editor.activity.workout")
        XCTAssertTrue(workout.waitForExistence(timeout: 5), "Auswahl Workout fehlt")
        workout.tap()

        XCTAssertTrue(picker.waitForExistence(timeout: 5), "Editor nach der Auswahl nicht zurueck")
        let nachher = rueckblickBisWochentage()
        XCTAssertTrue(nachher.lookback, "nach Umstellen auf Workout: Rueckblick fehlt")
        XCTAssertTrue(nachher.hint, "nach Umstellen auf Workout: Hinweis fehlt")
    }

    /// Verhalten (#342 AC-24, Gegenprobe): Bei einer gelieferten Erinnerung mit Ziel sind Rueckblick und Hinweis sofort da.
    func testEditorMitZielZeigtRueckblickSofort() throws {
        let delivery = try file(zazen2000)
        let itemId = try XCTUnwrap(try reminderItem(delivery)["itemId"] as? String)
        launch(delivery: deliveryString(delivery), diag: true, resetStore: true)
        openSmartRemindersDiag()
        openEditorOf(itemId)

        let sofort = rueckblickBisWochentage()
        XCTAssertTrue(sofort.lookback, "mit Ziel: Rueckblick (reminder.editor.lookback) fehlt")
        XCTAssertTrue(sofort.hint, "mit Ziel: Hinweis (reminder.editor.lookbackHint) fehlt")
    }

    // MARK: - #342 Runde 342-2: Stufenplan als Ziel (Fassung 3), AC-1 Lieferprobe

    private let zielStufenplan = "vertrag/reminder-wirkung-ziel-stufenplan.json"

    private func tagText(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    /// Die Paar-Datei mit Startdatum des Plans relativ zu heute (geplant wird mit der echten Uhr); sonst unveraendert.
    private func stufenplanLieferung(startInTagen: Int, time: String? = nil) throws -> (delivery: Json, tage: [Date]) {
        var delivery = try file(zielStufenplan)
        let start = cal.date(byAdding: .day, value: startInTagen, to: cal.startOfDay(for: Date()))!
        var anzahl = 0
        delivery["items"] = items(delivery).map { item -> Json in
            var item = item
            if item["kind"] as? String == "challenge" {
                item["startDate"] = tagText(start)
                anzahl = ((item["stages"] as? [Json]) ?? []).reduce(0) { $0 + (($1["days"] as? Int) ?? 0) }
            }
            if item["kind"] as? String == "reminder", let time { item["time"] = time }
            return item
        }
        XCTAssertGreaterThan(anzahl, 0, "Aufbau: Plan ohne Tage")
        return (delivery, (0..<anzahl).map { cal.date(byAdding: .day, value: $0, to: start)! })
    }

    /// Verhalten (#342 AC-1, Lieferprobe zuerst): Ein neuer Stufenplan ab morgen und eine Erinnerung darauf kommen in einer
    /// Lieferung; die Erinnerung steht in der Liste und ist genau an jedem Plantag einmal geplant, mit dem Plan als Ziel.
    func testErinnerungAufStufenplanIstAnJedemPlantagGeplant() throws {
        let (delivery, tage) = try stufenplanLieferung(startInTagen: 1)
        let r = try info(delivery)
        launch(delivery: deliveryString(delivery), diag: true, resetStore: true)
        openSmartRemindersDiag()
        let planned = waitForDiag("Erinnerung auf Stufenplan \(r.itemId) angenommen, je Plantag eine Mitteilung") {
            $0.filter { $0.itemId == r.itemId }.count == tage.count
        }.filter { $0.itemId == r.itemId }
        XCTAssertEqual(planned.compactMap(\.next).map(tagText).sorted(), tage.map(tagText), "Plantage: \(planned)")
        XCTAssertTrue(planned.allSatisfy { $0.time == r.time && $0.text == r.message }, "Zeit/Text: \(planned)")
        XCTAssertTrue(planned.allSatisfy { $0.target == "challenge:\(r.targetItemId)" }, "Ziel: \(planned)")
        let row = element("reminder.row.\(r.itemId)")
        for _ in 0..<6 where !row.waitForExistence(timeout: 3) { app.swipeUp() }
        XCTAssertTrue(row.exists, "Zeile reminder.row.\(r.itemId) fehlt in der Liste")
    }

    // MARK: - #342 Runde 342-2: AC-2 Antippen, AC-3 Entfallen nach Eintrag, AC-19 Editor

    /// Liefert die Erinnerung auf einen Plan, der heute beginnt (die Plan-Karte steht unter "Heute"), und gibt das geplante Ziel
    /// aus der Diagnose zurueck; die App ist danach beendet, der Speicher bleibt auf der Platte.
    private func stufenplanGeplantesZiel() throws -> (r: ReminderInfo, ziel: String) {
        let (delivery, _) = try stufenplanLieferung(startInTagen: 0)
        let r = try info(delivery)
        let ziel = try deliverAndPlannedTapTarget(delivery, r, "Stufenplan")
        XCTAssertEqual(ziel, tapTarget(r), "Aufbau: geplantes Ziel ist der Plan")
        return (r, ziel)
    }

    /// Reiter "Heute" ist gewaehlt, der Plan traegt als einziger den Rahmen (ohne Vorsatz card-), nichts ist gestartet.
    private func assertPlanGerahmt(_ r: ReminderInfo, _ what: String) {
        assertSelectedTab(2, "\(what): Reiter Heute (Index 2) erwartet")
        assertOnlyHighlighted(r.targetItemId, row: element("challengeCard_\(r.targetItemId)"), what)
    }

    /// Verhalten (#342 AC-2, Kaltstart): Antippen der Mitteilung eines Stufenplans oeffnet "Heute"; die Plan-Karte ist gerahmt,
    /// nichts startet.
    func testAntippenStufenplanKaltstartOeffnetHeuteMitRahmen() throws {
        let (r, ziel) = try stufenplanGeplantesZiel()
        launch(target: ziel, diskStore: true)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        assertPlanGerahmt(r, "Kaltstart")
    }

    /// Verhalten (#342 AC-2, laufende App): Das Antippen nach dem Start (UITEST_REMINDER_DELAY) bringt dasselbe Ergebnis.
    func testAntippenStufenplanWarmstartOeffnetHeuteMitRahmen() throws {
        let (r, ziel) = try stufenplanGeplantesZiel()
        launch(target: ziel, delay: 3, diskStore: true)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        assertPlanGerahmt(r, "Warmstart")
    }

    /// Zurueck zu den Reitern (ohne Neustart), dann Reiter `index`.
    private func zumReiter(_ index: Int) {
        let tabs = app.tabBars.firstMatch
        for _ in 0..<4 where !tabs.isHittable {
            let back = app.navigationBars.buttons.element(boundBy: 0)
            if back.exists && back.isHittable { back.tap() } else { app.swipeDown() }
            _ = tabs.waitForExistence(timeout: 2)
        }
        XCTAssertTrue(tabs.isHittable, "Reiter-Leiste nicht erreichbar")
        app.tabBars.buttons.element(boundBy: index).tap()
    }

    /// Schliesst den Impuls des heutigen Plantags ab: Karte `challengeCard_<id>`, `challengeCompleteButton`, Blatt `challengeSheetConfirm`.
    private func schliesseTagesimpulsAb(_ planId: String) {
        let karte = element("challengeCard_\(planId)")
        XCTAssertTrue(karte.waitForExistence(timeout: 30), "Plan-Karte challengeCard_\(planId) fehlt unter Heute")
        let knopf = karte.descendants(matching: .any).matching(identifier: "challengeCompleteButton").firstMatch
        XCTAssertTrue(knopf.waitForExistence(timeout: 10), "challengeCompleteButton fehlt: heute ist kein Impuls offen")
        for _ in 0..<6 where !knopf.isHittable { app.swipeUp() }
        knopf.tap()
        let bestaetigen = element("challengeSheetConfirm")
        if !bestaetigen.waitForExistence(timeout: 10) {
            app.dismissHealthSheetIfAny()
            if knopf.exists && knopf.isHittable { knopf.tap() }
        }
        XCTAssertTrue(bestaetigen.waitForExistence(timeout: 10), "Blatt challengeSheetConfirm oeffnet nicht")
        bestaetigen.tap()
        XCTAssertTrue(karte.descendants(matching: .any).matching(identifier: "challengeDoneState").firstMatch
            .waitForExistence(timeout: 15), "Tag ist nicht als erledigt markiert (challengeDoneState)")
    }

    /// Verhalten (#342 AC-3): Plan ab heute, Erinnerung spaeter am Tag. Vorher ist heute geplant. Ist der Tagesimpuls in der App
    /// abgeschlossen, ist ohne Neustart fuer heute keine Mitteilung mehr geplant; die Plantage danach bleiben.
    func testErledigterPlantagEntfaelltOhneNeustartFolgetageBleiben() throws {
        let now = Date()
        let soon = now.addingTimeInterval(30 * 60)
        try XCTSkipUnless(cal.isDate(soon, inSameDayAs: now), "Kurz vor Mitternacht: die Uhrzeit liegt nicht mehr heute")
        let c = cal.dateComponents([.hour, .minute], from: soon)
        let time = String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
        let (delivery, tage) = try stufenplanLieferung(startInTagen: 0, time: time)
        let r = try info(delivery)
        XCTAssertEqual(r.time, time, "Aufbau: Uhrzeit gesetzt")
        launch(delivery: deliveryString(delivery), diag: true, diskStore: true, resetStore: true)
        openSmartRemindersDiag()
        let heute = tagText(cal.startOfDay(for: now))
        let vorher = waitForDiag("Vorher: je Plantag eine Mitteilung fuer \(r.itemId), auch heute") {
            $0.filter { $0.itemId == r.itemId }.count == tage.count
        }.filter { $0.itemId == r.itemId }
        XCTAssertTrue(vorher.compactMap(\.next).map(tagText).contains(heute), "Aufbau: heute war nicht geplant: \(vorher)")

        zumReiter(2)
        schliesseTagesimpulsAb(r.targetItemId)
        zumReiter(0)
        openSmartRemindersDiag()
        let folge = tage.dropFirst().map(tagText)
        let nachher = waitForDiag("Nachher (ohne Neustart): nichts mehr fuer heute, die uebrigen Plantage bleiben") {
            let mine = $0.filter { $0.itemId == r.itemId }
            return mine.count == folge.count && !mine.compactMap(\.next).map(self.tagText).contains(heute)
        }.filter { $0.itemId == r.itemId }
        XCTAssertEqual(nachher.compactMap(\.next).map(tagText).sorted(), Array(folge), "Folgetage: \(nachher)")
    }

    /// Verhalten (#342 AC-19): Im Editor der Plan-Erinnerung fehlen Rueckblick und Hinweis; nach dem Umstellen auf Workout
    /// sind beide da (Fehlen und Erscheinen im selben Test, damit das Fehlen nicht bei nie vorhandenen Kennungen gruen ist).
    func testEditorStufenplanOhneRueckblickErstNachArtwechsel() throws {
        let (delivery, tage) = try stufenplanLieferung(startInTagen: 1)
        let r = try info(delivery)
        launch(delivery: deliveryString(delivery), diag: true, resetStore: true)
        openSmartRemindersDiag()
        waitForDiag("Aufbau: Plan-Erinnerung \(r.itemId) geplant") { $0.filter { $0.itemId == r.itemId }.count == tage.count }
        openEditorOf(r.itemId)

        let vorher = rueckblickBisWochentage()
        XCTAssertFalse(vorher.lookback, "Ziel Stufenplan: kein Rueckblick (reminder.editor.lookback)")
        XCTAssertFalse(vorher.hint, "Ziel Stufenplan: kein Hinweis (reminder.editor.lookbackHint)")

        let picker = zumPickerZurueck()
        XCTAssertTrue(picker.isHittable, "Picker reminder.editor.activity nicht antippbar")
        picker.tap()
        let workout = element("reminder.editor.activity.workout")
        XCTAssertTrue(workout.waitForExistence(timeout: 5), "Auswahl Workout fehlt")
        workout.tap()

        XCTAssertTrue(picker.waitForExistence(timeout: 5), "Editor nach der Auswahl nicht zurueck")
        let nachher = rueckblickBisWochentage()
        XCTAssertTrue(nachher.lookback, "nach Umstellen auf Workout: Rueckblick fehlt")
        XCTAssertTrue(nachher.hint, "nach Umstellen auf Workout: Hinweis fehlt")
    }
}
