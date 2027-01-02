//
//  MantraThemaUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #191: Satz oder Mantra waehrend der ganzen Meditation; #395: Rueckblick danach nur mit Satz.
//  Spec: docs/specs/fast/feat-191-mantra.md (AC-1, AC-2, AC-4, AC-5, AC-6, AC-7).
//
//  Neue Kennungen (vom Developer einzubauen):
//    meditation.reflection.sheet / .intention / .carried.<yes|partly|barely> / .note / .skip / .done (#395)
//    dayDetail.sessionRow.meditation   Zeile einer Meditation in der Tagesansicht (Anker)
//    dayDetail.meditationTopic         zweite Zeile mit dem Thema (nur wenn ein Thema da ist)
//  Vorhandene: meditation.introText, meditation.runIntro, meditation.runPhase (laut Spec), meditation.ring,
//  diaryReadout (Startargument uitest-diary-readout, steht im Workout-Reiter), calendar.day.<yyyy-MM-dd>.
//  Neue Lokalisierungsschluessel (englischer Text = Schluessel, DE/EN laut Spec):
//    "Add a phrase or mantra" / "Your sentence for this meditation" / "Did it carry you?" (#395).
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

    private func sheet() -> XCUIElement { element("meditation.reflection.sheet") }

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

    /// #395: Antwort waehlen, optional Notiz tippen, "Fertig".
    private func answer(_ carried: String?, note: String? = nil, shot: String? = nil) {
        if let carried {
            let b = element("meditation.reflection.carried.\(carried)")
            XCTAssertTrue(b.waitForExistence(timeout: 5), "Antwort \(carried) fehlt")
            b.tap()
        }
        if let note {
            let field = element("meditation.reflection.note")
            XCTAssertTrue(field.waitForExistence(timeout: 5), "Notizfeld fehlt")
            field.tap()
            app.typeText(note)
        }
        if let shot {
            let attachment = XCTAttachment(screenshot: app.screenshot())
            attachment.name = shot
            attachment.lifetime = .keepAlways
            add(attachment)
        }
        let done = element("meditation.reflection.done")
        XCTAssertTrue(done.waitForExistence(timeout: 5), "Fertig fehlt")
        done.tap()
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

    // MARK: - #395 Rueckblick nur mit Satz (ersetzt AC-5/AC-6 aus #191)

    /// Verhalten: Ohne Satz endet die Meditation still: kein Blatt, die Sitzung steht trotzdem im Tagebuch.
    func testNoSheetWithoutSentence() throws {
        launch(["-introText", ""])
        startMeditation()
        runLongerThanFiveSecondsAndEnd()
        XCTAssertFalse(sheet().waitForExistence(timeout: 5), "Ohne Satz darf kein Blatt erscheinen")
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 10), "Karte ist nicht zurueck")
        let d = waitForDiary { $0["kind"] == "meditation" }
        XCTAssertEqual(d["kind"], "meditation", "Tagebuch-Sitzung fehlt: \(d)")
        XCTAssertEqual(d["intention"], "-", "Ohne Satz kein Satz an der Sitzung: \(d)")
    }

    /// Verhalten: Mit Satz zeigt das Blatt den Satz, die Frage und drei Antworten; "Teils" + Notiz + "Fertig"
    /// legt Satz, Antwort und Notiz an die Sitzung.
    func testSheetWithSentenceSavesAnswer() throws {
        launch(["-introText", sentence])
        startMeditation()
        runLongerThanFiveSecondsAndEnd()
        XCTAssertTrue(sheet().waitForExistence(timeout: 10), "meditation.reflection.sheet erscheint nicht")
        XCTAssertTrue(app.staticTexts[UITestCatalog.text("Your sentence for this meditation")].firstMatch.exists,
                      "Ueberschrift zum Satz fehlt")
        XCTAssertTrue(app.staticTexts[UITestCatalog.text("Did it carry you?")].firstMatch.exists, "Frage fehlt")
        let shown = element("meditation.reflection.intention")
        XCTAssertTrue(shown.waitForExistence(timeout: 5), "Satz fehlt im Blatt")
        XCTAssertTrue(text(of: shown).contains(sentence), "Satz falsch: '\(text(of: shown))'")
        for option in ["yes", "partly", "barely"] {
            XCTAssertTrue(element("meditation.reflection.carried.\(option)").exists, "Antwort \(option) fehlt")
        }
        XCTAssertFalse(element("meditation.topic.field").exists, "Freies Feld Thema muss entfallen")
        answer("partly", note: "Dankbarkeit", shot: "rueckblick-satz")
        XCTAssertTrue(gone(sheet()), "Blatt schliesst nach Fertig nicht")
        let d = waitForDiary { $0["kind"] == "meditation" && $0["carried"] == "partly" }
        XCTAssertEqual(d["carried"], "partly", "Antwort fehlt: \(d)")
        XCTAssertEqual(d["note"], "Dankbarkeit", "Notiz fehlt: \(d)")
        XCTAssertEqual(d["intention"], sentence, "Satz fehlt an der Sitzung: \(d)")
    }

    /// Verhalten: Auch beim natuerlichen Ende (Gong) erscheint das Blatt, wenn ein Satz gesetzt war.
    func testSheetAfterNaturalEnd() throws {
        launch(["-introText", sentence, "-phase1Minutes", "1", "-phase2Minutes", "1"])
        startMeditation()
        XCTAssertTrue(sheet().waitForExistence(timeout: 200), "Blatt nach natuerlichem Ende fehlt")
    }

    /// Verhalten: "Ueberspringen" schliesst das Blatt; die Sitzung behaelt den Satz, aber ohne Antwort und Notiz.
    func testSkipSavesNothing() throws {
        launch(["-introText", sentence])
        startMeditation()
        runLongerThanFiveSecondsAndEnd()
        XCTAssertTrue(sheet().waitForExistence(timeout: 10), "Blatt fehlt")
        element("meditation.reflection.carried.yes").tap()
        let skip = element("meditation.reflection.skip")
        XCTAssertTrue(skip.waitForExistence(timeout: 5), "Ueberspringen fehlt")
        skip.tap()
        XCTAssertTrue(gone(sheet()), "Blatt schliesst nicht")
        let d = waitForDiary { $0["kind"] == "meditation" }
        XCTAssertEqual(d["carried"], "-", "Keine Antwort nach Ueberspringen: \(d)")
        XCTAssertEqual(d["note"], "-", "Keine Notiz nach Ueberspringen: \(d)")
        XCTAssertEqual(d["intention"], sentence, "Satz bleibt an der Sitzung: \(d)")
    }

    /// Verhalten: "Fertig" ohne Antwort und Notiz schliesst das Blatt und speichert nichts.
    func testDoneWithoutAnswerSavesNothing() throws {
        launch(["-introText", sentence])
        startMeditation()
        runLongerThanFiveSecondsAndEnd()
        XCTAssertTrue(sheet().waitForExistence(timeout: 10), "Blatt fehlt")
        answer(nil)
        XCTAssertTrue(gone(sheet()), "Blatt schliesst nicht")
        let d = waitForDiary { $0["kind"] == "meditation" }
        XCTAssertEqual(d["carried"], "-", "\(d)")
        XCTAssertEqual(d["note"], "-", "\(d)")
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

    /// Verhalten: Eine Meditation unter 5 s zeigt auch mit Satz nach "Beenden" kein Blatt.
    func testNoSheetForVeryShortMeditation() throws {
        launch(["-introText", sentence])
        // Zuerst der lange Lauf: erteilt Health und belegt, dass das Blatt ueberhaupt erscheinen kann (Gegenprobe).
        startMeditation()
        runLongerThanFiveSecondsAndEnd()
        XCTAssertTrue(sheet().waitForExistence(timeout: 10), "Blatt fehlt nach Meditation ueber 5 s")
        element("meditation.reflection.skip").tap()
        XCTAssertTrue(gone(sheet()), "Blatt schliesst nicht")
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 10), "Karte ist nicht zurueck")
        startMeditationQuickly()
        XCTAssertTrue(element("meditation.ring").waitForExistence(timeout: 10), "Ring fehlt")
        XCTAssertTrue(endButton().waitForExistence(timeout: 2), "Beenden fehlt")
        endButton().tap()
        XCTAssertFalse(sheet().waitForExistence(timeout: 5), "Blatt darf unter 5 s nicht erscheinen")
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 10), "Karte ist nicht zurueck")
    }

    // MARK: - #421 Rueckblick-Frage abschaltbar

    private func askSwitch() -> XCUIElement { app.switches["settings.askAfterMeditation"] }

    private func openSettingsAtAskSwitch(file: StaticString = #filePath, line: UInt = #line) {
        app.dismissStartHealthSheetIfAny()
        app.tabButton(0).tap()
        let gear = app.buttons["gearshape"]
        XCTAssertTrue(gear.waitForExistence(timeout: 30), "Einstellungen-Knopf fehlt", file: file, line: line)
        gear.tap()
        XCTAssertTrue(app.navigationBars[UITestCatalog.text("Settings")].waitForExistence(timeout: 10),
                      "Einstellungen oeffnen nicht", file: file, line: line)
        for _ in 0..<10 where !(askSwitch().exists && askSwitch().isHittable) { app.swipeUp() }
        XCTAssertTrue(askSwitch().waitForExistence(timeout: 5), "Schalter fehlt", file: file, line: line)
    }

    private func closeSettings() {
        app.navigationBars.buttons[UITestCatalog.text("Done")].firstMatch.tap()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 10), "Karte ist nicht zurueck")
    }

    private func flipAskSwitch() {
        let inner = askSwitch().switches.firstMatch
        (inner.exists ? inner : askSwitch()).tap()
    }

    private func keepScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Verhalten (#421): Schalter ist ab Werk an; ausgeschaltet uebersteht er den Neustart, dann endet die Meditation
    /// mit Satz still (Satz bleibt an der Sitzung); wieder eingeschaltet kommt das Blatt.
    func testAskSwitchSurvivesRestartAndControlsSheet() throws {
        launch(["-introText", sentence])
        openSettingsAtAskSwitch()
        XCTAssertEqual(askSwitch().value as? String, "1", "Voreinstellung muss an sein")
        XCTAssertEqual(askSwitch().label, UITestCatalog.text("Ask after the meditation"), "Beschriftung")
        flipAskSwitch()
        XCTAssertEqual(askSwitch().value as? String, "0", "Schalter geht nicht aus")
        keepScreenshot("einstellung-aus")
        closeSettings()
        app.terminate()

        app.launchArguments = ["enable-testing", "uitest-diary-readout", "-introText", sentence]
        app.launch()
        openSettingsAtAskSwitch()
        XCTAssertEqual(askSwitch().value as? String, "0", "Wert geht beim Neustart verloren")
        closeSettings()
        startMeditation()
        XCTAssertTrue(element("meditation.runIntro").waitForExistence(timeout: 5), "Satz steht nicht ueber dem Ring")
        runLongerThanFiveSecondsAndEnd()
        XCTAssertFalse(sheet().waitForExistence(timeout: 5), "Schalter aus: kein Blatt")
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 10), "Karte ist nicht zurueck")
        keepScreenshot("ende-ohne-frage")
        let d = waitForDiary { $0["kind"] == "meditation" }
        XCTAssertEqual(d["intention"], sentence, "Satz bleibt an der Sitzung: \(d)")
        XCTAssertEqual(d["carried"], "-", "Keine Antwort: \(d)")

        openSettingsAtAskSwitch()
        flipAskSwitch()
        XCTAssertEqual(askSwitch().value as? String, "1", "Schalter geht nicht an")
        closeSettings()
        startMeditation()
        runLongerThanFiveSecondsAndEnd()
        XCTAssertTrue(sheet().waitForExistence(timeout: 10), "Schalter an: Blatt fehlt")
    }

    // MARK: - AC-7

    private func openTodayInCalendar() {
        app.tabButton(3).tap()
        let cell = element("calendar.day.\(KetteUITestCase.dayString(offset: 0))")
        XCTAssertTrue(cell.waitForExistence(timeout: 15), "Tageszelle von heute fehlt")
        cell.tap()
    }

    /// Verhalten: Die Notiz des Rueckblicks steht in der Tagesansicht als zweite Zeile unter der Meditation.
    func testDayDetailShowsNote() throws {
        launch(["-introText", sentence])
        startMeditation()
        runLongerThanFiveSecondsAndEnd()
        XCTAssertTrue(sheet().waitForExistence(timeout: 10), "Blatt fehlt")
        answer("yes", note: "Dankbarkeit")
        XCTAssertTrue(gone(sheet()), "Blatt schliesst nicht")
        openTodayInCalendar()
        let row = element("dayDetail.sessionRow.meditation")
        XCTAssertTrue(row.waitForExistence(timeout: 15), "Zeile der Meditation fehlt in der Tagesansicht")
        let topic = element("dayDetail.meditationTopic")
        XCTAssertTrue(topic.waitForExistence(timeout: 5), "Zweite Zeile mit der Notiz fehlt")
        XCTAssertTrue(text(of: topic).contains("Dankbarkeit"), "Notiz falsch: '\(text(of: topic))'")
    }

    /// Verhalten: Eine Meditation ohne Satz zeigt keine zweite Zeile.
    func testDayDetailWithoutNoteHasNoSecondLine() throws {
        launch(["-introText", ""])
        startMeditation()
        runLongerThanFiveSecondsAndEnd()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 10), "Karte ist nicht zurueck")
        openTodayInCalendar()
        XCTAssertTrue(element("dayDetail.sessionRow.meditation").waitForExistence(timeout: 15),
                      "Zeile der Meditation fehlt in der Tagesansicht")
        XCTAssertFalse(element("dayDetail.meditationTopic").exists, "Ohne Notiz keine zweite Zeile")
    }
}
