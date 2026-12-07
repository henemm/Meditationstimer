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

    // Beispieldateien (Spec, Abschnitt "Beispielinhalte")
    private let zazen = "vertrag/s10-zazen-25-erinnerung.json"
    private let zazen2000 = "vertrag/s10b-zazen-25-2000.json"
    private let kraft = "vertrag/s10-kraft-zu-hause-erinnerung.json"
    private let schlafCheck = "vertrag/s10-schlaf-check-erinnerung.json"
    private let wennDann = "vertrag/s10-wenn-dann-anker.json"
    private let cal = Calendar.current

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
                        diskStore: Bool = false, resetStore: Bool = false, seedItem: String? = nil, seedDaysAgo: Int? = nil) {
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
        let itemId: String, weekday: String, time: String, text: String, cancelledToday: Bool, target: String?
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
            return DiagLine(itemId: f[0], weekday: f[1], time: f[2], text: f[3],
                            cancelledToday: extra.contains("cancelledToday"), target: target, nextRaw: next)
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
    private func matchesDone(_ lines: [DiagLine], _ p: Probe, doneNow: Bool) -> Bool {
        let mine = lines.filter { $0.itemId == p.info.itemId }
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
            return mine.count == r1.weekdays.count && mine.allSatisfy { $0.time == newTime }
        }
        XCTAssertFalse(after.contains { $0.itemId == r1.itemId && $0.time == r1.time }, "alte Uhrzeit noch angemeldet")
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
        // Keine Kennung fuer Loeschen: beide Sprachen ("Delete"/"Löschen"); Rueckfrage ueber den zweiten Knopf dieses Namens.
        let deleteLabels = ["Delete", "Löschen"]
        let delete = app.buttons.matching(NSPredicate(format: "label IN %@", deleteLabels)).firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: 10), "Loeschen fehlt (Menue bzw. Editor)")
        for _ in 0..<8 where !(delete.exists && delete.isHittable) { app.swipeUp() }
        XCTAssertTrue(delete.exists && delete.isHittable, "Delete fehlt im Editor")
        let formFrame = delete.frame
        delete.tap()
        var confirm: XCUIElement?
        let deadline = Date().addingTimeInterval(10)
        while confirm == nil, Date() < deadline {
            confirm = deleteLabels.lazy.compactMap { self.app.questionButton($0, excluding: formFrame) }
                .first { $0.exists && $0.frame != formFrame }
            if confirm == nil { pause(0.5) }
        }
        try XCTUnwrap(confirm, "Rueckfrage zum Loeschen von \(name) fehlt").tap()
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
        let rowY = row.frame.midY
        // Start-Knopf ohne Kennung: Beschriftung in beiden Sprachen, Zeile ueber die Kennung der Info-Taste
        let start = app.buttons.matching(NSPredicate(format: "label IN %@", ["Start", "Starten"])).allElementsBoundByIndex
            .first { $0.isHittable && abs($0.frame.midY - rowY) < 120 }
        try XCTUnwrap(start, "Start-Knopf neben der Meditation fehlt").tap()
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
}
