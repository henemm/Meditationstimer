//
//  LiveActivityHeldUITests.swift
//  LeanHealthTimerUITests
//
//  #247 (S12 Schnitt 5, AC-3): Beleg, dass Start und Aktualisierung der Live Activity den Zustand aus
//  `LiveActivityController.contentState(...)` wirklich an ActivityKit uebergeben, nicht nur richtig rechnen.
//  Spec: DOCS/specs/features/feature-247-nachweis-meditation-workout.md, AC-3 (Variante A).
//
//  Pruefelement (nur DEBUG, nur mit `enable-testing`): `liveactivity.held`, Wert = was ActivityKit haelt
//  (`Activity<MeditationAttributes>.activities.first?.content.state`), Form
//      `kind=<stepKind|->|label=<stepLabel|->|paused=<0|1>`
//  oder `none`, solange keine Live Activity laeuft. Angehaengt an die Sitzungsansichten (Atem, Training, Meditation).
//
//  #229 Runde 6 (AC-40, Spec DOCS/specs/fast/feat-229-runde6-la-why-paare.md AC-1 bis AC-3): der Wert endet zusaetzlich auf
//      `|end=<s>|phaseEnd=<s|->` (ganze Sekunden bis `endDate` bzw. `phaseEndDate`, `-` ohne `phaseEndDate`).
//  Meditation (`zusatz-s4-stille-kurz`) und Atem (`s2-wim-hof-runden`) pruefen diese Zeitwerte gegen Sollwerte aus der Lieferung.
//
//  Ablauf: Lieferung "Tabata klassisch" aus dem Paar (zwei Arbeitsschritte mit verschiedenen Uebungen, dazwischen
//  Erholung). Nach dem Start haelt ActivityKit einen Arbeitsschritt (`kind=timed`, Name nicht leer); nach dem
//  Schrittwechsel haelt es den naechsten Arbeitsschritt mit anderem Namen. Kein fester Text (D9), keine erzwungene Sprache.
//

import XCTest

