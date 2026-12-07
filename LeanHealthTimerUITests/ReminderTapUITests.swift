//
//  ReminderTapUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #61 Runde 61-2: Erinnerung antippen, Ziel zeigen (Tab, Scroll, blauer Rahmen).
//  Spec: docs/specs/features/feature-61-2-erinnerung-antippen.md (AC-8 bis AC-15).
//  Aufruf: ./Scripts/run-uitests.sh ReminderTapUITests/<Methode>
//
//  #238 (S10b, Spec DOCS/specs/features/feature-238-s10b-erinnerung.md, AC-4 und AC-8): Lieferungen nur noch aus den
//  Paaren `Contracts/deliveries/vertrag/reminder-wirkung-ziel-meditation.json` (Zazen 25), `-ziel-workout.json`
//  (Kraft zu Hause) und `-ziel-karte.json` (Schlaf-Check), Feld `delivery`; Ruecknahmen nehmen den Umschlag aus dem Paar.
//  Keine erzwungene Sprache; Suche ueber Kennungen. Wo die App keine Kennung hat (Countdown-Text, Abbrechen), stehen
//  beide Sprachen. Der Mitteilungstipp wird ueber `uitest-reminder-tap` simuliert: `UITEST_REMINDER_TARGET` (JSON wie
//  userInfo["target"]), optional `UITEST_REMINDER_DELAY` (Sekunden, Warmstart). Rahmen: `reminder.highlight.<rowId>`.
//

import XCTest

final class ReminderTapUITests: XCTestCase {
    var app: XCUIApplication!
    private var withdrawIds: [String] = []

    private let meditationPair = "vertrag/reminder-wirkung-ziel-meditation.json"
    private let workoutPair = "vertrag/reminder-wirkung-ziel-workout.json"
    private let cardPair = "vertrag/reminder-wirkung-ziel-karte.json"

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

    // MARK: - Lieferungen aus den Paaren

    private typealias Json = [String: Any]

