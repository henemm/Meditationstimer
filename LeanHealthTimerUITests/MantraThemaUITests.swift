//
//  MantraThemaUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #191: Satz oder Mantra waehrend der ganzen Meditation, Thema danach.
//  Spec: docs/specs/fast/feat-191-mantra.md (AC-1, AC-2, AC-4, AC-5, AC-6, AC-7).
//
//  Neue Kennungen (vom Developer einzubauen):
//    meditation.topic.sheet   Themenblatt nach der offenen Meditation
//    meditation.topic.field   freies Textfeld im Blatt
//    meditation.topic.save    Knopf "Speichern"
//    meditation.topic.skip    Knopf "Ueberspringen"
//    dayDetail.sessionRow.meditation   Zeile einer Meditation in der Tagesansicht (Anker)
//    dayDetail.meditationTopic         zweite Zeile mit dem Thema (nur wenn ein Thema da ist)
//  Vorhandene: meditation.introText, meditation.runIntro, meditation.runPhase (laut Spec), meditation.ring,
//  diaryReadout (Startargument uitest-diary-readout, steht im Workout-Reiter), calendar.day.<yyyy-MM-dd>.
//  Neue Lokalisierungsschluessel (englischer Text = Schluessel, DE/EN laut Spec):
//    "Add a phrase or mantra" / "What was this meditation about?" / "A word or a sentence (optional)".
//  Vorhandene Schluessel: "Save", "Skip", "Closing", "End".
//  Aufruf: ./Scripts/run-uitests.sh MantraThemaUITests/<Methode>
//

import XCTest

final class MantraThemaUITests: XCTestCase {
    var app: XCUIApplication!

    private let sentence = "Spüre den Atem."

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

    private func launch(_ extra: [String] = []) {
        app.launchArguments = ["enable-testing", "uitest-reset-store", "uitest-diary-readout"] + extra
        app.launch()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func text(of el: XCUIElement) -> String { "\(el.label) \(el.value as? String ?? "")" }

    private func endButton() -> XCUIElement { app.buttons[UITestCatalog.text("End")].firstMatch }

    private func startMeditation(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.startOpenMeditation(), "Meditation startet nicht", file: file, line: line)
    }

