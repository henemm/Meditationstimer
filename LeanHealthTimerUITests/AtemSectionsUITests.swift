//
//  AtemSectionsUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #162 (G2): Atem-Abschnitte im Editor und waehrend der Uebung.
//  Spec: DOCS/specs/features/feature-162-atem-abschnitte.md (AC-9, AC-10, AC-11, AC-12b).
//  Aufruf: ./Scripts/run-uitests.sh AtemSectionsUITests/<testMethode>
//
//  Kennungen laut Spec (Abschnitt "Accessibility-Kennungen"):
//   atem.editor.addSection, atem.editor.sections.header, atem.editor.section.<n>,
//   atem.editor.section.<n>.remove, atem.editor.section.<n>.{inhale,holdIn,exhale,holdOut,rounds},
//   atem.editor.totalDuration, atem.session.sectionLabel, atem.session.roundLabel.
//  Tab-Knoepfe haben keine Kennung: positionsbasiert (0 = Meditation/Atem).
//  Die Plus-Karte und das Namensfeld des Editors haben bisher keine Kennung und werden ueber ihre
//  deutsche Beschriftung gefunden (wie in ClaudeFelderUITests).
//

import XCTest

final class AtemSectionsUITests: XCTestCase {
    var app: XCUIApplication!
    private var createdName: String?

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["enable-testing", "uitest-reset-store", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        dismissSystemAlertsIfAny()
    }

    override func tearDownWithError() throws {
        cleanUpCreatedPreset()
        app = nil
    }

    // MARK: - Helfer

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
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