    private func json(_ object: Any) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: object), as: UTF8.self)
    }

    private func file(_ relativePath: String, file: StaticString = #filePath) throws -> Json {
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries").standardized.appendingPathComponent(relativePath)
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: try Data(contentsOf: url)) as? Json)
        return try XCTUnwrap(root["delivery"] as? Json, "\(relativePath): delivery fehlt")
    }

    /// Der Inhalt (nicht die Erinnerung) des Paars: Kennung und Name.
    private struct Content { let itemId: String; let name: String }

    private func content(_ path: String) throws -> Content {
        let items = (try file(path)["items"] as? [Json]) ?? []
        let c = try XCTUnwrap(items.first { $0["kind"] as? String != "reminder" }, "\(path): kein Inhalt")
        return Content(itemId: try XCTUnwrap(c["itemId"] as? String), name: try XCTUnwrap(c["name"] as? String))
    }

    /// Die `delivery` des Paars mit frischer deliveryId; alle Kennungen kommen in die Ruecknahme.
    private func delivery(_ path: String) throws -> String {
        var d = try file(path)
        d["deliveryId"] = UUID().uuidString.lowercased()
        for item in (d["items"] as? [Json]) ?? [] {
            if let id = item["itemId"] as? String, !withdrawIds.contains(id) { withdrawIds.append(id) }
        }
        return json(d)
    }

    /// Ruecknahme; Umschlag (Fassung, Quelle) aus dem Paar, kein handgeschriebenes Format.
    private func withdrawalString(_ ids: [String]) -> String {
        var d = (try? file(meditationPair)) ?? [:]
        d["deliveryId"] = UUID().uuidString.lowercased()
        d["why"] = "UI-Test Ruecknahme"
        d["items"] = ids.map { ["kind": "withdrawal", "itemId": $0] }
        return json(d)
    }

    /// Liefert ein Paar vorab (eigener Start), damit beim naechsten Start mehrere Inhalte vorhanden sind.
    private func predeliver(_ path: String, diskStore: Bool = false) throws {
        if app.state != .notRunning { app.terminate() }
        launch(delivery: try delivery(path), diskStore: diskStore)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        app.terminate()
    }

    private func targetJSON(_ type: String, id: String? = nil) -> String {
        var object: [String: Any] = ["type": type]
        if let id { object["id"] = id }
        return json(object)
    }

    // MARK: - Start und Hilfen

    /// Zeitpunkt direkt vor dem App-Start; der simulierte Tipp kommt `delay` Sekunden danach an.
    /// Fruehestmoegliche Ankunft des verzoegerten Tipps rechnet ab `launchStartedAt` (vor `app.launch()`),
    /// spaeteste ab `launchedAt` (nach `app.launch()`): die App startet ihre Wartezeit erst mit der Oberflaeche.
    private var launchStartedAt = Date()
    private var launchedAt = Date()
    private var reminderDelay = 0

    private func secondsUntilTapArrival(extra: TimeInterval = 0) -> TimeInterval {
        max(1, launchedAt.addingTimeInterval(TimeInterval(reminderDelay) + extra).timeIntervalSinceNow)
    }

    private func launch(delivery: String? = nil, target: String? = nil, delay: Int = 0, countdown: Int? = nil,
                        diskStore: Bool = false, resetStore: Bool = false) {
        app.launchArguments = ["enable-testing"]
        if diskStore { app.launchArguments.append("uitest-disk-store") }
        if resetStore { app.launchArguments.append("uitest-reset-store") }
        if let countdown { app.launchArguments += ["-countdownBeforeStart", "<integer>\(countdown)</integer>"] }
        app.launchEnvironment = [:]
        if let delivery {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery
        }
        if let target {
            app.launchArguments.append("uitest-reminder-tap")
            app.launchEnvironment["UITEST_REMINDER_TARGET"] = target
            if delay > 0 { app.launchEnvironment["UITEST_REMINDER_DELAY"] = String(delay) }
        }
        reminderDelay = target != nil ? delay : 0
        launchStartedAt = Date()
        app.launch()
        launchedAt = Date()
        dismissSystemAlertsIfAny()
    }

    private func dismissSystemAlertsIfAny() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let hosts: [XCUIApplication] = [app!, XCUIApplication(bundleIdentifier: "com.apple.HealthPrivacyService"), springboard]
        let labels = ["OK", "Nicht erlauben", "Don’t Allow", "Don't Allow"]
        for _ in 0..<6 {
            var handled = false
            for host in hosts {
                for label in labels {
                    let b = host.buttons[label]
                    if b.waitForExistence(timeout: host === app ? 1 : 0.5), b.isHittable {
                        b.tap()
                        handled = true
                        break
                    }
                }
                if handled { break }
            }
            if !handled { return }
        }
    }

    /// Tabs haben keine Kennung: positionsbasiert (0 Meditation, 1 Workout, 2 Tracker, 3 Erfolge).
    private func openTab(_ index: Int) {
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        XCTAssertEqual(app.tabBars.buttons.count, 4, "Erwartet 4 Tabs")
        app.tabBars.buttons.element(boundBy: index).tap()
    }

    private func selectedTab() -> Int? {
        let buttons = app.tabBars.buttons
        for i in 0..<buttons.count where buttons.element(boundBy: i).isSelected { return i }
        return nil
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func anyHighlight() -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'reminder.highlight.'")).firstMatch
    }

    private func waitUntil(_ timeout: TimeInterval = 20, _ predicate: String, _ el: XCUIElement) -> Bool {
        let exp = XCTNSPredicateExpectation(predicate: NSPredicate(format: predicate), object: el)
        return XCTWaiter().wait(for: [exp], timeout: timeout) == .completed
    }

    private func waitUntilGone(_ el: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        waitUntil(timeout, "exists == false", el)
    }

    private func assertSelectedTab(_ index: Int, _ what: String, timeout: TimeInterval = 20) {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline, selectedTab() != index { _ = app.tabBars.firstMatch.waitForExistence(timeout: 0.5) }
        XCTAssertEqual(selectedTab(), index, what)
    }

    /// Countdown-Text ohne Kennung: beide Sprachen.
    private var countdownText: XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label IN %@", ["Get ready...", "Bereit machen..."])).firstMatch
    }

    /// Nichts laeuft: kein Countdown, Tab-Leiste da.
    private func assertNothingRuns() {
        XCTAssertTrue(app.tabBars.firstMatch.exists, "Tab-Leiste fehlt: ein Lauf-Bildschirm waere offen")
        XCTAssertFalse(countdownText.exists, "Ein Programm laeuft, obwohl nur bereitgestellt werden sollte")
    }

    /// Zeile mit Rahmen: Rahmen existiert und die Zeile ist ohne eigenes Scrollen antippbar.
    private func assertHighlighted(_ rowId: String, rowElement: XCUIElement, _ what: String) {
        let frame = element("reminder.highlight.\(rowId)")
        XCTAssertTrue(frame.waitForExistence(timeout: 20), "Rahmen fuer \(what) fehlt (reminder.highlight.\(rowId))")
        XCTAssertTrue(waitUntil(10, "isHittable == true", rowElement), "\(what): Zeile nicht ins Bild gescrollt")
    }

    // MARK: - AC-8

    /// Verhalten: Die App laeuft im Tab Meditation, ein Mitteilungstipp mit Programm-Ziel trifft ein: Tab Workout,
    /// Zeile ins Bild gescrollt, blauer Rahmen, nichts gestartet.
    func testProgrammZielWarmstart() throws {
        let program = try content(workoutPair)
        launch(delivery: try delivery(workoutPair), target: targetJSON("workout", id: program.itemId), delay: 45)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        XCTAssertLessThan(secondsUntilTapArrival(), 40, "Testaufbau: Vorher-Pruefung kommt zu spaet, Tipp schon da")
        assertSelectedTab(0, "Vor dem Tipp steht der Tab Meditation")
        assertSelectedTab(1, "Nach dem Tipp muss Tab Workout gewaehlt sein", timeout: secondsUntilTapArrival(extra: 30))
        assertHighlighted(program.itemId, rowElement: element("workout.programRow.\(program.name).start"), "Programm")
        assertNothingRuns()
    }

    // MARK: - AC-9

    /// Verhalten: Kaltstart (Tipp kommt vor der Oberflaeche) mit Atemuebungs-Ziel: Tab Meditation, Zeile sichtbar, Rahmen.
    func testAtemuebungsZielKaltstart() throws {
        let breath = try content(meditationPair)
        launch(delivery: try delivery(meditationPair), target: targetJSON("breath", id: breath.itemId))
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        assertSelectedTab(0, "Tab Meditation erwartet")
        assertHighlighted(breath.itemId, rowElement: element("atem.row.\(breath.name).info"), "Meditation")
        assertNothingRuns()
    }

    /// Verhalten (#238, Paar ziel-karte): Kaltstart mit Karten-Ziel: Tab "Heute", die Karte ist gerahmt.
    func testKartenZielKaltstart() throws {
        let card = try content(cardPair)
        launch(delivery: try delivery(cardPair), target: targetJSON("card", id: card.itemId), diskStore: true, resetStore: true)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        assertSelectedTab(2, "Tab Heute erwartet")
        assertHighlighted("card-\(card.itemId)", rowElement: element("challengeCard_card-\(card.itemId)"), "Karte")
        assertNothingRuns()
    }

    // MARK: - AC-10

    /// Verhalten: Ziele ohne Zeile oeffnen nur den Tab und zeigen keinen Rahmen (drei Faelle, je eigener Start).
    func testNurTabOhneRahmen() throws {
        let cases: [(target: String, tab: Int)] = [
            (targetJSON("meditation"), 0), (targetJSON("noalc"), 2), (targetJSON("workout"), 1),
        ]
        for (index, c) in cases.enumerated() {
            if app.state != .notRunning { app.terminate() }
            if index == 0 {
                launch(target: targetJSON("noalc"), delay: 0)
                XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
                assertSelectedTab(2, "noalc oeffnet den Tab Tracker")
                XCTAssertFalse(anyHighlight().exists, "noalc darf keinen Rahmen zeigen")
                app.terminate()
            }
            launch(target: c.target, delay: 0)
            XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
            assertSelectedTab(c.tab, "Falscher Tab fuer \(c.target)")
            XCTAssertFalse(anyHighlight().waitForExistence(timeout: 3), "Kein Rahmen erwartet fuer \(c.target)")
            assertNothingRuns()
        }
    }

    // MARK: - AC-11

    /// Verhalten: Ein unbekanntes oder zurueckgenommenes Ziel oeffnet nur den richtigen Tab, ohne Rahmen und ohne Absturz.
    func testUnbekanntesZielNurTab() throws {
        let program = try content(workoutPair)
        let suffix = String(UUID().uuidString.prefix(6)).lowercased()
        launch(delivery: try delivery(workoutPair), target: targetJSON("workout", id: "claude.uitest-rt-gibtesnicht-\(suffix)"),
               diskStore: true, resetStore: true)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        // Aufbau-Check: Das Programm ist wirklich geliefert (Voraussetzung fuer den Ruecknahme-Teil unten).
        XCTAssertTrue(element("workout.programRow.\(program.name).start").waitForExistence(timeout: 15),
                      "Aufbau falsch: Programm wurde nicht geliefert")
        assertSelectedTab(1, "Unbekanntes Programm oeffnet trotzdem Workout")
        XCTAssertFalse(anyHighlight().waitForExistence(timeout: 3), "Kein Rahmen fuer unbekanntes Programm")
        XCTAssertEqual(app.state, .runningForeground, "App ist abgestuerzt")
        app.terminate()

        launch(target: targetJSON("breath", id: "claude.uitest-rt-gibtesnicht-\(suffix)"))
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        assertSelectedTab(0, "Unbekannte Atemuebung oeffnet trotzdem Meditation")
        XCTAssertFalse(anyHighlight().waitForExistence(timeout: 3), "Kein Rahmen fuer unbekannte Atemuebung")
        XCTAssertEqual(app.state, .runningForeground, "App ist abgestuerzt")
        app.terminate()

        // Programm nach der Lieferung per Ruecknahme entfernt, Erinnerung verweist noch darauf.
        launch(delivery: withdrawalString([program.itemId]), target: targetJSON("workout", id: program.itemId), diskStore: true)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        assertSelectedTab(1, "Zurueckgenommenes Programm oeffnet trotzdem Workout")
        XCTAssertFalse(element("workout.programRow.\(program.name).start").exists, "Programm ist nicht zurueckgenommen")
        XCTAssertFalse(anyHighlight().waitForExistence(timeout: 3), "Kein Rahmen fuer zurueckgenommenes Programm")
        XCTAssertEqual(app.state, .runningForeground, "App ist abgestuerzt")
    }

    // MARK: - AC-12

    /// Verhalten: Der Rahmen bleibt stehen, auch nach 5 Sekunden ohne Tipp, und faengt keine Tipps ab
    /// (der Start-Knopf darunter bleibt antippbar).
    func testRahmenBleibtStehen() throws {
        let program = try content(workoutPair)
        launch(delivery: try delivery(workoutPair), target: targetJSON("workout", id: program.itemId), delay: 8)
        assertSelectedTab(1, "Tab Workout erwartet", timeout: 40)
        assertHighlighted(program.itemId, rowElement: element("workout.programRow.\(program.name).start"), "Programm")
        let frame = element("reminder.highlight.\(program.itemId)")
        XCTAssertFalse(frame.waitForNonExistence(timeout: 5), "Rahmen verschwindet von selbst, er soll stehen bleiben")
        XCTAssertTrue(frame.exists)
        XCTAssertTrue(element("workout.programRow.\(program.name).start").isHittable, "Start-Knopf unter dem Rahmen nicht antippbar")
    }

    // MARK: - AC-13

    /// Verhalten: Der Rahmen verschwindet beim naechsten Tipp irgendwo und beim Tabwechsel; ein neuer Tipp-Eingang
    /// rahmt nur die neu gemeinte Zeile.
    func testRahmenVerschwindetBeimNaechstenTipp() throws {
        let program = try content(workoutPair)
        let breath = try content(meditationPair)
        try predeliver(meditationPair)
        launch(delivery: try delivery(workoutPair), target: targetJSON("workout", id: program.itemId), delay: 8)
        assertSelectedTab(1, "Tab Workout erwartet", timeout: 40)
        assertHighlighted(program.itemId, rowElement: element("workout.programRow.\(program.name).start"), "Programm")

        // Tipp auf eine leere Stelle (Kopfbereich der Liste)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap()
        XCTAssertTrue(waitUntilGone(anyHighlight()), "Rahmen bleibt nach Tipp stehen")

        // Neuer Tipp-Eingang meint eine andere Zeile (Meditation): nur diese traegt den Rahmen.
        app.terminate()
        launch(target: targetJSON("breath", id: breath.itemId))
        assertSelectedTab(0, "Tab Meditation erwartet", timeout: 30)
        assertHighlighted(breath.itemId, rowElement: element("atem.row.\(breath.name).info"), "Meditation")
        XCTAssertFalse(element("reminder.highlight.\(program.itemId)").exists, "Vorige Hervorhebung steht noch")

        // Tabwechsel per Tab-Leiste beendet den Rahmen.
        app.tabBars.buttons.element(boundBy: 1).tap()
        XCTAssertTrue(waitUntilGone(anyHighlight()), "Rahmen bleibt nach Tabwechsel stehen")
        app.tabBars.buttons.element(boundBy: 0).tap()
        XCTAssertFalse(anyHighlight().waitForExistence(timeout: 2), "Rahmen kehrt nach Tabwechsel zurueck")
    }

    // MARK: - AC-14

    /// Verhalten: Laeuft gerade ein Programm (Countdown), bewirkt der Mitteilungstipp nichts: Lauf-Bildschirm bleibt,
    /// kein Tabwechsel, kein Rahmen, und auch nach dem Beenden kein Rahmen.
    func testLaufendeEinheitWirdNichtUnterbrochen() throws {
        let program = try content(workoutPair)
        let breath = try content(meditationPair)
        try predeliver(meditationPair)
        launch(delivery: try delivery(workoutPair), target: targetJSON("breath", id: breath.itemId), delay: 150, countdown: 300)
        openTab(1)
        let start = element("workout.programRow.\(program.name).start")
        XCTAssertTrue(start.waitForExistence(timeout: 30), "Start-Knopf des gelieferten Programms fehlt")
        for _ in 0..<10 where !start.isHittable { app.swipeUp() }
        let countdown = countdownText
        // Ein Tipp waehrend die Liste noch nachrollt, geht ins Leere: bis zu drei Versuche.
        for _ in 0..<3 where !countdown.exists {
            _ = waitUntil(5, "isHittable == true", start)
            start.tap()
            app.handleProgramStartHealthPrompts()
            _ = countdown.waitForExistence(timeout: 8)
        }
        XCTAssertTrue(countdown.exists, "Programm laeuft nicht")
        // Der Tipp muss waehrend des laufenden Countdowns ankommen, sonst waere der Test aussagelos.
        XCTAssertGreaterThan(launchStartedAt.addingTimeInterval(TimeInterval(reminderDelay)).timeIntervalSinceNow, 0,
                             "Testaufbau: Tipp kam schon vor dem Programmstart an")

        // Warten, bis der verzoegerte Tipp eingetroffen sein muss (Ankunft plus 10 s).
        XCTAssertFalse(anyHighlight().waitForExistence(timeout: secondsUntilTapArrival(extra: 10)), "Waehrend des Laufs darf kein Rahmen erscheinen")
        XCTAssertTrue(countdown.exists, "Lauf-Bildschirm wurde unterbrochen")
        XCTAssertEqual(app.state, .runningForeground)

        let cancel = app.buttons.matching(NSPredicate(format: "label IN %@", ["Cancel", "Abbrechen"])).firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: 5), "Abbrechen im Countdown fehlt")
        cancel.tap()
        XCTAssertTrue(start.waitForExistence(timeout: 10), "Liste nach Abbruch nicht da")
        XCTAssertFalse(anyHighlight().waitForExistence(timeout: 3), "Verworfenes Ziel darf nach dem Lauf nicht auftauchen")
        XCTAssertEqual(selectedTab(), 1, "Kein Tabwechsel durch den verworfenen Tipp")
    }

    // MARK: - AC-15

    /// Verhalten: Eine Erinnerung ohne lesbares Ziel aendert nichts: Tab bleibt Meditation, kein Rahmen.
    func testOhneZielBleibtAlles() throws {
        for payload in ["{}", "kein json {"] {
            if app.state != .notRunning { app.terminate() }
            launch(target: payload, delay: 3)
            XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
            XCTAssertFalse(anyHighlight().waitForExistence(timeout: 8), "Kein Rahmen erwartet fuer \(payload)")
            XCTAssertEqual(selectedTab(), 0, "Tab muss Meditation bleiben fuer \(payload)")
            XCTAssertEqual(app.state, .runningForeground, "App ist abgestuerzt")
        }
        // Gegenprobe: Der Testeinstieg selbst wirkt, sonst waere das Ergebnis oben wertlos.
        if app.state != .notRunning { app.terminate() }
        launch(target: targetJSON("noalc"), delay: 3)
        assertSelectedTab(2, "Testeinstieg uitest-reminder-tap wirkt nicht", timeout: 30)
    }
}
