//
//  MeditationSatzVonClaudeUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #396: Claude setzt den Satz fuer die freie Meditation (PO-Wahl Variante A aus #394).
//  Lieferprobe zuerst: Die Lieferungen kommen ueber `uitest-claude-apply` mit `UITEST_CLAUDE_DELIVERY`, Inhalt unveraendert
//  aus dem Paar `Contracts/deliveries/vertrag/zusatz-s5-satz-gelassenheit.json` (`ChainDelivery`, neue `deliveryId` je Lauf).
//  Saetze werden aus der Beispieldatei gelesen, nie als Literal geprueft.
//  Kein `-introText`-Startargument: es ueberdeckt den gespeicherten Satz und damit genau die Wirkung der Lieferung.
//  Aufruf: ./Scripts/run-uitests.sh MeditationSatzVonClaudeUITests/<Methode>
//

import XCTest

final class MeditationSatzVonClaudeUITests: XCTestCase {
    var app: XCUIApplication!
    private static let pair = "zusatz-s5-satz-gelassenheit.json"
    private let ownSentence = "Mein eigener Satz."

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDownWithError() throws {
        if let app, app.state != .notRunning {
            let end = app.buttons[UITestCatalog.text("End")].firstMatch
            if end.exists { end.tap() }
        }
        app = nil
    }

    // MARK: - Hilfen

    /// `reset`: leert vorher die Ablage (sonst bliebe ein Satz aus einem frueheren Lauf mit gleicher Revision stehen).
    private func launch(delivery: String? = nil, reset: Bool = false) {
        if app.state != .notRunning { app.terminate() }
        app.launchArguments = ["enable-testing"] + (reset ? ["uitest-reset-store"] : [])
            + (delivery == nil ? [] : ["uitest-claude-apply"])
        app.launchEnvironment = delivery.map { ["UITEST_CLAUDE_DELIVERY": $0] } ?? [:]
        app.launch()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func text(of el: XCUIElement) -> String { "\(el.label) \(el.value as? String ?? "")" }

    private func openMeditationTab() {
        app.dismissStartHealthSheetIfAny()
        let tab = app.tabButton(0)
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "Tab Meditation fehlt")
        tab.tap()
    }

    /// Wartet, bis das Satzfeld `expected` zeigt; gibt die letzte Anzeige zurueck.
    private func fieldShows(_ expected: String, timeout: TimeInterval = 10) -> (Bool, String) {
        let el = element("meditation.introText")
        guard el.waitForExistence(timeout: 10) else { return (false, "Feld fehlt") }
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline, !text(of: el).contains(expected) { _ = el.waitForExistence(timeout: 0.3) }
        return (text(of: el).contains(expected), text(of: el))
    }

    /// Henning tippt einen eigenen Satz ein (ersetzt, was dort steht).
    private func typeOwnSentence() {
        let el = element("meditation.introText")
        XCTAssertTrue(el.waitForExistence(timeout: 10), "meditation.introText fehlt")
        el.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "Tastatur erscheint nicht")
        app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 310))
        app.typeText(ownSentence)
        let done = app.buttons[UITestCatalog.text("Done")].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 5), "Tastaturknopf Fertig fehlt")
        done.tap()
        let (ok, shown) = fieldShows(ownSentence)
        XCTAssertTrue(ok, "Eigener Satz nicht gespeichert: '\(shown)'")
    }

    private func sentence(of item: ChainDelivery.Item) throws -> String {
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(item.json.utf8)) as? [String: Any])
        let items = try XCTUnwrap(root["items"] as? [[String: Any]])
        return try XCTUnwrap(items.first?["text"] as? String, "Lieferung ohne text")
    }

    // MARK: - Lieferprobe

    /// Verhalten: Ein von Claude gelieferter, neuer Satz steht im Meditations-Tab und beim Start ueber dem Ring.
    func testGelieferterSatzStehtUeberDemRing() throws {
        let base = try ChainDelivery(Self.pair).base()
        let expected = try sentence(of: base)
        launch(delivery: base.json, reset: true)
        openMeditationTab()
        let (ok, shown) = fieldShows(expected)
        XCTAssertTrue(ok, "Gelieferter Satz fehlt im Meditations-Tab: '\(shown)'")
        XCTAssertTrue(app.startOpenMeditation(), "Meditation startet nicht")
        let run = element("meditation.runIntro")
        XCTAssertTrue(run.waitForExistence(timeout: 5), "meditation.runIntro fehlt")
        XCTAssertTrue(text(of: run).contains(expected), "Satz ueber dem Ring fehlt: '\(text(of: run))'")
    }

    /// Verhalten: Basis und Variante (`text-anders`) zeigen je ihren eigenen Satz.
    func testVarianteZeigtAnderenSatz() throws {
        let chain = try ChainDelivery(Self.pair)
        for item in [try chain.base(), try chain.variant("text-anders")] {
            let expected = try sentence(of: item)
            launch(delivery: item.json, reset: true)
            openMeditationTab()
            let (ok, shown) = fieldShows(expected)
            XCTAssertTrue(ok, "Satz '\(expected)' fehlt: '\(shown)'")
        }
    }

    /// Verhalten: Die Ruecknahme stellt Hennings eigenen Satz von vorher wieder her.
    func testRuecknahmeStelltEigenenSatzWiederHer() throws {
        let chain = try ChainDelivery(Self.pair)
        launch(reset: true)
        openMeditationTab()
        typeOwnSentence()
        let base = try chain.base()
        launch(delivery: base.json)
        openMeditationTab()
        let (delivered, shown) = fieldShows(try sentence(of: base))
        XCTAssertTrue(delivered, "Gelieferter Satz fehlt: '\(shown)'")
        launch(delivery: try chain.withdraw().json)
        openMeditationTab()
        let (restored, after) = fieldShows(ownSentence)
        XCTAssertTrue(restored, "Eigener Satz nach der Ruecknahme nicht zurueck: '\(after)'")
    }
}
