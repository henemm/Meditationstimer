//
//  MeditationSperrbildschirmUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #202 (S11 Sperrbildschirm fuer jede Meditation).
//  Spec: DOCS/specs/features/feature-202-sperrbildschirm.md, Test Plan Punkte 1, 2, 3 (AC-1, AC-7, AC-3).
//  Aufruf: ./Scripts/run-uitests.sh MeditationSperrbildschirmUITests/<Methode>   (immer mit Klasse)
//
//  Lieferprobe zuerst: Die Wim-Hof-Lieferung ist die Eingabe aus `Contracts/deliveries/vertrag/s11-wim-hof-sperrbildschirm.json`
//  (unveraendert), als Lieferung /2 verpackt (Muster WorkoutTeileUITests), mit eigener itemId und je Lauf neuer deliveryId.
//  Zazen kommt unveraendert aus `Contracts/deliveries/valid/breath-zazen-25.json`. Der Teardown nimmt alles per
//  Ruecknahme (`kind: withdrawal`) zurueck.
//
//  Beleg der Live-Activity-Felder: Widget-Prozess und Konsole sind aus XCUITest nicht lesbar. Die App legt (nur DEBUG,
//  nur `enable-testing`) das unsichtbare Element `atem.session.liveStep` an; sein accessibilityValue spiegelt die zuletzt
//  an die Live Activity gesendeten Felder: `kind=<stepKind>|section=<x>/<y>|total=<open|closed>|ended=<0|1>`.
//  Hintergrund und zurueck: Home-Taste, dann `app.activate()`. Kein fester deutscher Text in den Pruefungen; Zahlen und
//  Werte kommen aus den Beispieldateien.
//
//  Heute rot: das Element `atem.session.liveStep` gibt es nicht, Atem sendet keine Schrittfelder.
//

import XCTest

final class MeditationSperrbildschirmUITests: XCTestCase {
    var app: XCUIApplication!
    private var itemIds: [String] = []

    private typealias Json = [String: Any]

    private static let wimHofItemId = "claude.wim-hof-sperrbildschirm-202"
    private static let zazenKurzItemId = "claude.zazen-kurz-sperrbildschirm-202"
    private static var cleaned = false

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        if !Self.cleaned {
            Self.cleaned = true
            // Reste frueherer Laeufe (auch gleichnamige Wim-Hof-Runden aus S2) entfernen, damit die Zeile eindeutig ist.
            launch(delivery: withdrawalJSON([Self.wimHofItemId, "claude.wim-hof-runden", "claude.zazen-25", Self.zazenKurzItemId]))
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

    private func object(at url: URL) throws -> Json {
        try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? Json, url.lastPathComponent)
    }

