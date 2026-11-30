//
//  ReminderTapUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #61 Runde 61-2: Erinnerung antippen, Ziel zeigen (Tab, Scroll, blauer Rahmen).
//  Spec: docs/specs/features/feature-61-2-erinnerung-antippen.md (AC-8 bis AC-15).
//  Aufruf: ./Scripts/run-uitests.sh ReminderTapUITests/<Methode>
//
//  Lieferung ueber den DEBUG-Testeinstieg (`uitest-claude-apply`, `UITEST_CLAUDE_DELIVERY`), eigene Umschlaege
//  nach Muster ClaudeKennzeichenUITests. Der Mitteilungstipp wird ueber `uitest-reminder-tap` simuliert:
//  `UITEST_REMINDER_TARGET` (JSON wie userInfo["target"]), optional `UITEST_REMINDER_DELAY` (Sekunden, Warmstart).
//  Der Rahmen ist als Element `reminder.highlight.<rowId>` nachweisbar.
//

import XCTest

final class ReminderTapUITests: XCTestCase {
    var app: XCUIApplication!
    private var withdrawals: [String] = []

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        for withdrawal in withdrawals {
            if app.state != .notRunning { app.terminate() }
            launch(delivery: withdrawal)
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
        }
        withdrawals = []
        super.tearDown()
    }

    // MARK: - Lieferungen

    private struct Names {
        let suffix: String
        var program: String { "UITest RT Prog \(suffix)" }
        var programId: String { "claude.uitest-rt-prog-\(suffix)" }
        var program2: String { "UITest RT Prog2 \(suffix)" }
        var programId2: String { "claude.uitest-rt-prog2-\(suffix)" }
        var breath: String { "UITest RT Atem \(suffix)" }
        var breathId: String { "claude.uitest-rt-atem-\(suffix)" }
        var package: String { "claude.uitest-rt-\(suffix)" }
    }

    private func makeNames() -> Names { Names(suffix: String(UUID().uuidString.prefix(6)).lowercased()) }

    private func json(_ object: [String: Any]) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: object), as: UTF8.self)
    }

    private func envelope(_ items: [[String: Any]], package: [String: Any]?) -> String {
        var object: [String: Any] = ["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(),
                                     "source": "claude", "createdAt": "2026-11-13T10:15:00Z", "why": "UI-Test Erinnerung",
                                     "items": items]
        if let package { object["package"] = package }
        return json(object)
    }

    private func withdrawalJSON(packageId: String) -> String {
        json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-11-14T10:15:00Z", "why": "UI-Test Ruecknahme",
              "items": [["kind": "withdrawal", "packageId": packageId]]])
    }

    private func programItem(id: String, name: String) -> [String: Any] {
        ["kind": "program", "itemId": id, "revision": 1, "name": name, "symbol": "💪", "rounds": 2,
         "steps": [["exerciseId": "builtin.planke", "workSeconds": 30, "restSeconds": 10]]]
    }

    private func breathItem(id: String, name: String) -> [String: Any] {
        ["kind": "breath", "itemId": id, "revision": 1, "name": name, "symbol": "🌙", "inhaleSeconds": 4,
         "holdInSeconds": 2, "exhaleSeconds": 6, "holdOutSeconds": 0, "rounds": 10]
    }

    /// Paket mit zwei Programmen und einer Atemuebung; Ruecknahme im tearDown.
    private func delivery(_ names: Names) -> String {
        withdrawals.append(withdrawalJSON(packageId: names.package))
        return envelope([programItem(id: names.programId, name: names.program),
                         programItem(id: names.programId2, name: names.program2),
                         breathItem(id: names.breathId, name: names.breath)],
                        package: ["packageId": names.package, "name": "UITest Paket \(names.suffix)"])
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
        app.launchArguments = ["enable-testing", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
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

    /// Countdown-Text (App laeuft hier auf Deutsch, Bestandstests auf Englisch): beide Sprachen.
    private var countdownText: XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label == 'Get ready...' OR label == 'Bereit machen...'")).firstMatch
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
        let names = makeNames()
        launch(delivery: delivery(names), target: targetJSON("workout", id: names.programId), delay: 45)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        XCTAssertLessThan(secondsUntilTapArrival(), 40, "Testaufbau: Vorher-Pruefung kommt zu spaet, Tipp schon da")
        assertSelectedTab(0, "Vor dem Tipp steht der Tab Meditation")
        assertSelectedTab(1, "Nach dem Tipp muss Tab Workout gewaehlt sein", timeout: secondsUntilTapArrival(extra: 30))
        assertHighlighted(names.programId, rowElement: element("workout.programRow.\(names.program).start"), "Programm")
        assertNothingRuns()
    }

    // MARK: - AC-9

    /// Verhalten: Kaltstart (Tipp kommt vor der Oberflaeche) mit Atemuebungs-Ziel: Tab Meditation, Zeile sichtbar, Rahmen.
    func testAtemuebungsZielKaltstart() throws {
        let names = makeNames()
        launch(delivery: delivery(names), target: targetJSON("breath", id: names.breathId))
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        assertSelectedTab(0, "Tab Meditation erwartet")
        assertHighlighted(names.breathId, rowElement: element("atem.row.\(names.breath).info"), "Atemuebung")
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
        let names = makeNames()
        launch(delivery: delivery(names), target: targetJSON("workout", id: "claude.uitest-rt-gibtesnicht-\(names.suffix)"),
               diskStore: true, resetStore: true)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        // Aufbau-Check: Das Programm ist wirklich geliefert (Voraussetzung fuer den Ruecknahme-Teil unten).
        XCTAssertTrue(element("workout.programRow.\(names.program).start").waitForExistence(timeout: 15),
                      "Aufbau falsch: Programm wurde nicht geliefert")
        assertSelectedTab(1, "Unbekanntes Programm oeffnet trotzdem Workout")
        XCTAssertFalse(anyHighlight().waitForExistence(timeout: 3), "Kein Rahmen fuer unbekanntes Programm")
        XCTAssertEqual(app.state, .runningForeground, "App ist abgestuerzt")
        app.terminate()

        launch(target: targetJSON("breath", id: "claude.uitest-rt-gibtesnicht-\(names.suffix)"))
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        assertSelectedTab(0, "Unbekannte Atemuebung oeffnet trotzdem Meditation")
        XCTAssertFalse(anyHighlight().waitForExistence(timeout: 3), "Kein Rahmen fuer unbekannte Atemuebung")
        XCTAssertEqual(app.state, .runningForeground, "App ist abgestuerzt")
        app.terminate()

        // Programm nach der Lieferung per Ruecknahme entfernt, Erinnerung verweist noch darauf.
        launch(delivery: withdrawalJSON(packageId: names.package), target: targetJSON("workout", id: names.programId),
               diskStore: true)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        assertSelectedTab(1, "Zurueckgenommenes Programm oeffnet trotzdem Workout")
        XCTAssertFalse(element("workout.programRow.\(names.program).start").exists, "Programm ist nicht zurueckgenommen")
        XCTAssertFalse(anyHighlight().waitForExistence(timeout: 3), "Kein Rahmen fuer zurueckgenommenes Programm")
        XCTAssertEqual(app.state, .runningForeground, "App ist abgestuerzt")
    }

    // MARK: - AC-12

    /// Verhalten: Der Rahmen bleibt stehen, auch nach 5 Sekunden ohne Tipp, und faengt keine Tipps ab
    /// (der Start-Knopf darunter bleibt antippbar).
    func testRahmenBleibtStehen() throws {
        let names = makeNames()
        launch(delivery: delivery(names), target: targetJSON("workout", id: names.programId), delay: 8)
        assertSelectedTab(1, "Tab Workout erwartet", timeout: 40)
        assertHighlighted(names.programId, rowElement: element("workout.programRow.\(names.program).start"), "Programm")
        let frame = element("reminder.highlight.\(names.programId)")
        XCTAssertFalse(frame.waitForNonExistence(timeout: 5), "Rahmen verschwindet von selbst, er soll stehen bleiben")
        XCTAssertTrue(frame.exists)
        XCTAssertTrue(element("workout.programRow.\(names.program).start").isHittable, "Start-Knopf unter dem Rahmen nicht antippbar")
    }

    // MARK: - AC-13

    /// Verhalten: Der Rahmen verschwindet beim naechsten Tipp irgendwo und beim Tabwechsel; ein neuer Tipp-Eingang
    /// rahmt nur die neu gemeinte Zeile.
    func testRahmenVerschwindetBeimNaechstenTipp() throws {
        let names = makeNames()
        let deliveryJSON = delivery(names)
        launch(delivery: deliveryJSON, target: targetJSON("workout", id: names.programId), delay: 8)
        assertSelectedTab(1, "Tab Workout erwartet", timeout: 40)
        assertHighlighted(names.programId, rowElement: element("workout.programRow.\(names.program).start"), "Programm")

        // Tipp auf eine leere Stelle (Kopfbereich der Liste)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap()
        XCTAssertTrue(waitUntilGone(anyHighlight()), "Rahmen bleibt nach Tipp stehen")

        // Neuer Tipp-Eingang meint die andere Zeile: nur diese traegt den Rahmen.
        app.terminate()
        launch(target: targetJSON("workout", id: names.programId2))
        assertSelectedTab(1, "Tab Workout erwartet", timeout: 30)
        assertHighlighted(names.programId2, rowElement: element("workout.programRow.\(names.program2).start"), "Zweites Programm")
        XCTAssertFalse(element("reminder.highlight.\(names.programId)").exists, "Vorige Hervorhebung steht noch")

        // Tabwechsel per Tab-Leiste beendet den Rahmen.
        app.tabBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(waitUntilGone(anyHighlight()), "Rahmen bleibt nach Tabwechsel stehen")
        app.tabBars.buttons.element(boundBy: 1).tap()
        XCTAssertFalse(anyHighlight().waitForExistence(timeout: 2), "Rahmen kehrt nach Tabwechsel zurueck")
    }

    // MARK: - AC-14

    /// Verhalten: Laeuft gerade ein Programm (Countdown), bewirkt der Mitteilungstipp nichts: Lauf-Bildschirm bleibt,
    /// kein Tabwechsel, kein Rahmen, und auch nach dem Beenden kein Rahmen.
    func testLaufendeEinheitWirdNichtUnterbrochen() throws {
        let names = makeNames()
        launch(delivery: delivery(names), target: targetJSON("breath", id: names.breathId), delay: 150, countdown: 300)
        openTab(1)
        let start = element("workout.programRow.\(names.program).start")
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

        let cancel = app.buttons.matching(NSPredicate(format: "label == 'Cancel' OR label == 'Abbrechen'")).firstMatch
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
