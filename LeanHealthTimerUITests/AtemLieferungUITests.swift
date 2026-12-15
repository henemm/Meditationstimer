//
//  AtemLieferungUITests.swift
//  LeanHealthTimerUITests
//
//  #180 (S2 Meditation: Atem mit Abschnitten, Halten bis Tippen, Kreis und Runden der Folge von Claude beschreiben).
//  Spec: DOCS/specs/features/feature-180-atem-abschnitte.md, Test Plan Punkte 1, 2, 2b, 3 (AC-1, AC-2, AC-6, AC-7, AC-9).
//  Aufruf: ./Scripts/run-uitests.sh AtemLieferungUITests/<Methode>   (immer mit Klasse)
//
//  Die Lieferung kommt wie in WorkoutTeileUITests ueber den DEBUG-Testeinstieg: Startargument `uitest-claude-apply`,
//  Umgebungsvariable `UITEST_CLAUDE_DELIVERY`. Der Inhalt wird unveraendert aus den Paaren unter `Contracts/deliveries/vertrag/` gelesen (#247 AC-7, `ChainDelivery`)
//  (Pfad ueber #filePath); nur `deliveryId` wird je Lauf neu vergeben. Atemuebungen liegen in UserDefaults und bleiben
//  zwischen Laeufen; der Teardown nimmt sie per Ruecknahme (`kind: withdrawal`, `itemId`) wieder zurueck.
//
//  Kennungen (AtemView): atem.row.<Name>.start, atem.session.end, atem.session.sectionLabel ("Abschnitt x von y · Muster"
//  / "· Luft anhalten"), atem.editor.cancel,
//  atem.session.roundLabel, atem.session.circle, atem.session.phaseRing, atem.session.holdTimer, atem.session.holdTap,
//  atem.editor.display. Die Laeufe sind echte Zeit; jeder Abschnitt wartet mit eigener Frist (Abschnittszeit + 20 s),
//  nie mit festem Schlaf.
//
//  #229 Runde 3b (AC-17): laeuft in der Sprache des Simulators. Knoepfe ueber Kennungen, Namen aus der Lieferung,
//  geprüfte Texte woertlich aus dem Katalog der App (`UITestCatalog`).
//

import XCTest

final class AtemLieferungUITests: XCTestCase {
    var app: XCUIApplication!
    private var itemIds: [String] = []

    private typealias Json = [String: Any]

    /// Name aus der Lieferung `s2-wim-hof-runden.json`.
    private let wimHof = "Wim-Hof-Runden"

