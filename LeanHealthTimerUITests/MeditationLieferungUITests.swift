//
//  MeditationLieferungUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #211 (S4 Meditation: benannte Meditation mit Stille und Glocken, Liste "Meditationen").
//  Spec: DOCS/specs/features/feature-211-meditation-stille-glocken.md, Test Plan Punkte 1 bis 5 (AC-1, AC-3, AC-4, AC-5, AC-8).
//  Aufruf: ./Scripts/run-uitests.sh MeditationLieferungUITests/<Methode>   (immer mit Klasse)
//
//  Die Lieferung kommt wie in AtemLieferungUITests ueber den DEBUG-Testeinstieg: Startargument `uitest-claude-apply`,
//  Umgebungsvariable `UITEST_CLAUDE_DELIVERY`. Der Inhalt wird unveraendert aus den Paaren unter `Contracts/deliveries/vertrag/` gelesen (#247 AC-7, `ChainDelivery`)
//  (Pfad ueber #filePath); nur `deliveryId` wird je Lauf neu vergeben. Gelieferte Meditationen liegen in UserDefaults
//  und bleiben zwischen Laeufen; der Teardown nimmt sie per Ruecknahme (`kind: withdrawal`, `itemId`) wieder zurueck.
//
//  Kennungen laut Spec: atem.session.sectionLabel ("Abschnitt x von y · <Titel>" bzw. "· Stille"), atem.session.remaining
//  (Restzeit mm:ss in der Ringmitte bei Stille), atem.session.bellMark.0 … (Glockenpunkte auf dem inneren Ring),
//  atem.session.roundLabel (Zeile "Runde", fehlt bei Stille). Bestehend: atem.row.<Name>.info, Knopf "Bearbeiten" (Zeile),
//  "Start", "Beenden". Laeufe sind echte Zeit; jeder Abschnitt wartet mit eigener Frist (Abschnittszeit + 20 s), nie mit
//  festem Schlaf. Heute rot, weil der Leser Lieferungen mit Stille-Abschnitt verwirft (Zeile fehlt in der Liste).
//

import XCTest

final class MeditationLieferungUITests: XCTestCase {
    var app: XCUIApplication!
    private var itemIds: [String] = []

    private typealias Json = [String: Any]

