//
//  KetteUITestCase.swift
//  LeanHealthTimerUITests
//
//  TDD RED #233 (S12 Schnitt 1, Epic #160): gemeinsame Helfer der drei Ketten-Klassen
//  (KetteKarteUITests, KetteStufenplanUITests, KetteZielStufeUITests). Reines Test-Geruest, keine Tests.
//  Spec: DOCS/specs/features/feature-233-wirkung-gewohnheiten.md.
//
//  Alle Lieferungen kommen ueber `ChainDelivery` aus den Paar-Dateien unter Contracts/deliveries/vertrag/ und werden per
//  `uitest-claude-apply` eingespeist. Geprueft wird nur ueber Kennungen, `accessibilityValue` und Existenz (CI laeuft englisch).
//  Jeder Test hat eigenen Speicher (`uitest-disk-store` + `uitest-reset-store`); Neustart- und Zweitlauf-Faelle starten den
//  zweiten Lauf ohne `uitest-reset-store`. Tab-Knoepfe haben keine Kennung: positionsbasiert (2 = Tracker, 3 = Kalender).
//

import XCTest

/// Sitzung fuer `uitest-seed-session`.
struct KetteSeed {
    let kind: String     // meditation | workout
    let minutes: String  // "2" oder kommagetrennt "4,5"
}

class KetteUITestCase: XCTestCase {
    var app: XCUIApplication!
    /// Health wurde in diesem Test schon frisch zurueckgesetzt und erlaubt (Muster wie ChallengeQuelleUITests).
    var healthGrantedInThisTest = false