    /// Kennungen frueherer Laeufe (`valid/`, bis #247) und die der Paare.
    private static var allItemIds: [String] {
        ["claude.wim-hof-runden", "claude.anhalte-tabelle", "claude.abendatem-kreis", "claude.kreis-flach"]
            + ["s2-wim-hof-runden.json", "zusatz-s2-anhalte-tabelle.json", "zusatz-s2-abendatem-kreis.json",
               "zusatz-s2-kreis-flach.json"].compactMap { try? ChainDelivery($0).base().itemId }
    }
    private static var cleaned = false

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        if !Self.cleaned {
            Self.cleaned = true
            launch(delivery: withdrawalJSON(Self.allItemIds))
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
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

    /// Lieferung aus dem Paar `<name>`, nur mit neuer `deliveryId`; `edit` darf das erste Element aendern.
    private func validDelivery(_ name: String, edit: ((inout Json) -> Void)? = nil) throws -> String {
        var delivery = try validFile(name)
        delivery["deliveryId"] = UUID().uuidString.lowercased()
        var items = (delivery["items"] as? [Json]) ?? []
        if let edit, !items.isEmpty { edit(&items[0]) }
        delivery["items"] = items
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
        app.launchArguments = ["enable-testing"]
        app.launchEnvironment = [:]
        if let delivery {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery
        }
        app.launch()
        app.dismissHealthSheetIfAny()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func openAtemTab() {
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
        (try? element.snapshot())?.label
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

    /// Titel der gelieferten Atemuebung in der Liste; blaettert, bis er antippbar ist. Fehlt er, wurde nichts angenommen.
    private func rowTitle(_ name: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let title = app.staticTexts[name].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 30), "Atemuebung '\(name)' fehlt in der Liste: die Lieferung wurde nicht angenommen",
                      file: file, line: line)
        for _ in 0..<10 where !title.isHittable { app.swipeUp() }
        XCTAssertTrue(title.isHittable, "Zeile '\(name)' nicht sichtbar", file: file, line: line)
        return title
    }

    private func start(_ name: String) throws {
        let rowY = rowTitle(name).frame.midY
        let button = app.buttons.matching(identifier: "atem.row.\(name).start").allElementsBoundByIndex
            .first { $0.isHittable && abs($0.frame.midY - rowY) < 60 }
        let startButton = try XCTUnwrap(button, "Start-Knopf neben '\(name)' fehlt")
        XCTAssertEqual(startButton.label, UITestCatalog.text("Start"), "Beschriftung des Start-Knopfs")
        startButton.tap()
        app.handleProgramStartHealthPrompts()
    }

    /// „…“-Knopf (Kennung „Bearbeiten“) in der unteren Zeile der Karte unter `title`. Ist die Karte die letzte, kann diese Zeile
    /// unter der schwebenden Tab-Leiste liegen, obwohl der Titel antippbar ist: dann bis zu 5× weiterblaettern und die
    /// Titelposition je Versuch neu lesen.
    private func editButton(below title: XCUIElement) -> XCUIElement? {
        for attempt in 0...5 {
            if attempt > 0 { app.swipeUp() }
            let rowY = title.frame.midY
            let button = app.buttons.matching(identifier: "Bearbeiten").allElementsBoundByIndex
                .filter { $0.isHittable && $0.frame.midY > rowY && $0.frame.midY - rowY < 150 }
                .min { $0.frame.midY < $1.frame.midY }
            if let button { return button }
        }
        return nil
    }

    private var sectionLabel: XCUIElement { element("atem.session.sectionLabel") }

    private var endButton: XCUIElement { app.buttons.matching(identifier: "atem.session.end").firstMatch }

    /// Abschnittszeile im Wortlaut der laufenden Sprache; ohne `part` nur der Anfang bis zum Trennpunkt.
    private func sectionText(_ n: Int, of total: Int, _ part: String? = nil) -> String {
        UITestCatalog.text("Section %d of %d · %@", n, total, part ?? "")
    }

    private var holdText: String { UITestCatalog.text("Hold your breath") }

    /// Wartet, bis der Abschnitt `n` von `total` laeuft; Frist = Dauer des vorigen Abschnitts + 20 s.
    private func expectSection(_ n: Int, of total: Int, _ part: String? = nil, within timeout: TimeInterval,
                               file: StaticString = #filePath, line: UInt = #line) {
        let expected = sectionText(n, of: total, part)
        XCTAssertTrue(waitForLabel(sectionLabel, containing: [expected], timeout: timeout),
                      "Erwartet '\(expected)', ist: \(currentLabel(sectionLabel) ?? "-")", file: file, line: line)
    }

    /// Ende der Sitzung: Abspieler (Rundenzeile und "Beenden") verschwindet innerhalb der Frist.
    private func assertSessionEnds(within seconds: TimeInterval, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(endButton.exists, "Vorbedingung: Knopf 'Beenden' der laufenden Sitzung fehlt", file: file, line: line)
        XCTAssertEqual(endButton.label, UITestCatalog.text("End"), "Beschriftung von 'Beenden'", file: file, line: line)
        XCTAssertTrue(waitUntilGone(element("atem.session.roundLabel"), timeout: seconds),
                      "Sitzung endet nicht innerhalb \(Int(seconds)) s", file: file, line: line)
        XCTAssertTrue(waitUntilGone(endButton, timeout: 15), "Sitzungskarte bleibt nach dem Ende offen", file: file, line: line)
    }

    /// Halten bis Tippen: steht mindestens 5 s (Abschnitt wechselt nicht), dann beendet ein Tipp das Halten.
    private func holdAtLeastFiveSecondsThenTap(section n: Int, of total: Int, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element("atem.session.holdTimer").waitForExistence(timeout: 10), "Halte-Uhr fehlt", file: file, line: line)
        wait(seconds: 5)
        let label = currentLabel(sectionLabel) ?? "-"
        XCTAssertTrue(label.contains(sectionText(n, of: total, holdText)),
                      "Halten endet ohne Tipp, ist: \(label)", file: file, line: line)
        XCTAssertTrue(element("atem.session.holdTimer").exists, "Halte-Uhr nach 5 s weg, ohne Tipp", file: file, line: line)
        let tap = element("atem.session.holdTap")
        XCTAssertTrue(tap.waitForExistence(timeout: 5), "Tipp-Flaeche atem.session.holdTap fehlt", file: file, line: line)
        tap.tap()
    }

