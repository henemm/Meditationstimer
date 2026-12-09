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
//  Ablauf: Lieferung "Tabata klassisch" aus dem Paar (zwei Arbeitsschritte mit verschiedenen Uebungen, dazwischen
//  Erholung). Nach dem Start haelt ActivityKit einen Arbeitsschritt (`kind=timed`, Name nicht leer); nach dem
//  Schrittwechsel haelt es den naechsten Arbeitsschritt mit anderem Namen. Kein fester Text (D9), keine erzwungene Sprache.
//

import XCTest

final class LiveActivityHeldUITests: XCTestCase {
    var app: XCUIApplication!
    private static let tabata = "zusatz-s1-tabata-klassisch.json"
    private var delivered = false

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
        super.tearDown()
    }

    // MARK: - Hilfen

    private func launch(delivery: String) {
        app.launchArguments = ["enable-testing", "uitest-claude-apply"]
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
}