    /// Laufen lassen (mehr als 5 s), dann "Beenden" tippen.
    private func runLongerThanFiveSecondsAndEnd(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element("meditation.ring").waitForExistence(timeout: 10), "Ring fehlt", file: file, line: line)
        _ = XCTWaiter().wait(for: [XCTestExpectation(description: "Laufzeit")], timeout: 7)
        XCTAssertTrue(endButton().waitForExistence(timeout: 5), "Knopf Beenden fehlt", file: file, line: line)
        endButton().tap()
    }

    private func topicSheet() -> XCUIElement { element("meditation.topic.sheet") }

    /// Letzter Tagebucheintrag aus der Pruefzeile im Workout-Reiter (Position 1).
    private func diaryReadout() -> [String: String] {
        app.tabButton(1).tap()
        let label = element("diaryReadout")
        XCTAssertTrue(label.waitForExistence(timeout: 10), "diaryReadout fehlt")
        var dict: [String: String] = [:]
        for part in label.label.split(separator: ";") {
            let kv = part.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            if kv.count == 2 { dict[String(kv[0])] = String(kv[1]) }
        }
        return dict
    }

    private func waitForDiary(_ predicate: @escaping ([String: String]) -> Bool, timeout: TimeInterval = 10) -> [String: String] {
        let deadline = Date().addingTimeInterval(timeout)
        var current = diaryReadout()
        while !predicate(current), Date() < deadline {
            _ = XCTWaiter().wait(for: [XCTestExpectation()], timeout: 0.5)
            current = diaryReadout()
        }
        return current
    }

    private func gone(_ el: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let exp = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: el)
        return XCTWaiter().wait(for: [exp], timeout: timeout) == .completed
    }

    private func enterTopicAndSave(_ topic: String) {
        let field = element("meditation.topic.field")
        XCTAssertTrue(field.waitForExistence(timeout: 5), "Themenfeld fehlt")
        field.tap()
        app.typeText(topic)
        let save = element("meditation.topic.save")
        XCTAssertTrue(save.waitForExistence(timeout: 5), "Speichern fehlt")
        save.tap()
    }

    // MARK: - AC-1

    /// Verhalten: Leer zeigt das Feld "Satz oder Mantra hinzufuegen"; 400 getippte Zeichen werden auf 300 gekuerzt, das Feld waechst.
    func testFieldShowsHintAndCutsTo300() throws {
        launch(["-introText", ""])
        app.dismissStartHealthSheetIfAny()
        app.tabButton(0).tap()
        let field = element("meditation.introText")
        XCTAssertTrue(field.waitForExistence(timeout: 10), "meditation.introText fehlt")
        XCTAssertTrue(text(of: field).contains(UITestCatalog.text("Add a phrase or mantra")),
                      "Hinweis fehlt, Anzeige: '\(text(of: field))'")
        let emptyHeight = field.frame.height
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "Tastatur erscheint nicht")
        app.typeText(String(repeating: "a", count: 400))
        let done = app.buttons["Fertig"].firstMatch
        if done.waitForExistence(timeout: 5) { done.tap() }
        let value = field.value as? String ?? ""
        XCTAssertEqual(value.filter { $0 == "a" }.count, 300, "Feld muss auf 300 Zeichen kuerzen, Anzeige: '\(text(of: field))'")
        XCTAssertGreaterThan(field.frame.height, emptyHeight, "Feld muss mit dem Text wachsen")
    }

    // MARK: - AC-2

    /// Verhalten: Ein Satz von 300 Zeichen steht in Phase 1 und im Ausklang voll ueber dem Ring, "Beenden" bleibt antippbar,
    /// im Ausklang steht zusaetzlich die Zeile "Ausklang" (meditation.runPhase).
    func testLongSentenceStaysInBothPhases() throws {
        let long300 = String(repeating: "Atem ", count: 60)   // 300 Zeichen
        let trimmed = String(long300.prefix(299)) + "x"
        XCTAssertEqual(trimmed.count, 300)
        launch(["-introText", trimmed, "-phase1Minutes", "1", "-phase2Minutes", "1"])
        startMeditation()
        let run = element("meditation.runIntro")
        XCTAssertTrue(run.waitForExistence(timeout: 5), "meditation.runIntro fehlt in Phase 1")
        XCTAssertTrue(text(of: run).contains(trimmed), "Phase 1: voller Satz fehlt")
        XCTAssertTrue(run.isHittable || run.exists, "Satz nicht sichtbar")
        XCTAssertTrue(endButton().isHittable, "Beenden nicht antippbar (Phase 1)")
        let phase = element("meditation.runPhase")
        XCTAssertTrue(phase.waitForExistence(timeout: 90), "meditation.runPhase fehlt im Ausklang")
        XCTAssertTrue(text(of: phase).contains(UITestCatalog.text("Closing")), "Zeile 'Ausklang' fehlt: '\(text(of: phase))'")
        XCTAssertTrue(run.exists, "Satz fehlt im Ausklang")
        XCTAssertTrue(text(of: run).contains(trimmed), "Ausklang: voller Satz fehlt")
        XCTAssertTrue(endButton().isHittable, "Beenden nicht antippbar (Ausklang)")
    }

    // MARK: - AC-4

    /// Verhalten: Ohne Satz zeigt die Karte wie heute den Titel der Phase und kein meditation.runIntro.
    func testWithoutSentenceNoRunIntro() throws {
        launch(["-introText", ""])
        startMeditation()
        XCTAssertTrue(element("meditation.ring").waitForExistence(timeout: 5), "Ring fehlt")
        XCTAssertTrue(app.staticTexts[UITestCatalog.text("Meditation")].firstMatch.waitForExistence(timeout: 5),
                      "Titel der Phase fehlt")
        XCTAssertFalse(element("meditation.runIntro").exists, "meditation.runIntro darf ohne Satz nicht existieren")
    }

    // MARK: - AC-5

    /// Verhalten: Nach "Beenden" (laenger als 5 s) erscheint das Themenblatt mit der Frage; "Dankbarkeit" + Speichern
    /// legt die Notiz an die letzte Meditations-Sitzung.
    func testSheetAfterEndSavesTopicInDiary() throws {
        launch(["-introText", ""])
        startMeditation()
        runLongerThanFiveSecondsAndEnd()
        XCTAssertTrue(topicSheet().waitForExistence(timeout: 10), "meditation.topic.sheet erscheint nicht")
        XCTAssertTrue(app.staticTexts[UITestCatalog.text("What was this meditation about?")].firstMatch.exists,
                      "Frage fehlt im Blatt")
        enterTopicAndSave("Dankbarkeit")
        XCTAssertTrue(gone(topicSheet()), "Blatt schliesst nach Speichern nicht")
        let d = waitForDiary { $0["kind"] == "meditation" && $0["note"] == "Dankbarkeit" }
        XCTAssertEqual(d["kind"], "meditation")
        XCTAssertEqual(d["note"], "Dankbarkeit", "Notiz an der Meditations-Sitzung fehlt: \(d)")
    }

    /// Verhalten: Auch beim natuerlichen Ende (Gong) erscheint das Themenblatt.
    func testSheetAfterNaturalEnd() throws {
        launch(["-introText", "", "-phase1Minutes", "1", "-phase2Minutes", "1"])
        startMeditation()
        XCTAssertTrue(topicSheet().waitForExistence(timeout: 200), "meditation.topic.sheet nach natuerlichem Ende fehlt")
    }

    // MARK: - AC-6

    /// Verhalten: "Ueberspringen" schliesst das Blatt, die Sitzung hat keine Notiz.
    func testSkipSavesNothing() throws {
        launch(["-introText", ""])
        startMeditation()
        runLongerThanFiveSecondsAndEnd()
        XCTAssertTrue(topicSheet().waitForExistence(timeout: 10), "Blatt fehlt")
        let field = element("meditation.topic.field")
        if field.waitForExistence(timeout: 3) { field.tap(); app.typeText("Wird nicht gespeichert") }
        let skip = element("meditation.topic.skip")
        XCTAssertTrue(skip.waitForExistence(timeout: 5), "Ueberspringen fehlt")
        skip.tap()
        XCTAssertTrue(gone(topicSheet()), "Blatt schliesst nicht")
        let d = waitForDiary { $0["kind"] == "meditation" }
        XCTAssertEqual(d["kind"], "meditation", "Tagebuch-Sitzung fehlt: \(d)")
        XCTAssertEqual(d["note"], "-", "Sitzung darf keine Notiz haben: \(d)")
    }

    /// Verhalten: Leer gespeichert schliesst das Blatt, die Sitzung hat keine Notiz.
    func testEmptySaveSavesNothing() throws {
        launch(["-introText", ""])
        startMeditation()
        runLongerThanFiveSecondsAndEnd()
        XCTAssertTrue(topicSheet().waitForExistence(timeout: 10), "Blatt fehlt")
        let save = element("meditation.topic.save")
        XCTAssertTrue(save.waitForExistence(timeout: 5), "Speichern fehlt")
        save.tap()
        XCTAssertTrue(gone(topicSheet()), "Blatt schliesst nicht")
        let d = waitForDiary { $0["kind"] == "meditation" }
        XCTAssertEqual(d["note"], "-", "Sitzung darf keine Notiz haben: \(d)")
    }

    /// Startet die offene Meditation ohne die lange Alert-Wartezeit von `startOpenMeditation()` (bis 5 s), damit
    /// die Sitzung beim Beenden sicher juenger als 5 s ist. Setzt voraus, dass die App laeuft und Health schon erteilt ist.
    private func startMeditationQuickly(file: StaticString = #filePath, line: UInt = #line) {
        let tab = app.tabBars.buttons.element(boundBy: 0)
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "Reiter fehlt", file: file, line: line)
        tab.tap()
        let play = app.buttons["play.circle.fill"]
        XCTAssertTrue(play.waitForExistence(timeout: 5), "Play fehlt", file: file, line: line)
        play.tap()
        let alert = app.healthAccessAlert
        if alert.waitForExistence(timeout: 0.5) {
            alert.buttons["health.alert.allow"].firstMatch.tap()
            if !app.allowHealthSheetCompletely() { app.dismissHealthSheetIfAny() }
        }
    }

    /// Verhalten: Eine Meditation unter 5 s zeigt nach "Beenden" kein Blatt.
    func testNoSheetForVeryShortMeditation() throws {
        launch(["-introText", ""])
        // Zuerst der lange Lauf: erteilt Health und belegt, dass das Blatt ueberhaupt erscheinen kann (Gegenprobe).
        startMeditation()
        runLongerThanFiveSecondsAndEnd()
        XCTAssertTrue(topicSheet().waitForExistence(timeout: 10), "Blatt fehlt nach Meditation ueber 5 s")
        element("meditation.topic.skip").tap()
        XCTAssertTrue(gone(topicSheet()), "Blatt schliesst nicht")
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 10), "Karte ist nicht zurueck")
        // Danach der kurze Lauf: sofort beenden, deutlich unter 5 s.
        startMeditationQuickly()
        XCTAssertTrue(element("meditation.ring").waitForExistence(timeout: 10), "Ring fehlt")
        XCTAssertTrue(endButton().waitForExistence(timeout: 2), "Beenden fehlt")
        endButton().tap()
        XCTAssertFalse(topicSheet().waitForExistence(timeout: 5), "Blatt darf unter 5 s nicht erscheinen")
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 10), "Karte ist nicht zurueck")
    }

    // MARK: - AC-7

    private func openTodayInCalendar() {
        app.tabButton(3).tap()
        let cell = element("calendar.day.\(KetteUITestCase.dayString(offset: 0))")
        XCTAssertTrue(cell.waitForExistence(timeout: 15), "Tageszelle von heute fehlt")
        cell.tap()
    }

    /// Verhalten: Eine Meditation mit Thema "Dankbarkeit" zeigt es in der Tagesansicht als zweite Zeile.
    func testDayDetailShowsTopic() throws {
        launch(["-introText", ""])
        startMeditation()
        runLongerThanFiveSecondsAndEnd()
        XCTAssertTrue(topicSheet().waitForExistence(timeout: 10), "Blatt fehlt")
        enterTopicAndSave("Dankbarkeit")
        XCTAssertTrue(gone(topicSheet()), "Blatt schliesst nicht")
        openTodayInCalendar()
        let row = element("dayDetail.sessionRow.meditation")
        XCTAssertTrue(row.waitForExistence(timeout: 15), "Zeile der Meditation fehlt in der Tagesansicht")
        let topic = element("dayDetail.meditationTopic")
        XCTAssertTrue(topic.waitForExistence(timeout: 5), "Zweite Zeile mit dem Thema fehlt")
        XCTAssertTrue(text(of: topic).contains("Dankbarkeit"), "Thema falsch: '\(text(of: topic))'")
    }

    /// Verhalten: Eine Meditation ohne Thema zeigt keine zweite Zeile.
    func testDayDetailWithoutTopicHasNoSecondLine() throws {
        launch(["-introText", ""])
        startMeditation()
        runLongerThanFiveSecondsAndEnd()
        XCTAssertTrue(topicSheet().waitForExistence(timeout: 10), "Blatt fehlt")
        let skip = element("meditation.topic.skip")
        XCTAssertTrue(skip.waitForExistence(timeout: 5), "Ueberspringen fehlt")
        skip.tap()
        XCTAssertTrue(gone(topicSheet()), "Blatt schliesst nicht")
        openTodayInCalendar()
        XCTAssertTrue(element("dayDetail.sessionRow.meditation").waitForExistence(timeout: 15),
                      "Zeile der Meditation fehlt in der Tagesansicht")
        XCTAssertFalse(element("dayDetail.meditationTopic").exists, "Ohne Thema keine zweite Zeile")
    }
}