    let cardPrefix = "challengeCard_"
    let dayLabelId = "challengeDayLabel"
    let doneStateId = "challengeDoneState"
    let completeButtonId = "challengeCompleteButton"
    let checkinScalePrefix = "checkinScale_"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        // Wegwerf-Speicher leeren, damit keine Karte in spaetere Tests (anderer Klassen mit uitest-disk-store) ragt.
        if app.state != .notRunning { app.terminate() }
        launch(delivery: nil, seed: nil, reset: true)
        _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
        app.terminate()
        if healthGrantedInThisTest {
            app.resetAuthorizationStatus(for: .health)
            healthGrantedInThisTest = false
        }
        super.tearDown()
    }

    // MARK: - Datum

    /// Tag als `yyyy-MM-dd` in Ortszeit, `offset` Tage ab heute.
    static func dayString(offset: Int) -> String {
        let cal = Calendar.current
        let d = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: Date()))!
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    // MARK: - Lieferung lesen

    /// Der erste Eintrag der eingespeisten Lieferung (`items[0]`), aus dem JSON-Text der Lieferung.
    func itemDict(_ d: ChainDelivery.Item) -> [String: Any] {
        guard let data = d.json.data(using: .utf8),
              let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let items = root["items"] as? [[String: Any]], let first = items.first else {
            XCTFail("Lieferung nicht lesbar: \(d.itemId)")
            return [:]
        }
        return first
    }

    /// Karten-Tracker (`tracker_create` mit `answer`) tragen `card-` vor der itemId, Challenges nicht.
    func cardId(_ d: ChainDelivery.Item) -> String {
        let kind = itemDict(d)["kind"] as? String
        return cardPrefix + (kind == "tracker" ? "card-" : "") + d.itemId
    }

    // MARK: - Start und Navigation

    func launch(delivery: ChainDelivery.Item?, seed: KetteSeed?, reset: Bool) {
        app.launchArguments = ["enable-testing", "uitest-disk-store"]
        app.launchEnvironment = [:]
        if reset { app.launchArguments.append("uitest-reset-store") }
        if let delivery {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery.json
        }
        if let seed {
            app.launchArguments.append("uitest-seed-session")
            app.launchEnvironment["UITEST_SEED_KIND"] = seed.kind
            app.launchEnvironment["UITEST_SEED_MINUTES"] = seed.minutes
            app.launchEnvironment["UITEST_SEED_RESET"] = "1" // alte eigene Sitzungen von heute vorher loeschen
        }
        app.launch()
    }

    func handleHealth(allow: Bool, required: Bool = false) {
        if allow {
            let allowed = app.allowAllHealthSheets(timeout: 30)
            if required { XCTAssertTrue(allowed, "Health-Blatt nicht erlaubt (Freigabe frisch zurueckgesetzt, Blatt erwartet)") }
        } else {
            app.dismissHealthSheetIfAny()
        }
    }

    func openTab(_ index: Int, allowHealth: Bool = false, requireSheet: Bool = false) {
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste fehlt")
        handleHealth(allow: allowHealth, required: requireSheet)
        XCTAssertEqual(app.tabBars.buttons.count, 4, "Erwartet 4 Tabs")
        app.tabBars.buttons.element(boundBy: index).tap()
    }

    /// Startet die App (optional mit Lieferung und Sitzung) und oeffnet den Tracker-Reiter ("Heute"). Mit Seed wird die
    /// Health-Freigabe vor dem ersten Seed-Start einmal frisch zurueckgesetzt (zwei Blaetter gleichzeitig zeigt der
    /// Simulator nicht an: erst ein Start ohne Seed fuer das Start-Blatt, dann der Seed-Start).
    func start(_ delivery: ChainDelivery.Item?, seed: KetteSeed? = nil, reset: Bool = true) {
        let fresh = seed != nil && !healthGrantedInThisTest
        if fresh {
            if app.state != .notRunning { app.terminate() }
            app.resetAuthorizationStatus(for: .health)
            healthGrantedInThisTest = true
            app.launchArguments = ["enable-testing"]
            app.launchEnvironment = [:]
            app.launch()
            XCTAssertTrue(app.allowAllHealthSheets(timeout: 30, quiet: 3), "Start-Blatt (Minuten der Achtsamkeit) nicht erlaubt")
            app.terminate()
        }
        launch(delivery: delivery, seed: seed, reset: reset)
        openTab(2, allowHealth: seed != nil, requireSheet: fresh)
    }

    /// Neustart ohne Lieferung und ohne Reset: derselbe Speicher.
    func restart() {
        app.terminate()
        launch(delivery: nil, seed: nil, reset: false)
        openTab(2)
    }

    /// Hintergrund und zurueck: loest das Neuladen der Quellen aus.
    func backgroundAndReturn() {
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 20), "Tab-Leiste nach Rueckkehr fehlt")
    }

    // MARK: - Elemente

    func el(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    func card(_ d: ChainDelivery.Item) -> XCUIElement { el(cardId(d)) }

    func inCard(_ d: ChainDelivery.Item, _ id: String) -> XCUIElement {
        card(d).descendants(matching: .any)[id].firstMatch
    }

    func allCards() -> XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", cardPrefix))
    }

    @discardableResult
    func waitForCard(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let c = card(d)
        XCTAssertTrue(c.waitForExistence(timeout: 20), "Karte \(cardId(d)) fehlt (Lieferung angenommen?)", file: file, line: line)
        return c
    }

    func waitUntilGone(_ element: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    /// Wert von `challengeDayLabel` (`accessibilityValue`, E-Kennungswerte der Spec), nie der deutsche Text.
    func dayLabelValue(_ d: ChainDelivery.Item) -> String {
        let label = inCard(d, dayLabelId)
        XCTAssertTrue(label.waitForExistence(timeout: 10), "\(dayLabelId) fehlt in \(cardId(d))")
        return label.value as? String ?? ""
    }

    /// Wartet, bis `challengeDayLabel` den Wert `expected` traegt (Anzeige laedt asynchron), und prueft ihn dann.
    func assertDayLabel(_ d: ChainDelivery.Item, _ expected: String, file: StaticString = #filePath, line: UInt = #line) {
        waitForCard(d, file: file, line: line)
        let label = inCard(d, dayLabelId)
        _ = label.waitForExistence(timeout: 10)
        let match = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", expected), object: label)
        _ = XCTWaiter().wait(for: [match], timeout: 5)
        XCTAssertEqual(label.value as? String, expected, "Wert von \(dayLabelId)", file: file, line: line)
    }

    /// Nach der Ruecknahme bleibt nichts geplant: keine Karte, keine Kopfzeile, kein Impuls, keine Ziel-Zeile unter Heute.
    func assertNothingPlanned(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(waitUntilGone(card(d), timeout: 20), "Karte \(cardId(d)) muss nach der Ruecknahme weg sein", file: file, line: line)
        XCTAssertEqual(allCards().count, 0, "Nach der Ruecknahme darf keine Karte unter Heute stehen", file: file, line: line)
        for id in [dayLabelId, "challengeImpulseText", "challengeQuestionText", "challengeMoment", doneStateId, completeButtonId] {
            XCTAssertFalse(el(id).exists, "\(id) darf nach der Ruecknahme nicht mehr stehen", file: file, line: line)
        }
        let goalLines = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'challengeGoalLine_'"))
        XCTAssertEqual(goalLines.count, 0, "Ziel-Zeile darf nach der Ruecknahme nicht mehr stehen", file: file, line: line)
    }
}