    private func text(_ json: Json) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: json), as: UTF8.self)
    }

    /// Eingabe der Lieferprobe S11 (unveraendert aus dem Vertragsbeispiel).
    private func wimHofInput() throws -> Json {
        let example = try object(at: root().appendingPathComponent("Contracts/deliveries/vertrag/s11-wim-hof-sperrbildschirm.json"))
        return try XCTUnwrap(example["input"] as? Json, "s11-wim-hof-sperrbildschirm.json: input fehlt")
    }

    /// Lieferprobe als Lieferung /2: `why` wandert in den Umschlag, dazu kind, eigene itemId und revision.
    private func wimHofDelivery() throws -> String {
        var input = try wimHofInput()
        let why = try XCTUnwrap(input.removeValue(forKey: "why") as? String)
        input["kind"] = "breath"; input["itemId"] = Self.wimHofItemId; input["revision"] = 1
        if !itemIds.contains(Self.wimHofItemId) { itemIds.append(Self.wimHofItemId) }
        return text(["format": "hhhaven.delivery/2", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
                     "createdAt": "2026-12-06T10:15:00Z", "why": why, "items": [input]])
    }

    /// Ausgerollte Abschnittszahl der Lieferprobe: Abschnitte x Folge-Runden (Wert aus der Datei, nicht angenommen).
    private func wimHofSectionCount() throws -> Int {
        let input = try wimHofInput()
        let sections = try XCTUnwrap(input["sections"] as? [Json])
        return sections.count * max((input["rounds"] as? Int) ?? 1, 1)
    }

    /// Index (0-basiert) des ersten Abschnitts mit Halten bis Tippen in der Lieferprobe.
    private func wimHofHoldIndex() throws -> Int {
        let sections = try XCTUnwrap(try wimHofInput()["sections"] as? [Json])
        return try XCTUnwrap(sections.firstIndex { ($0["untilTap"] as? Bool) == true }, "Lieferprobe ohne Halten bis Tippen")
    }

    /// Dauer des ersten Abschnitts der Lieferprobe in Sekunden (Muster x Runden).
    private func wimHofFirstSectionSeconds() throws -> Int {
        let first = try XCTUnwrap((try wimHofInput()["sections"] as? [Json])?.first)
        let keys = ["inhaleSeconds", "holdInSeconds", "exhaleSeconds", "holdOutSeconds"]
        let perRound = keys.reduce(0) { $0 + ((first[$1] as? Int) ?? 0) }
        return perRound * max((first["rounds"] as? Int) ?? 1, 1)
    }

    private func validFile(_ name: String) throws -> Json {
        let file = try object(at: root().appendingPathComponent("Contracts/deliveries/valid/\(name)"))
        return try XCTUnwrap(file["delivery"] as? Json, "\(name): delivery fehlt")
    }

    /// Lieferung aus `Contracts/deliveries/valid/<name>`, nur mit neuer `deliveryId`.
    private func validDelivery(_ name: String) throws -> String {
        var delivery = try validFile(name)
        delivery["deliveryId"] = UUID().uuidString.lowercased()
        for item in (delivery["items"] as? [Json]) ?? [] {
            if let id = item["itemId"] as? String, !itemIds.contains(id) { itemIds.append(id) }
        }
        return text(delivery)
    }

    private func validItem(_ name: String) throws -> Json {
        try XCTUnwrap(((try validFile(name)["items"]) as? [Json])?.first, "\(name): items leer")
    }

    /// "Zazen 25" gekuerzt (AC-11): beide Abschnitte auf `seconds`, eigene itemId und deliveryId, sonst unveraendert.
    private func zazenKurzDelivery(seconds: Int) throws -> String {
        var delivery = try validFile("breath-zazen-25.json")
        delivery["deliveryId"] = UUID().uuidString.lowercased()
        var item = try XCTUnwrap((delivery["items"] as? [Json])?.first)
        var sections = try XCTUnwrap(item["sections"] as? [Json])
        XCTAssertEqual(sections.count, 2, "Zazen 25 hat zwei Abschnitte")
        for i in sections.indices { sections[i]["seconds"] = seconds }
        item["sections"] = sections
        item["itemId"] = Self.zazenKurzItemId
        delivery["items"] = [item]
        if !itemIds.contains(Self.zazenKurzItemId) { itemIds.append(Self.zazenKurzItemId) }
        return text(delivery)
    }

    private func withdrawalJSON(_ ids: [String]) -> String {
        text(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-12-06T16:30:00Z", "why": "UI-Test Ruecknahme",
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

    private func deliverAndOpen(_ delivery: String) {
        if app.state != .notRunning { app.terminate() }
        launch(delivery: delivery)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        app.tabBars.buttons.element(boundBy: 0).tap()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private var liveStep: XCUIElement { app.descendants(matching: .any)["atem.session.liveStep"] }
    private var sectionLabel: XCUIElement { element("atem.session.sectionLabel") }

    /// Wartet ohne Schlaf-Aufruf (nie vorzeitig erfuellte, umgekehrte Erwartung).
    private func wait(seconds: TimeInterval) {
        guard seconds > 0 else { return }
        let never = XCTestExpectation(description: "Wartezeit")
        never.isInverted = true
        _ = XCTWaiter().wait(for: [never], timeout: seconds)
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

    /// App in den Hintergrund (Home-Taste) und nach `seconds` zurueck.
    private func backgroundAndReturn(after seconds: TimeInterval = 2) {
        XCUIDevice.shared.press(.home)
        wait(seconds: seconds)
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10), "App kommt nicht in den Vordergrund zurueck")
    }

    // MARK: - Pruefelement atem.session.liveStep

    /// Aktueller Wert des Pruefelements als Felder (kind, section, total, ended); nil, wenn das Element fehlt.
    private func liveFields() -> [String: String]? {
        guard liveStep.exists, let snap = try? liveStep.snapshot() else { return nil }
        let raw = (snap.value as? String) ?? ""
        guard !raw.isEmpty else { return [:] }
        var out: [String: String] = [:]
        for pair in raw.split(separator: "|") {
            let kv = pair.split(separator: "=", maxSplits: 1).map(String.init)
            if kv.count == 2 { out[kv[0]] = kv[1] }
        }
        return out
    }

    private func liveRaw() -> String {
        guard liveStep.exists, let snap = try? liveStep.snapshot() else { return "Element atem.session.liveStep fehlt" }
        return (snap.value as? String) ?? "-"
    }

    /// Wartet, bis das Pruefelement alle `expected`-Felder traegt; fragt alle 0,5 s ab.
    private func expectLive(_ expected: [String: String], within timeout: TimeInterval, _ what: String,
                            file: StaticString = #filePath, line: UInt = #line) {
        if !liveStep.waitForExistence(timeout: min(timeout, 30)) {
            XCTFail("\(what): Pruefelement atem.session.liveStep fehlt (Atem meldet keine Schrittfelder an die Live Activity)",
                    file: file, line: line)
            return
        }
        let end = Date().addingTimeInterval(timeout)
        repeat {
            if let f = liveFields(), expected.allSatisfy({ f[$0.key] == $0.value }) { return }
            wait(seconds: 0.5)
        } while Date() < end
        XCTFail("\(what): erwartet \(expected.sorted { $0.key < $1.key }), ist: \(liveRaw())", file: file, line: line)
    }

    /// Beendet die laufende Sitzung per "Beenden"; danach ist der Abspieler verschwunden.
    private func endSession(file: StaticString = #filePath, line: UInt = #line) {
        let end = app.buttons["Beenden"].firstMatch
        XCTAssertTrue(end.waitForExistence(timeout: 10), "Knopf 'Beenden' fehlt", file: file, line: line)
        let endFrame = end.frame
        end.tap()
        if let confirm = app.questionButton("Beenden"), confirm.exists, confirm.isHittable, confirm.frame != endFrame { confirm.tap() }
        app.dismissHealthSheetIfAny()
        XCTAssertTrue(waitUntilGone(sectionLabel, timeout: 15), "Abspieler bleibt nach 'Beenden' offen", file: file, line: line)
    }

    // MARK: - Test 1: Lieferprobe (AC-1, erster roter Test)

    /// Verhalten (AC-1): Die Lieferprobe "Wim-Hof-Runden" startet ohne Zutun; nach Hintergrund und Rueckkehr meldet sie
    /// an den Sperrbildschirm "gewoehnlicher Schritt, Abschnitt 1 von N, Sitzungsende offen"; im Abschnitt Halten bis
    /// Tippen "hold" mit offenem Ende; nach dem Tipp aus dem Halten wieder "timed" mit dem Folgeabschnitt.
    func testLieferprobeWimHofMeldetAbschnittUndHalten() throws {
        let total = try wimHofSectionCount()
        let hold = try wimHofHoldIndex() + 1
        let name = try XCTUnwrap(try wimHofInput()["name"] as? String)
        deliverAndOpen(try wimHofDelivery())
        try start(name)

        expectLive(["kind": "timed", "section": "1/\(total)", "total": "open", "ended": "0"], within: 30, "Start Abschnitt 1")
        backgroundAndReturn()
        expectLive(["kind": "timed", "section": "1/\(total)", "total": "open", "ended": "0"], within: 10,
                   "Abschnitt 1 nach Hintergrund")

        // Halten bis Tippen: nach dem ersten Abschnitt (Dauer aus der Datei) plus Puffer fuer Startcountdown.
        expectLive(["kind": "hold", "section": "\(hold)/\(total)", "total": "open"],
                   within: TimeInterval(try wimHofFirstSectionSeconds() + 45), "Halten bis Tippen")
        backgroundAndReturn()
        expectLive(["kind": "hold", "section": "\(hold)/\(total)", "total": "open", "ended": "0"], within: 10,
                   "Halten nach Hintergrund (laeuft nicht ab)")

        // Tipp aus dem Halten nach der Fehltipp-Sperre von 1 s.
        let hint = element("atem.session.holdHint")
        XCTAssertTrue(hint.waitForExistence(timeout: 10), "Hinweis atem.session.holdHint fehlt im Halten")
        wait(seconds: 1.5)
        hint.tap()
        expectLive(["kind": "timed", "section": "\(hold + 1)/\(total)"], within: 10, "Folgeabschnitt nach dem Tipp")

        endSession()
    }

    // MARK: - Test 2: Beenden (AC-7)

    /// Verhalten (AC-7): Laeuft die Lieferprobe mit Live Activity, traegt das Pruefelement unmittelbar vor "Beenden"
    /// `ended=0`; nach "Beenden" verschwindet der Abspieler.
    func testBeendenBeendetLiveActivity() throws {
        let total = try wimHofSectionCount()
        let name = try XCTUnwrap(try wimHofInput()["name"] as? String)
        deliverAndOpen(try wimHofDelivery())
        try start(name)

        expectLive(["kind": "timed", "section": "1/\(total)", "ended": "0"], within: 30, "Laufende Sitzung vor Beenden")
        XCTAssertEqual(liveFields()?["ended"], "0", "Unmittelbar vor Beenden: Live Activity laeuft (ended=0)")
        endSession()
        XCTAssertTrue(waitUntilGone(app.buttons["Beenden"].firstMatch, timeout: 15), "Sitzungskarte bleibt nach 'Beenden' offen")
    }

    // MARK: - Test 3: Raster UI (AC-3)

    /// Verhalten (AC-3): "Zazen 25" (Stille mit Glocken, kein Halten) meldet nach Start und Hintergrund
    /// "gewoehnlicher Schritt, Abschnitt 1 von 2, Sitzungsende bekannt".
    func testZazenMeldetAbschnittOhneHalten() throws {
        let file = "breath-zazen-25.json"
        let item = try validItem(file)
        let name = try XCTUnwrap(item["name"] as? String)
        let total = try XCTUnwrap(item["sections"] as? [Json]).count
        deliverAndOpen(try validDelivery(file))
        try start(name)

        expectLive(["kind": "timed", "section": "1/\(total)", "total": "closed", "ended": "0"], within: 30, "Zazen Start")
        backgroundAndReturn()
        expectLive(["kind": "timed", "section": "1/\(total)", "total": "closed", "ended": "0"], within: 10,
                   "Zazen nach Hintergrund")

        endSession()
    }

    // MARK: - Test 4: Wirkung ueber die Zeit (AC-11)

    /// Verhalten (AC-11): "Zazen 25" gekuerzt (beide Abschnitte 20 s) laeuft; die App geht in Abschnitt 1 in den
    /// Hintergrund. Endet Abschnitt 1 im Hintergrund, meldet die Sitzung nach dem Zurueckholen ohne Zutun
    /// "Abschnitt 2 von 2, gewoehnlicher Schritt, Sitzungsende bekannt".
    func testZazenGekuerztWechseltImHintergrundAufAbschnitt2() throws {
        let sectionSeconds = 20
        let item = try validItem("breath-zazen-25.json")
        let name = try XCTUnwrap(item["name"] as? String)
        deliverAndOpen(try zazenKurzDelivery(seconds: sectionSeconds))
        try start(name)

        expectLive(["kind": "timed", "section": "1/2", "total": "closed", "ended": "0"], within: 30, "Gekuerzt: Abschnitt 1")
        // Abschnitt 1 hat hoechstens 20 s Rest: nach 24 s im Hintergrund laeuft sicher Abschnitt 2 (20 s lang).
        backgroundAndReturn(after: TimeInterval(sectionSeconds + 4))
        expectLive(["kind": "timed", "section": "2/2", "total": "closed", "ended": "0"], within: 5,
                   "Nach Ende von Abschnitt 1 im Hintergrund")

        if app.buttons["Beenden"].firstMatch.exists { endSession() }
    }

    // MARK: - Test 5: Bestand Atem (AC-13)

    /// Verhalten (AC-13): Die eingebaute Atemuebung "Box Breathing" (eine Folge) meldet an den Sperrbildschirm
    /// "gewoehnlicher Schritt, Abschnitt 1 von 1, Sitzungsende bekannt".
    func testBoxBreathingZeigtNeueAngaben() throws {
        if app.state != .notRunning { app.terminate() }
        launch()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        app.tabBars.buttons.element(boundBy: 0).tap()
        try start("Box Breathing")

        expectLive(["kind": "timed", "section": "1/1", "total": "closed", "ended": "0"], within: 30, "Box Breathing")
        backgroundAndReturn()
        expectLive(["kind": "timed", "section": "1/1", "total": "closed", "ended": "0"], within: 10,
                   "Box Breathing nach Hintergrund")

        let end = app.buttons["Beenden"].firstMatch
        XCTAssertTrue(end.waitForExistence(timeout: 10), "Knopf 'Beenden' fehlt")
        let endFrame = end.frame
        end.tap()
        if let confirm = app.questionButton("Beenden"), confirm.exists, confirm.isHittable, confirm.frame != endFrame { confirm.tap() }
        app.dismissHealthSheetIfAny()
        XCTAssertTrue(waitUntilGone(app.buttons["Beenden"].firstMatch, timeout: 15), "Abspieler bleibt nach 'Beenden' offen")
    }
}
