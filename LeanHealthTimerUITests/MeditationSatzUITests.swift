//
//  MeditationSatzUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #212 (S5 Meditation: Satz je Abschnitt und leise Glocke).
//  Spec: DOCS/specs/features/feature-212-meditation-satz.md, Test Plan Punkte 1, 2, 3, 9b (AC-1, AC-2, AC-4, AC-6, AC-10).
//  Aufruf: ./Scripts/run-uitests.sh MeditationSatzUITests/<Methode>   (immer mit Klasse)
//
//  Lieferprobe zuerst: Die Lieferungen kommen ueber den DEBUG-Testeinstieg `uitest-claude-apply` mit
//  `UITEST_CLAUDE_DELIVERY`, Inhalt unveraendert aus den Paaren unter `Contracts/deliveries/vertrag/` (#247 AC-7, `ChainDelivery`) (Pfad ueber #filePath); nur
//  `deliveryId` wird je Lauf neu vergeben. Der Teardown nimmt die Meditationen per Ruecknahme (`kind: withdrawal`) zurueck.
//
//  Gelieferte Saetze, Titel und Namen werden aus der Beispieldatei gelesen, nie als Literal geprueft. Kennungen laut Spec:
//  atem.session.sectionText (Satz unter dem Ring, neu), atem.session.remaining (Restzeit in der Ringmitte),
//  atem.session.sectionLabel (Abschnittszeile "x von y · Titel"). Laeufe sind echte Zeit; jeder Abschnitt wartet mit
//  eigener Frist (Abschnittszeit + 15 bis 20 s), nie mit festem Schlaf.
//
//  Heute rot (AC-1, AC-2, AC-6, AC-10): der Leser verwirft Lieferungen mit `text` bzw. `bell.soft`, die Meditation fehlt
//  in der Liste. Gegenprobe (AC-4, Zazen 25 ohne Satz) ist heute gruen und bleibt gruen.
//

import XCTest

final class MeditationSatzUITests: XCTestCase {
    var app: XCUIApplication!
    private var itemIds: [String] = []

    private typealias Json = [String: Any]