    // MARK: - Test 1: Lieferprobe (AC-1)

    /// Verhalten (AC-1): Wim-Hof-Runden aus der Lieferung laeuft ohne Zutun im Kreis, haelt bis zum Tipp, drei Folgerunden, 9 Abschnitte.
    func testLieferprobeWimHofLaeuftOhneZutun() throws {
        launch(delivery: try validDelivery("s2-wim-hof-runden.json"))
        openAtemTab()
        try start(wimHof)

        XCTAssertTrue(element("atem.session.circle").waitForExistence(timeout: 30), "Kreis atem.session.circle fehlt")
        XCTAssertFalse(element("atem.session.phaseRing").exists, "Ringe statt Kreis")
        for r in 0..<3 {
            let base = r * 3
            // Atem-Abschnitt 30 x (2-0-2) = 120 s
            expectSection(base + 1, of: 9, "2-0-2", within: r == 0 ? 30 : 21 + 20)
            XCTAssertTrue(element("atem.session.circle").exists, "Kreis fehlt in Runde \(r + 1)")
            // Halten bis Tippen
            expectSection(base + 2, of: 9, holdText, within: 120 + 20)
            holdAtLeastFiveSecondsThenTap(section: base + 2, of: 9)
            // einatmen 5, halten 15, ausatmen 1
            expectSection(base + 3, of: 9, "5-15-1", within: 20)
        }
        assertSessionEnds(within: 21 + 20)
    }

    // MARK: - Test 2: Raster (AC-2)

    /// Verhalten (AC-2, AC-3): Die Anhalte-Tabelle laeuft fuenf Abschnitte in Reihenfolge bis zum Ende.
    func testAnhalteTabelleLaeuftFuenfAbschnitte() throws {
        launch(delivery: try validDelivery("zusatz-s2-anhalte-tabelle.json"))
        openAtemTab()
        try start("Anhalte-Tabelle")
        let plan: [(pattern: String, seconds: TimeInterval)] = [("4-10-6", 80), ("4-15-6", 75), ("4-20-6", 90), ("4-25-6", 70), ("4-30-6", 80)]
        var previous: TimeInterval = 10
        for (i, step) in plan.enumerated() {
            expectSection(i + 1, of: 5, step.pattern, within: previous + 20)
            previous = step.seconds
        }
        XCTAssertTrue(element("atem.session.phaseRing").exists, "ohne display: Ringe")
        assertSessionEnds(within: previous + 20)
    }

    /// Verhalten (AC-2): "Ruhiger Abendatem mit Kreis" zeigt den Kreis und laeuft bis zum Ende; die flache Atemuebung mit Kreis ebenso.
    func testAbendatemKreisUndFlachKreis() throws {
        launch(delivery: try validDelivery("zusatz-s2-abendatem-kreis.json"))
        openAtemTab()
        try start("Ruhiger Abendatem mit Kreis")
        XCTAssertTrue(element("atem.session.circle").waitForExistence(timeout: 30), "Kreis fehlt beim Abendatem")
        expectSection(1, of: 2, "4-0-6", within: 10)
        expectSection(2, of: 2, "4-0-8", within: 60 + 20)
        assertSessionEnds(within: 72 + 20)

        app.terminate()
        launch(delivery: try validDelivery("zusatz-s2-kreis-flach.json"))
        openAtemTab()
        try start("Box mit Kreis")
        XCTAssertTrue(element("atem.session.circle").waitForExistence(timeout: 30), "Kreis fehlt bei der flachen Atemuebung")
        XCTAssertFalse(sectionLabel.exists, "flache Atemuebung hat keine Abschnittszeile")
        assertSessionEnds(within: 64 + 20)
    }