final class LiveActivityHeldUITests: XCTestCase {
    var app: XCUIApplication!
    private static let tabata = "zusatz-s1-tabata-klassisch.json"
    private static let stilleKurz = "zusatz-s4-stille-kurz.json"
    private static let wimHof = "s2-wim-hof-runden.json"
    private var delivered = false
    /// Eingespeiste Paar-Lieferungen (Runde 6); der Teardown nimmt sie mit der Ruecknahme aus dem Paar zurueck.
    private var deliveredItems: [ChainDelivery.Item] = []

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        if delivered, let withdraw = try? ChainDelivery(Self.tabata).withdraw() {
            app.terminate()
            launch(delivery: withdraw.json)
            app.terminate()
        }
        for item in deliveredItems {
            app.terminate()
            launch(delivery: item.withdrawalJSON)
            app.terminate()
        }
        deliveredItems = []
        super.tearDown()
    }

    // MARK: - Hilfen

    private func launch(delivery: String, reset: Bool = false) {
        app.launchArguments = ["enable-testing", "uitest-claude-apply"] + (reset ? ["uitest-reset-store"] : [])
        app.launchEnvironment = ["UITEST_CLAUDE_DELIVERY": delivery]
        app.launch()
        app.dismissHealthSheetIfAny()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func wait(seconds: TimeInterval) {
        let never = XCTestExpectation(description: "Wartezeit")
        never.isInverted = true
        _ = XCTWaiter().wait(for: [never], timeout: seconds)
    }

    /// Felder des gehaltenen Zustands (`kind`, `label`, `paused`) oder nil, solange keine Live Activity laeuft.
    private func held() -> [String: String]? {
        guard let value = (try? element("liveactivity.held").snapshot())?.value as? String, value != "none" else { return nil }
        var fields: [String: String] = [:]
        for pair in value.split(separator: "|") {
            let parts = pair.split(separator: "=", maxSplits: 1).map(String.init)
            if parts.count == 2 { fields[parts[0]] = parts[1] }
        }
        return fields
    }

    /// Fragt den gehaltenen Zustand ab, bis er die Bedingung erfuellt; liefert den zuletzt gelesenen.
    private func waitForHeld(timeout: TimeInterval, where matches: ([String: String]) -> Bool) -> [String: String]? {
        let end = Date().addingTimeInterval(timeout)
        var last: [String: String]?
        repeat {
            last = held()
            if let last, matches(last) { return last }
            wait(seconds: 0.5)
        } while Date() < end
        return last
    }

    private func startTabata() throws {
        let base = try ChainDelivery(Self.tabata).base()
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(base.json.utf8)) as? [String: Any])
        let name = try XCTUnwrap(((root["items"] as? [[String: Any]])?.first?["name"]) as? String)
        delivered = true
        launch(delivery: base.json)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        app.tabBars.buttons.element(boundBy: 1).tap()
        let start = element("workout.programRow.\(name).start")
        XCTAssertTrue(start.waitForExistence(timeout: 30), "Karte '\(name)' fehlt: Lieferung nicht angenommen")
        for _ in 0..<10 where !start.isHittable { app.swipeUp() }
        start.tap()
        app.handleProgramStartHealthPrompts()
        let roundLabel = element("workout.training.roundLabel")
        app.dismissHealthSheetIfAny(until: roundLabel)
        XCTAssertTrue(roundLabel.waitForExistence(timeout: 60), "Training startet nicht")
    }

    private typealias Json = [String: Any]

    /// Erster Eintrag (`items[0]`) einer Lieferung.
    private func content(_ item: ChainDelivery.Item) throws -> Json {
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(item.json.utf8)) as? Json)
        return try XCTUnwrap((root["items"] as? [Json])?.first, "Lieferung ohne items")
    }

    /// Dauer eines Abschnitts in Sekunden aus der Lieferung: Stille `seconds`, Atem Runden x (Ein + Halten + Aus + Halten).
    private func seconds(of section: Json) -> Int {
        if let silence = section["seconds"] as? Int { return silence }
        let breath = ["inhaleSeconds", "holdInSeconds", "exhaleSeconds", "holdOutSeconds"].reduce(0) { $0 + ((section[$1] as? Int) ?? 0) }
        return ((section["rounds"] as? Int) ?? 1) * breath
    }

    /// Speist die Basis des Paars ein und startet die Meditation ueber `atem.row.<Name>.start` im Reiter Meditation.
    private func startMeditation(_ item: ChainDelivery.Item) throws {
        let name = try XCTUnwrap(try content(item)["name"] as? String, "Lieferung ohne name")
        deliveredItems.append(item)
        launch(delivery: item.json, reset: true)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        app.tabBars.buttons.element(boundBy: 0).tap()
        let start = element("atem.row.\(name).start")
        XCTAssertTrue(start.waitForExistence(timeout: 30), "Zeile '\(name)' fehlt: Lieferung nicht angenommen")
        for _ in 0..<10 where !start.isHittable { app.swipeUp() }
        app.meditationTap(start.frame)
        app.handleProgramStartHealthPrompts()
        let liveStep = element("atem.session.liveStep")
        app.dismissHealthSheetIfAny(until: liveStep)
        XCTAssertTrue(liveStep.waitForExistence(timeout: 30), "Sitzung startet nicht (atem.session.liveStep fehlt)")
    }

    /// Erster gehaltener Zustand der Live Activity (gelesen, sobald einer da ist).
    private func firstHeld() -> [String: String]? {
        XCTAssertTrue(element("liveactivity.held").waitForExistence(timeout: 15), "Pruefelement liveactivity.held fehlt")
        return waitForHeld(timeout: 30) { _ in true }
    }

    /// "Passt" (Spec AC-40): 0 < Wert <= Soll + 2 und Wert >= Soll - 15.
    private func assertFits(_ field: String, in held: [String: String]?, expected: Int, _ what: String) {
        guard let raw = held?[field], let value = Int(raw) else {
            return XCTFail("\(what): Feld \(field) fehlt oder ist keine Zahl im gehaltenen Zustand \(held ?? [:])")
        }
        XCTAssertGreaterThan(value, 0, "\(what): \(field)=\(value) liegt nicht in der Zukunft")
        XCTAssertLessThanOrEqual(value, expected + 2, "\(what): \(field)=\(value) groesser als Soll \(expected) + 2")
        XCTAssertGreaterThanOrEqual(value, expected - 15, "\(what): \(field)=\(value) kleiner als Soll \(expected) - 15")
    }

    // MARK: - Tests

    /// Verhalten (AC-3): Given das gelieferte Programm laeuft, When es startet und danach den Schritt wechselt, Then haelt
    /// ActivityKit zuerst den ersten Arbeitsschritt und danach den naechsten (anderer Name), nicht pausiert.
    func testActivityKitHaeltStartUndSchrittwechsel() throws {
        try startTabata()
        XCTAssertTrue(element("liveactivity.held").waitForExistence(timeout: 15), "Pruefelement liveactivity.held fehlt")

        let first = waitForHeld(timeout: 20) { $0["kind"] == "timed" && ($0["label"] ?? "-") != "-" }
        XCTAssertEqual(first?["kind"], "timed", "ActivityKit haelt nach dem Start keinen Arbeitsschritt: \(first ?? [:])")
        XCTAssertEqual(first?["paused"], "0", "ActivityKit haelt nach dem Start einen pausierten Zustand")
        let firstLabel = try XCTUnwrap(first?["label"])

        let next = waitForHeld(timeout: 60) { $0["kind"] == "timed" && ($0["label"] ?? "-") != "-" && $0["label"] != firstLabel }
        XCTAssertEqual(next?["kind"], "timed", "ActivityKit haelt nach dem Schrittwechsel keinen Arbeitsschritt: \(next ?? [:])")
        XCTAssertNotEqual(next?["label"], firstLabel, "ActivityKit haelt nach dem Schrittwechsel noch den ersten Schritt")
    }

    /// Verhalten (Runde 6, AC-2): Given die Lieferung `zusatz-s4-stille-kurz` (Basis), When sie im Reiter Meditation startet,
    /// Then haelt ActivityKit einen Zustand, dessen `end` zur Summe der gelieferten Abschnittsdauern und dessen `phaseEnd` zur
    /// Dauer des ersten Abschnitts passt, beide in der Zukunft.
    func testMeditationHaeltEndeUndAbschnittsende() throws {
        let item = try ChainDelivery(Self.stilleKurz).base()
        let sections = try XCTUnwrap(try content(item)["sections"] as? [Json], "Lieferung ohne sections")
        let total = sections.reduce(0) { $0 + seconds(of: $1) }
        let first = seconds(of: try XCTUnwrap(sections.first))
        XCTAssertGreaterThan(total, first, "Paar: Gesamtdauer muss ueber dem ersten Abschnitt liegen")

        try startMeditation(item)
        let held = firstHeld()
        XCTAssertNotNil(held, "ActivityKit haelt nach dem Start keinen Zustand")
        assertFits("end", in: held, expected: total, "Meditation, Ende der Sitzung")
        assertFits("phaseEnd", in: held, expected: first, "Meditation, Ende des ersten Abschnitts")
    }

    /// Verhalten (Runde 6, AC-3): Given die Lieferung `s2-wim-hof-runden` (Basis), When sie startet, Then haelt ActivityKit einen
    /// Zustand, dessen `phaseEnd` zur Dauer des ersten Abschnitts (Runden x Atemzeiten aus der Lieferung) passt und dessen `end`
    /// in der Zukunft liegt.
    func testAtemHaeltAbschnittsende() throws {
        let item = try ChainDelivery(Self.wimHof).base()
        let sections = try XCTUnwrap(try content(item)["sections"] as? [Json], "Lieferung ohne sections")
        let first = seconds(of: try XCTUnwrap(sections.first))
        XCTAssertGreaterThan(first, 0, "Paar: erster Abschnitt ohne Dauer")

        try startMeditation(item)
        let held = firstHeld()
        XCTAssertNotNil(held, "ActivityKit haelt nach dem Start keinen Zustand")
        assertFits("phaseEnd", in: held, expected: first, "Atem, Ende des ersten Abschnitts")
        let end = held?["end"].flatMap { Int($0) }
        XCTAssertNotNil(end, "Atem: Feld end fehlt im gehaltenen Zustand \(held ?? [:])")
        XCTAssertGreaterThan(end ?? 0, 0, "Atem: end liegt nicht in der Zukunft")
    }
}