    private static let files = ["s5-koerperreise-am-abend.json", "zusatz-s5-metta.json", "zusatz-s5-muskelentspannung.json",
                                "zusatz-s5-leitsatz-tag.json", "s4-zazen-25.json"]
    /// Kennungen frueherer Laeufe (`valid/`, bis #247), nur zum Aufraeumen.
    private static let legacyItemIds = ["claude.koerperreise-am-abend", "claude.metta", "claude.muskelentspannung",
                                        "claude.leitsatz-tag", "claude.zazen-25"]
    private static var cleaned = false

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        if !Self.cleaned {
            Self.cleaned = true
            let ids = Self.files.compactMap { try? item(of: $0)["itemId"] as? String } + Self.legacyItemIds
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

    /// Erstes (einziges) Element der Lieferung `name`.
    private func item(of name: String) throws -> Json {
        let items = (try validFile(name)["items"] as? [Json]) ?? []
        return try XCTUnwrap(items.first, "\(name): items leer")
    }

    /// Name der Meditation aus der Datei.
    private func name(of file: String) throws -> String {
        try XCTUnwrap(try item(of: file)["name"] as? String, "\(file): name fehlt")
    }

    /// Abschnitte der Meditation aus der Datei (Satz `text`, Titel `title`).
    private func sections(of file: String) throws -> [Json] {
        try XCTUnwrap(try item(of: file)["sections"] as? [Json], "\(file): sections fehlen")
    }

    private func sentence(_ file: String, _ index: Int) throws -> String {
        try XCTUnwrap(try sections(of: file)[index]["text"] as? String, "\(file): Abschnitt \(index + 1) ohne text")
    }

    private func title(_ file: String, _ index: Int) throws -> String {
        try XCTUnwrap(try sections(of: file)[index]["title"] as? String, "\(file): Abschnitt \(index + 1) ohne title")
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
              "createdAt": "2026-12-06T16:30:00Z", "why": "UI-Test Ruecknahme",
              "items": ids.map { ["kind": "withdrawal", "itemId": $0] as Json }])
    }

    // MARK: - Start und Suche

    private func launch(delivery: String? = nil) {
        app.launchArguments = ["enable-testing"]  // #235 (AC-S3-11): keine erzwungene Sprache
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
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        app.tabBars.buttons.element(boundBy: 0).tap()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private var sectionText: XCUIElement { element("atem.session.sectionText") }
    private var sectionLabel: XCUIElement { element("atem.session.sectionLabel") }
    private var remaining: XCUIElement { element("atem.session.remaining") }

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

    /// Wartet, bis `element` genau `expected` zeigt; fragt alle 0,25 s ab.
    private func waitForExactLabel(_ element: XCUIElement, _ expected: String, timeout: TimeInterval) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        repeat {
            if currentLabel(element) == expected { return true }
            wait(seconds: 0.25)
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

    /// Startet die Meditation `name` ohne etwas einzustellen. Health-Rueckfragen werden wie in HealthSheetHelper
    /// behandelt; das Health-Blatt wird nur so lange abgewartet, bis der Abspieler steht (kurze Abschnitte von 5 s).
    /// #235 (AC-S3-11): Start-Knopf ohne Kennung, gefunden ueber die Lage (KetteMeditationHilfe), nicht ueber Text.
    private func start(_ name: String) throws {
        let frame = try XCTUnwrap(app.meditationStartFrame(rowTitle: rowTitle(name)), "Start-Knopf neben '\(name)' fehlt")
        app.meditationTap(frame)
        app.handleProgramStartHealthPrompts()
        app.dismissHealthSheetIfAny(until: sectionLabel)
    }

    /// Abschnittszeile zeigt Abschnitt `n` von `total` mit Titel `title` (Zahlen und Titel, ohne festen Text).
    private func expectSection(_ n: Int, of total: Int, _ title: String, within timeout: TimeInterval,
                               file: StaticString = #filePath, line: UInt = #line) {
        let pattern = #"(^|\D)\#(n)\D+\#(total)(\D|$)"#
        let end = Date().addingTimeInterval(timeout)
        var current: String?
        repeat {
            current = currentLabel(sectionLabel)
            if let current, current.contains(title), current.range(of: pattern, options: .regularExpression) != nil { return }
            wait(seconds: 0.25)
        } while Date() < end
        XCTFail("Abschnittszeile soll \(n) von \(total) · \(title) zeigen, ist: \(current ?? "-")", file: file, line: line)
    }

    /// Satz unter dem Ring zeigt genau `expected` (Wert aus der Beispieldatei).
    private func expectSentence(_ expected: String, within timeout: TimeInterval, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(waitForExactLabel(sectionText, expected, timeout: timeout),
                      "Satz unter dem Ring (atem.session.sectionText) soll '\(expected)' sein, ist: \(currentLabel(sectionText) ?? "fehlt")",
                      file: file, line: line)
    }

    /// Restzeit "mm:ss" in Sekunden (aus Text oder Wert der Ringmitte).
    private func remainingSeconds() -> Int? {
        guard let label = currentLabel(remaining),
              let match = label.range(of: #"\d{1,2}:\d{2}"#, options: .regularExpression) else { return nil }
        let parts = label[match].split(separator: ":").compactMap { Int($0) }
        return parts.count == 2 ? parts[0] * 60 + parts[1] : nil
    }

    /// Beendet die laufende Sitzung per "Beenden" (Knopf ohne Kennung, ueber die Lage, #235); danach ist die Liste
    /// wieder sichtbar.
    private func endSession(backTo name: String, file: StaticString = #filePath, line: UInt = #line) {
        let endFrame = app.waitForMeditationEndFrame(timeout: 10)
        XCTAssertNotNil(endFrame, "Knopf 'Beenden' fehlt", file: file, line: line)
        if let endFrame { app.meditationTap(endFrame) }
        app.dismissHealthSheetIfAny()
        XCTAssertTrue(waitUntilGone(sectionLabel, timeout: 15), "Abspieler bleibt nach 'Beenden' offen", file: file, line: line)
        XCTAssertTrue(app.staticTexts[name].firstMatch.waitForExistence(timeout: 15), "Liste nach 'Beenden' nicht sichtbar",
                      file: file, line: line)
    }

    /// Knopf "…" der Zeile (bestehend: Kennung "Bearbeiten" unter dem Titel, wie MeditationLieferungUITests).
    private func rowMenuButton(belowTitleAt rowY: CGFloat) -> XCUIElement? {
        app.buttons.matching(identifier: "Bearbeiten")
            .allElementsBoundByIndex
            .filter { $0.isHittable && $0.frame.midY > rowY - 30 && $0.frame.midY - rowY < 150 }
            .min { abs($0.frame.midY - rowY) < abs($1.frame.midY - rowY) }
    }

    /// Bestaetigungsknopf der Rueckfrage (Popover, Blatt oder Alert), nicht der Ausgangsknopf.
    private func confirmButton(excluding frame: CGRect, timeout: TimeInterval) -> XCUIElement? {
        let end = Date().addingTimeInterval(timeout)
        repeat {
            for container in [app.popovers, app.sheets, app.alerts] {
                let candidates = container.buttons.allElementsBoundByIndex.filter { $0.exists && $0.frame != frame && $0.identifier != "PopoverDismissRegion" }
                if let first = candidates.first { return first }
            }
            wait(seconds: 0.25)
        } while Date() < end
        return nil
    }

    // MARK: - Test 1: Lieferprobe (AC-1, erster roter Test)

    /// Verhalten (AC-1): "Körperreise am Abend" aus der Lieferung startet ohne Zutun. Unter dem Ring steht der Satz des
    /// ersten Abschnitts, die Restzeit in der Ringmitte liegt zwischen 1:00 und 1:30, die Abschnittszeile zeigt
    /// 1 von 8 mit dem Titel des ersten Abschnitts; nach "Beenden" ist die Liste wieder da.
    func testLieferprobeKoerperreiseZeigtSatzUnterDemRing() throws {
        let file = "s5-koerperreise-am-abend.json"
        let meditation = try name(of: file)
        XCTAssertEqual(try sections(of: file).count, 8, "Beispieldatei soll 8 Abschnitte haben")
        try deliverAndOpen(file)
        try start(meditation)

        expectSection(1, of: 8, try title(file, 0), within: 30)
        expectSentence(try sentence(file, 0), within: 10)
        XCTAssertTrue(remaining.waitForExistence(timeout: 10), "Restzeit atem.session.remaining fehlt in der Ringmitte")
        let rest = try XCTUnwrap(remainingSeconds(), "Restzeit nicht lesbar: \(currentLabel(remaining) ?? "-")")
        XCTAssertTrue((60...90).contains(rest), "Restzeit soll zwischen 1:00 und 1:30 liegen, ist \(rest) s")

        // Satz steht unter dem Ring: unterhalb der Restzeit in der Ringmitte.
        XCTAssertGreaterThan(sectionText.frame.minY, remaining.frame.maxY, "Satz soll unter dem Ring stehen, nicht in der Mitte")

        endSession(backTo: meditation)
    }

    // MARK: - Test 2: Wechsel des Satzes (AC-2)

    /// Verhalten (AC-2): Muskelentspannung (5 s Anspannen, 20 s Loesen): Nach etwa 5 s ersetzt der Satz des zweiten
    /// Abschnitts den ersten (2 von 12), nach weiteren etwa 20 s der Satz des dritten (3 von 12).
    func testMuskelentspannungWechseltSatzNachFuenfSekunden() throws {
        let file = "zusatz-s5-muskelentspannung.json"
        let meditation = try name(of: file)
        let all = try sections(of: file)
        XCTAssertEqual(all.count, 12, "Beispieldatei soll 12 Abschnitte haben")
        XCTAssertEqual(all[0]["seconds"] as? Int, 5)
        XCTAssertEqual(all[1]["seconds"] as? Int, 20)
        try deliverAndOpen(file)
        try start(meditation)

        expectSentence(try sentence(file, 0), within: 30)
        expectSection(1, of: 12, try title(file, 0), within: 5)

        expectSentence(try sentence(file, 1), within: 5 + 15)
        expectSection(2, of: 12, try title(file, 1), within: 5)
        XCTAssertNotEqual(currentLabel(sectionText), try sentence(file, 0), "Satz des ersten Abschnitts steht noch da")

        expectSentence(try sentence(file, 2), within: 20 + 20)
        expectSection(3, of: 12, try title(file, 2), within: 5)

        endSession(backTo: meditation)
    }

    // MARK: - Test 3: Ohne Satz unveraendert (AC-4, Gegenprobe)

    /// Verhalten (AC-4): Zazen 25 hat keinen Satz: Abschnittszeile und Restzeit wie in S4, aber kein Satz unter dem Ring.
    func testMeditationOhneTextHatKeineSatzAnzeige() throws {
        let file = "s4-zazen-25.json"
        let meditation = try name(of: file)
        XCTAssertTrue(try sections(of: file).allSatisfy { $0["text"] == nil }, "Gegenprobe braucht eine Meditation ohne text")
        try deliverAndOpen(file)
        try start(meditation)

        expectSection(1, of: 2, try title(file, 0), within: 30)
        XCTAssertTrue(remaining.waitForExistence(timeout: 10), "Restzeit atem.session.remaining fehlt in der Ringmitte")
        let rest = try XCTUnwrap(remainingSeconds(), "Restzeit nicht lesbar: \(currentLabel(remaining) ?? "-")")
        XCTAssertTrue((24 * 60...25 * 60).contains(rest), "Restzeit soll zwischen 24:00 und 25:00 liegen, ist \(rest) s")
        XCTAssertFalse(sectionText.exists, "Ohne text darf es keine Satz-Anzeige geben: \(currentLabel(sectionText) ?? "-")")

        endSession(backTo: meditation)
    }

    // MARK: - Test 9b: Raster in der Sitzung (AC-6)

    /// Verhalten (AC-6): "Metta" und "Leitsatz für den Tag" zeigen nach dem Start genau den Satz ihres ersten Abschnitts.
    func testMettaUndLeitsatzZeigenErstenSatz() throws {
        for file in ["zusatz-s5-metta.json", "zusatz-s5-leitsatz-tag.json"] {
            let meditation = try name(of: file)
            try deliverAndOpen(file)
            try start(meditation)
            expectSection(1, of: try sections(of: file).count, try title(file, 0), within: 30)
            expectSentence(try sentence(file, 0), within: 10)
            endSession(backTo: meditation)
        }
    }

    // MARK: - Test 9b: Loeschen (AC-10)

    /// Verhalten (AC-10): Die gelieferte "Körperreise am Abend" laesst sich ueber das Menue "…" der Zeile mit dem Loeschen-Knopf
    /// entfernen und ist danach aus der Liste "Meditationen" verschwunden.
    func testKoerperreiseLaesstSichLoeschen() throws {
        let file = "s5-koerperreise-am-abend.json"
        let meditation = try name(of: file)
        try deliverAndOpen(file)
        let row = rowTitle(meditation)
        let menu = try XCTUnwrap(rowMenuButton(belowTitleAt: row.frame.midY), "Knopf '…' der Zeile '\(meditation)' fehlt")
        menu.tap()

        // #235 (AC-S3-11): Der Loeschen-Knopf hat keine Kennung. Bei Stille-Inhalten ist es der einzige Knopf im Formular des
        // Blatts; die Rueckfrage (Apple-Sprechblase) hat nur den roten Bestaetigungsknopf.
        let delete = app.collectionViews.buttons.firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: 10), "'Löschen' fehlt im Menue von '\(meditation)'")
        let deleteFrame = delete.frame
        delete.tap()
        XCTAssertTrue(confirmButton(excluding: deleteFrame, timeout: 5)?.tapIfExists() == true, "Rueckfrage beim Loeschen fehlt")
        XCTAssertTrue(waitUntilGone(app.staticTexts[meditation].firstMatch, timeout: 15), "'\(meditation)' nach Bestaetigung noch in der Liste")
    }
}

private extension XCUIElement {
    func tapIfExists() -> Bool {
        guard exists else { return false }
        tap()
        return true
    }
}