    private func openMeditationTab() {
        let bar = app.tabBars.firstMatch
        XCTAssertTrue(bar.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        app.tabBars.buttons.element(boundBy: 0).tap()
    }

    /// Scrollt, bis das Element antippbar ist (verdeckte Elemente bleiben im Baum).
    private func scrollUntilHittable(_ el: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        _ = el.waitForExistence(timeout: 20)
        for _ in 0..<12 where !el.isHittable { app.swipeUp() }
        XCTAssertTrue(el.isHittable, "Element \(el.identifier) \(el.label) nicht antippbar", file: file, line: line)
    }

    /// Scrollt nach oben, bis das Element im Baum steht (Listenzeilen ausserhalb des Bildes entfallen).
    private func scrollUpUntilExists(_ el: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        for _ in 0..<12 where !el.exists { app.swipeDown() }
        XCTAssertTrue(el.exists, "Element \(el.identifier) nach Hochscrollen nicht im Baum", file: file, line: line)
    }

    /// Oeffnet den Editor einer neuen Atem-Vorgabe mit eindeutigem Namen.
    private func openNewPresetEditor() {
        let name = "Abschn \(Int(Date().timeIntervalSince1970) % 100000)"
        createdName = name
        openMeditationTab()
        let add = app.buttons["Neues Preset hinzufügen"]
        scrollUntilHittable(add)
        add.tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 15), "Namensfeld im Atem-Editor fehlt")
        clearAndType(field, name)
        field.typeText("\n")
    }

    private func clearAndType(_ field: XCUIElement, _ text: String) {
        field.tap()
        if let current = field.value as? String, !current.isEmpty, current != field.placeholderValue {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
        }
        field.typeText(text)
    }

    private func tapAddSection() {
        let add = element("atem.editor.addSection")
        scrollUntilHittable(add)
        add.tap()
    }

    private func expandSectionIfNeeded(_ n: Int) {
        let probe = element("atem.editor.section.\(n).inhale")
        if probe.exists && probe.isHittable { return }
        let row = element("atem.editor.section.\(n)")
        scrollUntilHittable(row)
        row.tap()
        XCTAssertTrue(probe.waitForExistence(timeout: 5), "Abschnitt \(n) klappt nicht auf (Rad Einatmen fehlt)")
    }

    private func setWheel(_ id: String, to value: Int) {
        let host = element(id)
        scrollUntilHittable(host)
        let wheel = host.elementType == .pickerWheel ? host : host.pickerWheels.firstMatch
        XCTAssertTrue(wheel.waitForExistence(timeout: 5), "Rad \(id) fehlt")
        wheel.adjust(toPickerWheelValue: String(value))
    }

    private func setSection(_ n: Int, inhale: Int, holdIn: Int, exhale: Int, holdOut: Int, rounds: Int) {
        expandSectionIfNeeded(n)
        setWheel("atem.editor.section.\(n).inhale", to: inhale)
        setWheel("atem.editor.section.\(n).holdIn", to: holdIn)
        setWheel("atem.editor.section.\(n).exhale", to: exhale)
        setWheel("atem.editor.section.\(n).holdOut", to: holdOut)
        setWheel("atem.editor.section.\(n).rounds", to: rounds)
    }

    private func text(of el: XCUIElement) -> String {
        let value = (el.value as? String) ?? ""
        return el.label + " " + value
    }

    private func saveEditor() {
        let save = app.buttons["Speichern"]
        XCTAssertTrue(save.waitForExistence(timeout: 10), "Speichern fehlt im Atem-Editor")
        save.tap()
        if let name = createdName {
            XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 10), "Neue Atemuebung \(name) nicht in der Liste")
        }
    }

    /// Bearbeiten-Knopf liegt ~91 pt UNTER dem Titel; der Knopf der Karte darueber liegt knapp ueber dem Titel (#163)
    private func editButton(belowTitleAt rowY: CGFloat) -> XCUIElement? {
        app.buttons.matching(identifier: "Bearbeiten").allElementsBoundByIndex
            .filter { $0.isHittable && $0.frame.midY > rowY && $0.frame.midY - rowY < 150 }
            .min { $0.frame.midY < $1.frame.midY }
    }

    /// Best-Effort: raeumt die angelegte Vorgabe wieder auf (Presets bleiben zwischen Laeufen erhalten).
    private func cleanUpCreatedPreset() {
        guard let name = createdName, app.state == .runningForeground else { return }
        if app.buttons["Abbrechen"].exists { app.buttons["Abbrechen"].tap() }
        if app.buttons["Beenden"].exists { app.buttons["Beenden"].tap(); dismissSystemAlertsIfAny() }
        let title = app.staticTexts[name].firstMatch
        guard title.waitForExistence(timeout: 3), title.isHittable else { return }
        let rowY = title.frame.midY
        let edit = editButton(belowTitleAt: rowY)
        edit?.tap()
        let delete = app.buttons["Löschen"]
        if delete.waitForExistence(timeout: 5) {
            for _ in 0..<10 where !delete.isHittable { app.swipeUp() }
            if delete.isHittable { app.tapDeleteConfirmingIfAsked(delete) }
        }
    }

    // MARK: - AC-9: Editor mit einem Muster

    /// Verhalten: Der Editor einer neuen Vorgabe zeigt "＋ Abschnitt hinzufügen", aber weder Ueberschrift "Abschnitte" noch Abschnittszeilen.
    func test_AC9_editorEinMusterZeigtNurAbschnittHinzufuegen() throws {
        openNewPresetEditor()
        let add = element("atem.editor.addSection")
        scrollUntilHittable(add)
        XCTAssertTrue(add.exists, "Zeile '＋ Abschnitt hinzufügen' fehlt")
        XCTAssertFalse(element("atem.editor.sections.header").exists, "Ueberschrift 'Abschnitte' darf bei einem Muster nicht da sein")
        XCTAssertFalse(element("atem.editor.section.1").exists, "Abschnittszeile 1 darf bei einem Muster nicht da sein")
        // Die Gesamtdauer liegt im Formular unter "Abschnitt hinzufügen" und steht erst im Baum, wenn bis zu ihr gescrollt ist.
        let total = element("atem.editor.totalDuration")
        scrollUntilHittable(total)
    }

    // MARK: - AC-10: Editor mit Abschnitten

    /// Verhalten: "＋ Abschnitt hinzufügen" erzeugt Abschnitt 2 mit dem Muster von Abschnitt 1; Ueberschrift und beide Zeilen erscheinen.
    func test_AC10_addSectionErzeugtAbschnittZweiMitGleichemMuster() throws {
        openNewPresetEditor()
        tapAddSection()
        XCTAssertTrue(element("atem.editor.sections.header").waitForExistence(timeout: 5), "Ueberschrift 'Abschnitte' fehlt")
        let row1 = element("atem.editor.section.1")
        let row2 = element("atem.editor.section.2")
        XCTAssertTrue(row1.waitForExistence(timeout: 5), "Abschnittszeile 1 fehlt")
        XCTAssertTrue(row2.waitForExistence(timeout: 5), "Abschnittszeile 2 fehlt")
        XCTAssertTrue(text(of: row1).contains("Abschnitt 1"), "Zeile 1 traegt nicht 'Abschnitt 1': \(text(of: row1))")
        XCTAssertTrue(text(of: row1).contains("·"), "Zeile 1 zeigt kein '<Muster> · <r> Runden': \(text(of: row1))")
        let tail1 = text(of: row1).replacingOccurrences(of: "Abschnitt 1", with: "")
        let tail2 = text(of: row2).replacingOccurrences(of: "Abschnitt 2", with: "")
        XCTAssertEqual(tail2, tail1, "Abschnitt 2 muss Muster und Runden von Abschnitt 1 uebernehmen")
    }

    /// Verhalten: Antippen klappt den Abschnitt auf (Raeder und "Abschnitt entfernen"); Zeilentext und Gesamtdauer folgen den Werten.
    func test_AC10_aufklappenRaederEntfernenKnopfUndGesamtdauer() throws {
        openNewPresetEditor()
        tapAddSection()
        let row2 = element("atem.editor.section.2")
        XCTAssertTrue(row2.waitForExistence(timeout: 5))
        scrollUntilHittable(row2)
        row2.tap()
        for suffix in ["inhale", "holdIn", "exhale", "holdOut", "rounds"] {
            XCTAssertTrue(element("atem.editor.section.2.\(suffix)").waitForExistence(timeout: 5), "Rad \(suffix) in Abschnitt 2 fehlt")
        }
        XCTAssertTrue(element("atem.editor.section.2.remove").exists, "Knopf 'Abschnitt entfernen' fehlt")

        setSection(1, inhale: 1, holdIn: 0, exhale: 1, holdOut: 0, rounds: 1)
        setSection(2, inhale: 1, holdIn: 0, exhale: 1, holdOut: 0, rounds: 1)
        scrollUpUntilExists(element("atem.editor.section.2"))
        XCTAssertTrue(text(of: element("atem.editor.section.2")).contains("1-0-1"), "Zeile 2 zeigt das Muster 1-0-1 nicht: \(text(of: element("atem.editor.section.2")))")
        let total = element("atem.editor.totalDuration")
        scrollUntilHittable(total)
        XCTAssertTrue(text(of: total).contains("4 sec"), "Gesamtdauer 2 + 2 s erwartet, ist: \(text(of: total))")

        setWheel("atem.editor.section.2.rounds", to: 2)
        scrollUntilHittable(element("atem.editor.totalDuration"))
        XCTAssertTrue(text(of: element("atem.editor.totalDuration")).contains("6 sec"),
                      "Gesamtdauer 2 + 4 s erwartet, ist: \(text(of: element("atem.editor.totalDuration")))")
    }

    /// Verhalten: Hoechstens fuenf Abschnitte; bei fuenf verschwindet "＋ Abschnitt hinzufügen".
    func test_AC10_hoechstensFuenfAbschnitte() throws {
        openNewPresetEditor()
        for _ in 0..<4 { tapAddSection() }
        XCTAssertTrue(element("atem.editor.section.5").waitForExistence(timeout: 5), "Abschnitt 5 fehlt")
        XCTAssertFalse(element("atem.editor.section.6").exists, "Es darf keinen Abschnitt 6 geben")
        XCTAssertFalse(element("atem.editor.addSection").exists, "Bei fuenf Abschnitten muss '＋ Abschnitt hinzufügen' entfallen")
    }

    /// Verhalten: Entfernen bis auf einen Abschnitt bringt den Editor zurueck auf ein Muster (wie AC-9).
    func test_AC10_entfernenBisEinAbschnittZeigtEditorWieHeute() throws {
        openNewPresetEditor()
        tapAddSection()
        XCTAssertTrue(element("atem.editor.sections.header").waitForExistence(timeout: 5))
        expandSectionIfNeeded(2)
        let remove = element("atem.editor.section.2.remove")
        scrollUntilHittable(remove)
        remove.tap()
        let add = element("atem.editor.addSection")
        XCTAssertTrue(add.waitForExistence(timeout: 5), "'＋ Abschnitt hinzufügen' fehlt nach dem Entfernen")
        XCTAssertFalse(element("atem.editor.sections.header").exists, "Ueberschrift 'Abschnitte' muss nach dem Entfernen weg sein")
        XCTAssertFalse(element("atem.editor.section.1").exists, "Abschnittszeile 1 muss nach dem Entfernen weg sein")
    }

    // MARK: - AC-11 / AC-12b: Anzeige in der Sitzung

    /// Verhalten: Eine Uebung mit zwei Abschnitten zeigt "Abschnitt 1 von 2 · Muster", wechselt zu "Abschnitt 2 von 2",
    /// zaehlt "Runde x / y" des laufenden Abschnitts und laeuft ueber die Dauer von Abschnitt 1 hinaus weiter.
    func test_AC11_AC12b_sitzungZeigtAbschnittswechselUndLaeuftWeiter() throws {
        openNewPresetEditor()
        tapAddSection()
        setSection(1, inhale: 3, holdIn: 0, exhale: 3, holdOut: 0, rounds: 1)   // 6 s
        setSection(2, inhale: 2, holdIn: 0, exhale: 2, holdOut: 0, rounds: 3)   // 12 s
        saveEditor()

        // Start-Knopf in der Zeile der neuen Vorgabe
        let name = try XCTUnwrap(createdName)
        let title = app.staticTexts[name].firstMatch
        for _ in 0..<6 where !(title.exists && title.isHittable) { app.scrollViews.firstMatch.swipeUp() }
        XCTAssertTrue(title.isHittable, "Zeile \(name) nicht sichtbar")
        let rowY = title.frame.midY
        let start = app.buttons.matching(NSPredicate(format: "label == 'Start'")).allElementsBoundByIndex
            .first { $0.isHittable && abs($0.frame.midY - rowY) < 60 }
        try XCTUnwrap(start).tap()
        app.handleProgramStartHealthPrompts()

        let sectionLabel = element("atem.session.sectionLabel")
        XCTAssertTrue(sectionLabel.waitForExistence(timeout: 30), "Text 'Abschnitt n von m · Muster' fehlt in der Sitzung")
        XCTAssertTrue(text(of: sectionLabel).contains("Abschnitt 1 von 2"), "Erwartet 'Abschnitt 1 von 2', ist: \(text(of: sectionLabel))")
        XCTAssertTrue(text(of: sectionLabel).contains("3-0-3"), "Muster 3-0-3 fehlt: \(text(of: sectionLabel))")
        XCTAssertTrue(text(of: element("atem.session.roundLabel")).contains("1 / 1"),
                      "Runde 1 / 1 erwartet (Abschnitt 1 hat eine Runde): \(text(of: element("atem.session.roundLabel")))")

        // Wechsel zu Abschnitt 2
        let switched = NSPredicate(format: "label CONTAINS 'Abschnitt 2 von 2'")
        let switchedExp = XCTNSPredicateExpectation(predicate: switched, object: sectionLabel)
        XCTAssertEqual(XCTWaiter().wait(for: [switchedExp], timeout: 20), .completed, "Wechsel zu 'Abschnitt 2 von 2' bleibt aus")
        XCTAssertTrue(text(of: sectionLabel).contains("2-0-2"), "Muster 2-0-2 fehlt in Abschnitt 2: \(text(of: sectionLabel))")

        // AC-12b: die Sitzung laeuft nach Abschnitt 1 weiter; Runde 2 / 3 von Abschnitt 2 wird erreicht.
        let round2 = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS '2 / 3'"),
                                               object: element("atem.session.roundLabel"))
        XCTAssertEqual(XCTWaiter().wait(for: [round2], timeout: 20), .completed,
                       "Die Sitzung endet vor Abschnitt 2 (Runde 2 / 3 nie erreicht): \(text(of: element("atem.session.roundLabel")))")
        XCTAssertTrue(app.buttons["Beenden"].exists, "Sitzungskarte fehlt, obwohl Abschnitt 2 noch laeuft")
    }

    // MARK: - #163 (G3): Halten bis Tippen
    //  Spec: DOCS/specs/features/feature-163-atem-halten.md (AC-8, AC-9, AC-12).
    //  Kennungen: atem.editor.addHold, atem.session.holdTap, atem.session.holdTimer, atem.session.heldLabel.

    private func tapAddHold() {
        let add = element("atem.editor.addHold")
        scrollUntilHittable(add)
        add.tap()
    }

    /// Startet die zuletzt angelegte Vorgabe ueber den Start-Knopf in ihrer Zeile.
    private func startCreatedPreset() throws {
        let name = try XCTUnwrap(createdName)
        let title = app.staticTexts[name].firstMatch
        for _ in 0..<6 where !(title.exists && title.isHittable) { app.scrollViews.firstMatch.swipeUp() }
        XCTAssertTrue(title.isHittable, "Zeile \(name) nicht sichtbar")
        let rowY = title.frame.midY
        let start = app.buttons.matching(NSPredicate(format: "label == 'Start'")).allElementsBoundByIndex
            .first { $0.isHittable && abs($0.frame.midY - rowY) < 60 }
        try XCTUnwrap(start).tap()
        app.handleProgramStartHealthPrompts()
    }

    /// Wartet, bis die hochlaufende Haltezeit mindestens `0:02` zeigt (Fehltipp-Sperre sicher vorbei).
    private func waitUntilHoldTimerPastLock() {
        let timer = element("atem.session.holdTimer")
        XCTAssertTrue(timer.waitForExistence(timeout: 30), "Hochlaufende Zeit atem.session.holdTimer fehlt")
        func seconds(_ s: String) -> Int? {
            guard let r = s.range(of: #"\d+:\d{2}"#, options: .regularExpression) else { return nil }
            let parts = s[r].split(separator: ":")
            guard parts.count == 2, let m = Int(parts[0]), let sec = Int(parts[1]) else { return nil }
            return m * 60 + sec
        }
        let deadline = Date().addingTimeInterval(15)
        while Date() < deadline {
            if let s = seconds(text(of: timer)), s >= 2 { return }
            _ = XCTWaiter().wait(for: [XCTestExpectation()], timeout: 0.25)
        }
        XCTFail("Haltezeit laeuft nicht hoch: \(text(of: timer))")
    }

    /// Verhalten (AC-12): "＋ Halten bis Tippen" legt einen Halte-Abschnitt an; Zeile, Detail ohne Raeder, Gesamtdauer mit "Halten".
    func test_AC12_163_addHoldLegtHalteAbschnittAn() throws {
        openNewPresetEditor()
        tapAddHold()
        let row = element("atem.editor.section.2")
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Abschnittszeile 2 (Halten) fehlt")
        XCTAssertTrue(text(of: row).contains("Halten bis Tippen"), "Zeile traegt nicht 'Halten bis Tippen': \(text(of: row))")
        scrollUntilHittable(row)
        row.tap()
        XCTAssertTrue(element("atem.editor.section.2.remove").waitForExistence(timeout: 5), "'Abschnitt entfernen' fehlt im Halte-Detail")
        XCTAssertFalse(element("atem.editor.section.2.inhale").exists, "Halte-Abschnitt darf keine Raeder haben")
        let total = element("atem.editor.totalDuration")
        scrollUntilHittable(total)
        XCTAssertTrue(text(of: total).contains("Halten"), "Gesamtdauer zeigt kein '+ Halten': \(text(of: total))")
    }

    /// Verhalten (AC-12): Hoechstens fuenf Abschnitte inklusive Halte-Abschnitte; bei fuenf entfallen beide Hinzufuegen-Zeilen.
    func test_AC12_163_hoechstensFuenfAbschnitteMitHalten() throws {
        openNewPresetEditor()
        tapAddHold()
        tapAddHold()
        tapAddSection()
        tapAddHold()
        XCTAssertTrue(element("atem.editor.section.5").waitForExistence(timeout: 5), "Abschnitt 5 fehlt")
        XCTAssertFalse(element("atem.editor.section.6").exists, "Es darf keinen Abschnitt 6 geben")
        XCTAssertFalse(element("atem.editor.addHold").exists, "Bei fuenf Abschnitten muss '＋ Halten bis Tippen' entfallen")
        XCTAssertFalse(element("atem.editor.addSection").exists, "Bei fuenf Abschnitten muss '＋ Abschnitt hinzufügen' entfallen")
    }

    /// Verhalten (AC-12): "＋ Abschnitt hinzufügen" kopiert den letzten NORMALEN Abschnitt, nicht den Halte-Abschnitt.
    func test_AC12_163_addSectionKopiertLetztenNormalenAbschnitt() throws {
        openNewPresetEditor()
        tapAddHold()
        setSection(1, inhale: 3, holdIn: 0, exhale: 5, holdOut: 0, rounds: 2)
        tapAddSection()
        let row3 = element("atem.editor.section.3")
        XCTAssertTrue(row3.waitForExistence(timeout: 5), "Abschnittszeile 3 fehlt")
        XCTAssertTrue(text(of: row3).contains("3-0-5"), "Abschnitt 3 muss das Muster 3-0-5 von Abschnitt 1 kopieren: \(text(of: row3))")
        XCTAssertTrue(text(of: element("atem.editor.section.2")).contains("Halten bis Tippen"), "Abschnitt 2 bleibt der Halte-Abschnitt")
    }

    /// Verhalten (AC-16): Der letzte verbliebene Abschnitt (auch ein Halte-Abschnitt) hat keinen Knopf "Abschnitt entfernen".
    func test_AC16_163_letzterAbschnittOhneEntfernen() throws {
        openNewPresetEditor()
        tapAddHold()
        expandSectionIfNeeded(1)
        let remove1 = element("atem.editor.section.1.remove")
        scrollUntilHittable(remove1)
        remove1.tap()
        let row = element("atem.editor.section.1")
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Halte-Abschnitt bleibt als Abschnitt 1 stehen")
        XCTAssertTrue(text(of: row).contains("Halten bis Tippen"), "Verbliebener Abschnitt ist nicht der Halte-Abschnitt: \(text(of: row))")
        XCTAssertFalse(element("atem.editor.section.2").exists, "Es darf nur noch ein Abschnitt da sein")
        scrollUntilHittable(row)
        row.tap()
        // Verdeckte Elemente bleiben im Baum: Zaehlung ueber alle Treffer, nicht nur firstMatch.
        _ = XCTWaiter().wait(for: [XCTestExpectation()], timeout: 1)
        let removeButtons = app.descendants(matching: .any).matching(NSPredicate(format: "identifier ENDSWITH '.remove' OR label == 'Abschnitt entfernen'"))
        XCTAssertEqual(removeButtons.count, 0, "Beim letzten Abschnitt darf es keinen Knopf 'Abschnitt entfernen' geben")
        XCTAssertFalse(app.buttons["Abschnitt entfernen"].exists, "'Abschnitt entfernen' beim letzten Abschnitt vorhanden")
        saveEditor()
        // Erneut oeffnen
        let name = try XCTUnwrap(createdName)
        let title = app.staticTexts[name].firstMatch
        for _ in 0..<6 where !(title.exists && title.isHittable) { app.scrollViews.firstMatch.swipeUp() }
        let rowY = title.frame.midY
        let edit = editButton(belowTitleAt: rowY)
        try XCTUnwrap(edit).tap()
        XCTAssertTrue(element("atem.editor.section.1").waitForExistence(timeout: 10), "Gesicherter Halte-Abschnitt fehlt nach erneutem Oeffnen")
        XCTAssertTrue(text(of: element("atem.editor.section.1")).contains("Halten bis Tippen"))
        XCTAssertFalse(element("atem.editor.section.2").exists, "Nach erneutem Oeffnen darf genau ein Abschnitt da sein")
    }

    /// Verhalten (AC-17): Beginnt ein Atem mit Halten, zeigt die Vorgaben-Karte das normale Muster, nie "0-0-0-0".
    func test_AC17_163_karteBeiHalteAnfangZeigtNormalesMuster() throws {
        openNewPresetEditor()
        tapAddHold()
        setSection(1, inhale: 4, holdIn: 4, exhale: 4, holdOut: 4, rounds: 5)
        tapAddSection()
        expandSectionIfNeeded(1)
        let remove1 = element("atem.editor.section.1.remove")
        scrollUntilHittable(remove1)
        remove1.tap()
        XCTAssertTrue(text(of: element("atem.editor.section.1")).contains("Halten bis Tippen"), "Abschnitt 1 muss der Halte-Abschnitt sein")
        XCTAssertTrue(text(of: element("atem.editor.section.2")).contains("4-4-4-4"), "Abschnitt 2 muss das normale Muster sein")
        saveEditor()
        let name = try XCTUnwrap(createdName)
        let title = app.staticTexts[name].firstMatch
        for _ in 0..<6 where !(title.exists && title.isHittable) { app.scrollViews.firstMatch.swipeUp() }
        // Kartenzeile "Muster · Runden · ≈ Dauer" der soeben angelegten Vorgabe (Text kann als staticText oder in einem Karten-Element stehen).
        let cardLines = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'x · ≈'")).allElementsBoundByIndex
        let rowY = title.frame.midY
        let line = cardLines.min { abs($0.frame.midY - rowY) < abs($1.frame.midY - rowY) }
        let summary = try XCTUnwrap(line, "Keine Kartenzeile (Muster · Runden · Dauer) im Baum; Titel \(name) bei y=\(rowY)").label
        XCTAssertTrue(summary.contains("4-4-4-4 · 5x · ≈ 1:20 min"), "Kartenzeile zeigt nicht das normale Muster: \(summary)")
        XCTAssertFalse(summary.contains("0-0-0-0"), "Karte zeigt 0-0-0-0: \(summary)")
        XCTAssertFalse(summary.contains("0 sec"), "Karte zeigt ≈ 0 sec: \(summary)")
    }

    /// Verhalten (AC-8): In der Sitzung zeigt der Text "Luft anhalten", die Zeit laeuft hoch, ein Tipp nach der Sperre
    /// geht weiter und danach steht "Gehalten: m:ss" unter den Ringen.
    func test_AC8_163_sitzungHaltenZeigtZeitUndGehaltenNachTipp() throws {
        openNewPresetEditor()
        tapAddHold()
        tapAddSection()
        setSection(1, inhale: 1, holdIn: 0, exhale: 1, holdOut: 0, rounds: 1)
        setSection(3, inhale: 30, holdIn: 0, exhale: 30, holdOut: 0, rounds: 1)
        saveEditor()
        try startCreatedPreset()

        let label = element("atem.session.sectionLabel")
        XCTAssertTrue(label.waitForExistence(timeout: 30), "Abschnittstext fehlt")
        let holding = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS 'Luft anhalten'"), object: label)
        XCTAssertEqual(XCTWaiter().wait(for: [holding], timeout: 20), .completed, "Text 'Luft anhalten' fehlt: \(text(of: label))")
        XCTAssertTrue(text(of: label).contains("Abschnitt 2 von 3"), "Erwartet 'Abschnitt 2 von 3': \(text(of: label))")
        XCTAssertFalse(element("atem.session.heldLabel").exists, "'Gehalten:' darf vor dem Tipp nicht stehen")
        waitUntilHoldTimerPastLock()

        let tap = element("atem.session.holdTap")
        XCTAssertTrue(tap.waitForExistence(timeout: 5), "Tipp-Flaeche atem.session.holdTap fehlt")
        tap.tap()
        let held = element("atem.session.heldLabel")
        XCTAssertTrue(held.waitForExistence(timeout: 10), "'Gehalten: m:ss' erscheint nach dem Tipp nicht")
        XCTAssertTrue(text(of: held).contains("Gehalten:"), "Erwartet 'Gehalten: m:ss': \(text(of: held))")
        XCTAssertFalse(element("atem.session.holdTimer").exists, "Haltezeit darf nach dem Tipp nicht mehr hochlaufen")
        XCTAssertTrue(app.buttons["Beenden"].exists, "Uebung muss nach dem Tipp weiterlaufen (Abschnitt 3)")
    }

    /// Verhalten (AC-9): Ist das Halten der letzte Schritt, schliesst die Uebung sofort nach dem Tipp, ohne Ergebnisanzeige.
    func test_AC9_163_haltenAlsLetzterSchrittSchliesstSofort() throws {
        openNewPresetEditor()
        tapAddHold()
        setSection(1, inhale: 1, holdIn: 0, exhale: 1, holdOut: 0, rounds: 1)
        saveEditor()
        try startCreatedPreset()

        waitUntilHoldTimerPastLock()
        let tap = element("atem.session.holdTap")
        XCTAssertTrue(tap.waitForExistence(timeout: 5), "Tipp-Flaeche atem.session.holdTap fehlt")
        tap.tap()
        let closed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element("atem.session.holdTap"))
        XCTAssertEqual(XCTWaiter().wait(for: [closed], timeout: 10), .completed, "Uebung schliesst nach dem Tipp nicht")
        XCTAssertFalse(element("atem.session.heldLabel").exists, "Keine Ergebnisanzeige nach dem letzten Tipp erwartet")
        // #229 Runde 8: Im Testmodus haelt die App die Sitzung nach dem automatischen Ende noch 3 s offen (Runde 7,
        // AtemView.swift `Task.sleep(for: .seconds(3))`); deshalb auf das Verschwinden der Sitzungskarte warten.
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element("atem.session.end"))
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 8), .completed, "Sitzungskarte muss nach dem Tipp weg sein")
    }
}