    private static let files = ["s4-zazen-25.json", "zusatz-s4-gehmeditation.json", "zusatz-s4-sitzen-ausklang.json",
                                "zusatz-s4-einschlafen-still.json", "zusatz-s4-stille-kurz.json"]
    /// Kennungen frueherer Laeufe (`valid/`, bis #247), nur zum Aufraeumen.
    private static let legacyItemIds = ["claude.zazen-25", "claude.gehmeditation", "claude.sitzen-ausklang",
                                        "claude.einschlafen-still", "claude.stille-kurz"]
    private static var cleaned = false

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        if !Self.cleaned {
            Self.cleaned = true
            let ids = Self.files.compactMap { try? itemId(of: $0) } + Self.legacyItemIds
            if !ids.isEmpty {
                launch(delivery: withdrawalJSON(ids))
                _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
                app.terminate()
            }
        }
    }

    override func tearDown() {
        if !itemIds.isEmpty {
            if app.state != .notRunning { app.terminate() }
            launch(delivery: withdrawalJSON(itemIds))
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
            itemIds = []
        }
        super.tearDown()
    }

    // MARK: - Lieferungen

    private func root(_ file: StaticString = #filePath) -> URL {
        URL(fileURLWithPath: "\(file)").deletingLastPathComponent().appendingPathComponent("..").standardized
    }

    private func text(_ json: Json) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: json), as: UTF8.self)
    }

    /// #247 AC-7: Lieferung des Dienstes aus dem Paar `Contracts/deliveries/vertrag/<name>` ueber `ChainDelivery` (gleicher
    /// Inhalt wie die frueheren `valid/`-Dateien, nur die `itemId` des Paars).
    private func validFile(_ name: String) throws -> Json {
        let item = try ChainDelivery(name).base()
        return try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(item.json.utf8)) as? Json, name)
    }

    private func itemId(of name: String) throws -> String {
        let items = (try validFile(name)["items"] as? [Json]) ?? []
        return try XCTUnwrap(items.first?["itemId"] as? String, "\(name): itemId fehlt")
    }

    /// Lieferung aus dem Paar `<name>`, nur mit neuer `deliveryId`.
    private func validDelivery(_ name: String) throws -> String {
        var delivery = try validFile(name)
        delivery["deliveryId"] = UUID().uuidString.lowercased()
        let items = (delivery["items"] as? [Json]) ?? []
        for item in items { if let id = item["itemId"] as? String, !itemIds.contains(id) { itemIds.append(id) } }
        return text(delivery)
    }

    private func withdrawalJSON(_ ids: [String]) -> String {
        text(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-12-06T11:15:00Z", "why": "UI-Test Ruecknahme",
              "items": ids.map { ["kind": "withdrawal", "itemId": $0] as Json }])
    }

    // MARK: - Start und Suche

    private func launch(delivery: String? = nil) {
        app.launchArguments = ["enable-testing", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launchEnvironment = [:]
        if let delivery {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery
        }
        app.launch()
        app.dismissHealthSheetIfAny()
    }

    private func deliverAndOpen(_ file: String) throws {
        if app.state != .notRunning { app.terminate() }
        launch(delivery: try validDelivery(file))
        openMeditationTab()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func openMeditationTab() {
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        app.tabBars.buttons.element(boundBy: 0).tap()
    }

    /// Wartet ohne Schlaf-Aufruf (nie vorzeitig erfuellte, umgekehrte Erwartung).
    private func wait(seconds: TimeInterval) {
        guard seconds > 0 else { return }
        let never = XCTestExpectation(description: "Wartezeit")
        never.isInverted = true
        _ = XCTWaiter().wait(for: [never], timeout: seconds)
    }

    private func currentLabel(_ element: XCUIElement) -> String? {
        guard let snap = try? element.snapshot() else { return nil }
        if !snap.label.isEmpty { return snap.label }
        return snap.value as? String
    }

    private func waitForLabel(_ element: XCUIElement, containing parts: [String], timeout: TimeInterval) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        repeat {
            if let current = currentLabel(element), parts.allSatisfy({ current.contains($0) }) { return true }
            wait(seconds: 0.5)
        } while Date() < end
        return false
    }

    private func waitUntilGone(_ element: XCUIElement, timeout: TimeInterval) -> Bool {
        let exp = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [exp], timeout: timeout) == .completed
    }

    /// Titel der gelieferten Meditation in der Liste; blaettert, bis er antippbar ist. Fehlt er, wurde nichts angenommen.
    private func rowTitle(_ name: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let title = app.staticTexts[name].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 30), "Meditation '\(name)' fehlt in der Liste: die Lieferung wurde nicht angenommen",
                      file: file, line: line)
        for _ in 0..<10 where !title.isHittable { app.swipeUp() }
        XCTAssertTrue(title.isHittable, "Zeile '\(name)' nicht sichtbar", file: file, line: line)
        return title
    }

    private func start(_ name: String) throws {
        let rowY = rowTitle(name).frame.midY
        let button = app.buttons.matching(NSPredicate(format: "label == 'Start'")).allElementsBoundByIndex
            .first { $0.isHittable && abs($0.frame.midY - rowY) < 60 }
        try XCTUnwrap(button, "Start-Knopf neben '\(name)' fehlt").tap()
        app.handleProgramStartHealthPrompts()
    }

    /// Zeilentext (Zusammenfassung) der Zeile `name`: das Element, dessen Text `expected` enthaelt und der Zeile am naechsten ist.
    /// Der Text liegt in der 140-pt-Karte ~91 pt unter dem Titel (#211, wie #163); Karte darueber liegt ueber dem Titel und zaehlt nicht.
    private func rowSummary(_ name: String, containing expected: String) -> String? {
        let rowY = rowTitle(name).frame.midY
        let candidates = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@ AND label != %@", expected, name)).allElementsBoundByIndex
        return candidates.filter { $0.frame.midY > rowY - 30 && $0.frame.midY - rowY < 150 }
            .min { abs($0.frame.midY - rowY) < abs($1.frame.midY - rowY) }?.label
    }

    /// Knopf "…" der Zeile (bestehend: Kennung "Bearbeiten" unter dem Titel).
    private func rowMenuButton(belowTitleAt rowY: CGFloat) -> XCUIElement? {
        app.buttons.matching(NSPredicate(format: "identifier == 'Bearbeiten' OR label == '…' OR label == 'Mehr'"))
            .allElementsBoundByIndex
            .filter { $0.isHittable && $0.frame.midY > rowY - 30 && $0.frame.midY - rowY < 150 }
            .min { abs($0.frame.midY - rowY) < abs($1.frame.midY - rowY) }
    }

    private var sectionLabel: XCUIElement { element("atem.session.sectionLabel") }
    private var remaining: XCUIElement { element("atem.session.remaining") }

    /// Restzeit "mm:ss" in Sekunden (aus Text oder Wert der Ringmitte).
    private func remainingSeconds() -> Int? {
        guard let label = currentLabel(remaining),
              let match = label.range(of: #"\d{1,2}:\d{2}"#, options: .regularExpression) else { return nil }
        let parts = label[match].split(separator: ":").compactMap { Int($0) }
        return parts.count == 2 ? parts[0] * 60 + parts[1] : nil
    }

    /// Wartet, bis der Abschnitt `n` von `total` laeuft; Frist = Dauer des vorigen Abschnitts + 20 s.
    private func expectSection(_ n: Int, of total: Int, _ part: String, within timeout: TimeInterval,
                               file: StaticString = #filePath, line: UInt = #line) {
        let parts = ["Abschnitt \(n) von \(total)", "· \(part)"]
        XCTAssertTrue(waitForLabel(sectionLabel, containing: parts, timeout: timeout),
                      "Erwartet \(parts), ist: \(currentLabel(sectionLabel) ?? "-")", file: file, line: line)
    }

    /// Beendet die laufende Sitzung per "Beenden"; danach ist die Liste wieder sichtbar.
    private func endSession(backTo name: String, file: StaticString = #filePath, line: UInt = #line) {
        let end = app.buttons["Beenden"].firstMatch
        XCTAssertTrue(end.waitForExistence(timeout: 10), "Knopf 'Beenden' fehlt", file: file, line: line)
        let endFrame = end.frame
        end.tap()
        if let confirm = app.questionButton("Beenden"), confirm.exists, confirm.isHittable, confirm.frame != endFrame { confirm.tap() }
        app.dismissHealthSheetIfAny()
        XCTAssertTrue(waitUntilGone(sectionLabel, timeout: 15), "Abspieler bleibt nach 'Beenden' offen", file: file, line: line)
        XCTAssertTrue(app.staticTexts[name].firstMatch.waitForExistence(timeout: 15), "Liste nach 'Beenden' nicht sichtbar",
                      file: file, line: line)
    }

    // MARK: - Test 1: Lieferprobe (AC-1)

    /// Verhalten (AC-1): Zazen 25 aus der Lieferung startet ohne Zutun: "Abschnitt 1 von 2 · Sitzen", Restzeit 24:00 bis 25:00
    /// in der Ringmitte, vier Glockenpunkte, keine Zeile "Runde"; nach "Beenden" ist die Liste wieder da.
    func testLieferprobeZazen25StartetOhneZutun() throws {
        try deliverAndOpen("s4-zazen-25.json")
        try start("Zazen 25")

        expectSection(1, of: 2, "Sitzen", within: 30)
        XCTAssertTrue(remaining.waitForExistence(timeout: 10), "Restzeit atem.session.remaining fehlt in der Ringmitte")
        let rest = try XCTUnwrap(remainingSeconds(), "Restzeit nicht lesbar: \(currentLabel(remaining) ?? "-")")
        XCTAssertTrue((24 * 60...25 * 60).contains(rest), "Restzeit soll zwischen 24:00 und 25:00 liegen, ist \(rest) s")
        for i in 0..<4 {
            XCTAssertTrue(element("atem.session.bellMark.\(i)").waitForExistence(timeout: 5), "Glockenpunkt \(i) fehlt")
        }
        XCTAssertFalse(element("atem.session.bellMark.4").exists, "mehr als vier Glockenpunkte")
        XCTAssertFalse(element("atem.session.roundLabel").exists, "Stille zeigt keine Zeile 'Runde'")

        endSession(backTo: "Zazen 25")
    }

    // MARK: - Test 2: Raster (AC-3)

    /// Verhalten (AC-3): Gehmeditation, Sitzen mit Ausklang und Einschlafen stehen je mit ihrem Zeilentext in der Liste und
    /// starten mit dem passenden Abschnittstext.
    func testRasterGehmeditationSitzenEinschlafen() throws {
        let raster: [(file: String, name: String, summary: String, total: Int, first: String)] = [
            ("zusatz-s4-gehmeditation.json", "Gehmeditation", "3 Abschnitte · 30:00 min", 3, "Sitzen"),
            ("zusatz-s4-sitzen-ausklang.json", "20 Minuten sitzen mit Ausklang", "3 Abschnitte · 23:40 min", 3, "Ankommen"),
            ("zusatz-s4-einschlafen-still.json", "Einschlafen", "15:00 min", 1, "Stille"),
        ]
        for entry in raster {
            try deliverAndOpen(entry.file)
            let summary = rowSummary(entry.name, containing: entry.summary)
            XCTAssertNotNil(summary, "Zeile '\(entry.name)' zeigt nicht '\(entry.summary)'")
            if entry.total == 1 {
                XCTAssertFalse(summary?.contains("Abschnitt") ?? true, "ein Abschnitt: nur die Dauer, ist: \(summary ?? "-")")
            }
            try start(entry.name)
            expectSection(1, of: entry.total, entry.first, within: 30)
            endSession(backTo: entry.name)
        }
    }

    // MARK: - Test 3: Durchlauf (AC-5)

    /// Verhalten (AC-5): "Kurze Stille" zeigt "Abschnitt 1 von 2 · Sitzen" mit einem Glockenpunkt, nach etwa 70 s
    /// "Abschnitt 2 von 2 · Ausklang" mit Restzeit hoechstens 0:10 und endet nach etwa 80 s von selbst.
    /// Einschlafen (ohne Titel) zeigt "Abschnitt 1 von 1 · Stille".
    func testKurzeStilleWechseltAbschnittUndEndet() throws {
        try deliverAndOpen("zusatz-s4-stille-kurz.json")
        try start("Kurze Stille")
        expectSection(1, of: 2, "Sitzen", within: 30)
        XCTAssertTrue(element("atem.session.bellMark.0").waitForExistence(timeout: 5), "Glockenpunkt bei 1:00 fehlt")
        XCTAssertFalse(element("atem.session.bellMark.1").exists, "Sitzen (70 s, jede Minute) hat genau einen Glockenpunkt")
        XCTAssertFalse(element("atem.session.roundLabel").exists, "Stille zeigt keine Zeile 'Runde'")

        expectSection(2, of: 2, "Ausklang", within: 70 + 20)
        XCTAssertTrue(remaining.waitForExistence(timeout: 5), "Restzeit fehlt im Ausklang")
        let rest = try XCTUnwrap(remainingSeconds(), "Restzeit nicht lesbar: \(currentLabel(remaining) ?? "-")")
        XCTAssertLessThanOrEqual(rest, 10, "Restzeit im Ausklang hoechstens 0:10")

        // Ende von selbst: Abspieler weg, Liste wieder sichtbar, ohne "Beenden" zu tippen.
        XCTAssertTrue(waitUntilGone(sectionLabel, timeout: 10 + 20), "Sitzung endet nicht von selbst")
        XCTAssertTrue(waitUntilGone(app.buttons["Beenden"], timeout: 15), "Abspieler bleibt nach dem Ende offen")
        app.dismissHealthSheetIfAny()
        XCTAssertTrue(app.staticTexts["Kurze Stille"].firstMatch.waitForExistence(timeout: 15), "Liste nach dem Ende nicht sichtbar")

        try deliverAndOpen("zusatz-s4-einschlafen-still.json")
        try start("Einschlafen")
        expectSection(1, of: 1, "Stille", within: 30)
        endSession(backTo: "Einschlafen")
    }

    // MARK: - Test 4: Liste (AC-4)

    /// Verhalten (AC-4): Die Liste heisst "Meditationen" (nicht mehr "Atemübungen"); Zazen 25 zeigt
    /// "2 Abschnitte · 27:00 min", Box Breathing weiter seinen Rhythmus.
    func testUeberschriftMeditationenUndZeilentext() throws {
        try deliverAndOpen("s4-zazen-25.json")
        let heading = app.staticTexts["Meditationen"].firstMatch
        for _ in 0..<6 where !heading.exists { app.swipeUp() }
        XCTAssertTrue(heading.waitForExistence(timeout: 10), "Ueberschrift 'Meditationen' fehlt im Reiter Meditation")
        XCTAssertFalse(app.staticTexts["Atemübungen"].exists, "alte Ueberschrift 'Atemübungen' steht noch im Reiter Meditation")

        let summary = rowSummary("Zazen 25", containing: "2 Abschnitte · 27:00 min")
        XCTAssertNotNil(summary, "Zeile 'Zazen 25' zeigt nicht '2 Abschnitte · 27:00 min'")

        for _ in 0..<10 { app.swipeDown() }
        let box = element("atem.row.Box Breathing.info")
        XCTAssertTrue(box.waitForExistence(timeout: 10), "Zeile Box Breathing fehlt")
        for _ in 0..<10 where !box.isHittable { app.swipeUp() }
        let boxY = box.frame.midY
        let boxLine = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '4-4-4-4'")).allElementsBoundByIndex
            .filter { abs($0.frame.midY - boxY) < 80 }.first
        XCTAssertNotNil(boxLine, "Box Breathing zeigt nicht mehr seinen Rhythmus 4-4-4-4")
        XCTAssertFalse(boxLine?.label.contains("Abschnitte") ?? false, "Box Breathing darf keinen Abschnitts-Zeilentext haben")
    }

    // MARK: - Test 5: Loeschen ohne Bearbeiten (AC-8)

    /// Verhalten (AC-8): Das Menue "…" der Zeile Zazen 25 bietet "Löschen", aber kein Bearbeiten (kein Editor, kein "Speichern");
    /// nach der Rueckfrage ist die Zeile weg. Gegenprobe: Box Breathing (ohne Stille) oeffnet weiter den Editor.
    func testMeditationMitStilleNurLoeschen() throws {
        try deliverAndOpen("s4-zazen-25.json")
        let title = rowTitle("Zazen 25")
        let menu = try XCTUnwrap(rowMenuButton(belowTitleAt: title.frame.midY), "Knopf '…' der Zeile Zazen 25 fehlt")
        let menuFrame = menu.frame
        menu.tap()

        let delete = app.buttons["Löschen"].firstMatch
        for _ in 0..<8 where !(delete.exists && delete.isHittable) { app.swipeUp() }
        XCTAssertTrue(delete.waitForExistence(timeout: 10), "'Löschen' fehlt im Menue von Zazen 25")
        XCTAssertFalse(app.buttons["Speichern"].exists, "Meditation mit Stille darf kein Bearbeiten-Fenster oeffnen ('Speichern')")
        XCTAssertFalse(element("atem.editor.display").exists, "Bearbeiten-Fenster (Darstellung) offen")
        XCTAssertFalse(element("atem.editor.section.1").exists, "Bearbeiten-Fenster (Abschnitt 1) offen")
        let editItems = app.buttons.matching(NSPredicate(format: "label == 'Bearbeiten'")).allElementsBoundByIndex
            .filter { $0.exists && $0.frame != menuFrame }
        XCTAssertTrue(editItems.isEmpty, "Menue bietet 'Bearbeiten' an")

        XCTAssertTrue(app.tapDeleteConfirmingIfAsked(delete, wait: 5), "Rueckfrage beim Loeschen fehlt")
        XCTAssertTrue(waitUntilGone(app.staticTexts["Zazen 25"].firstMatch, timeout: 15), "Zazen 25 nach Bestaetigung noch in der Liste")

        // Gegenprobe: Atemuebung ohne Stille behaelt Bearbeiten.
        for _ in 0..<10 { app.swipeDown() }
        let info = element("atem.row.Box Breathing.info")
        XCTAssertTrue(info.waitForExistence(timeout: 10), "Zeile Box Breathing fehlt")
        for _ in 0..<10 where !info.isHittable { app.swipeUp() }
        let edit = app.buttons.matching(identifier: "Bearbeiten").allElementsBoundByIndex
            .first { $0.isHittable && abs($0.frame.midY - info.frame.midY) < 30 }
        try XCTUnwrap(edit, "Bearbeiten-Knopf der Zeile Box Breathing fehlt").tap()
        XCTAssertTrue(app.buttons["Speichern"].waitForExistence(timeout: 10), "Box Breathing oeffnet kein Bearbeiten-Fenster mehr")
        app.buttons["Abbrechen"].firstMatch.tap()
    }
}