    /// Verhalten (AC-9): Eine Aktualisierung (hoehere revision) ohne display behaelt den Kreis.
    func testAktualisierungOhneDisplayBehaeltLokaleDarstellung() throws {
        launch(delivery: try validDelivery("zusatz-s2-abendatem-kreis.json"))
        openAtemTab()
        _ = rowTitle("Ruhiger Abendatem mit Kreis")
        app.terminate()

        launch(delivery: try validDelivery("zusatz-s2-abendatem-kreis.json") { item in
            item["revision"] = 2
            item.removeValue(forKey: "display")
        })
        openAtemTab()
        try start("Ruhiger Abendatem mit Kreis")
        XCTAssertTrue(element("atem.session.circle").waitForExistence(timeout: 30), "Kreis nach Aktualisierung ohne display verloren")
        XCTAssertFalse(element("atem.session.phaseRing").exists, "Ringe nach Aktualisierung ohne display")
    }

    // MARK: - Test 2b: Bearbeiten-Blatt eingefroren (AC-6)

    /// Verhalten (AC-6): Das Bearbeiten-Blatt bietet nichts Neues; ohne Speichern geschlossen bleiben 9 Abschnitte und Kreis.
    func testBearbeitenBlattAendertNichts() throws {
        launch(delivery: try validDelivery("s2-wim-hof-runden.json"))
        openAtemTab()
        let title = rowTitle(wimHof)
        try XCTUnwrap(editButton(below: title), "Bearbeiten-Knopf fehlt").tap()
        let display = element("atem.editor.display")
        XCTAssertTrue(display.waitForExistence(timeout: 10), "Bearbeiten-Blatt oeffnet nicht")
        XCTAssertTrue(display.buttons[UITestCatalog.text("Circle")].isSelected, "Kreis im Bearbeiten-Blatt nicht gewaehlt")
        // Eingefroren: nur die bekannten Bedienelemente (Darstellung, Abschnitte, Halten); der Abschnitt 1 zeigt das gelieferte Muster.
        XCTAssertTrue(element("atem.editor.section.1").exists, "Abschnitt 1 fehlt im Bearbeiten-Blatt")
        let cancel = app.buttons.matching(identifier: "atem.editor.cancel").firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: 5), "Abbrechen fehlt")
        XCTAssertEqual(cancel.label, UITestCatalog.text("Cancel"), "Beschriftung von 'Abbrechen'")
        cancel.tap()

        try start(wimHof)
        XCTAssertTrue(element("atem.session.circle").waitForExistence(timeout: 30), "Kreis nach dem Bearbeiten-Blatt verloren")
        expectSection(1, of: 9, nil, within: 10)
    }

    // MARK: - Test 3: Ruecknahme (AC-7)

    /// Verhalten (AC-7): Nach der Ruecknahme derselben `itemId` ist die Atemuebung aus der Liste verschwunden.
    func testRuecknahmeEntferntAtemuebung() throws {
        launch(delivery: try validDelivery("s2-wim-hof-runden.json"))
        openAtemTab()
        _ = rowTitle(wimHof)
        app.terminate()
        launch(delivery: withdrawalJSON([try ChainDelivery("s2-wim-hof-runden.json").base().itemId]))
        openAtemTab()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30))
        XCTAssertTrue(waitUntilGone(app.staticTexts[wimHof].firstMatch, timeout: 15), "Atemuebung nach der Ruecknahme noch in der Liste")
    }
}
