//
//  AtemKreisUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #164 (G4): Atem, atmender Kreis als Darstellung.
//  Spec: DOCS/specs/features/feature-164-atem-kreis.md (AC-7, AC-8, AC-9, AC-10, AC-11, AC-14).
//  Aufruf: ./Scripts/run-uitests.sh AtemKreisUITests/<testMethode>
//
//  Kennungen laut Spec: atem.editor.display (Segmente "Ringe" / "Kreis"), atem.session.circle,
//  atem.session.circleWord, atem.session.phaseRing, atem.session.phaseIcon; bestehend
//  atem.session.holdTap / holdTimer / heldLabel / roundLabel, atem.editor.addHold, atem.editor.section.<n>.*.
//  Hilfen aus AtemSectionsUITests minimal kopiert (dort private).
//

import XCTest

final class AtemKreisUITests: XCTestCase {
    var app: XCUIApplication!
    private var createdName: String?

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["enable-testing", "uitest-reset-store"]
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

    private func text(of el: XCUIElement) -> String {
        el.label + " " + ((el.value as? String) ?? "")
    }

    /// Wartet, bis Beschriftung oder Wert des Elements `part` enthalten (Wortlaut aus dem Katalog, nie fest).
    private func waitForText(_ el: XCUIElement, _ part: String, timeout: TimeInterval) -> Bool {
        let predicate = NSPredicate { _, _ in self.text(of: el).contains(part) }
        return XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: nil)], timeout: timeout) == .completed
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
                        b.tap(); handled = true; break
                    }
                }
                if handled { break }
            }
            if !handled { return }
        }
    }

    private func scrollUntilHittable(_ el: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        _ = el.waitForExistence(timeout: 20)
        for _ in 0..<12 where !el.isHittable { app.swipeUp() }
        XCTAssertTrue(el.isHittable, "Element \(el.identifier) \(el.label) nicht antippbar", file: file, line: line)
    }

    private func clearAndType(_ field: XCUIElement, _ text: String) {
        field.tap()
        if let current = field.value as? String, !current.isEmpty, current != field.placeholderValue {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
        }
        field.typeText(text)
    }

    private func openNewPresetEditor() {
        let name = "Kreis \(Int(Date().timeIntervalSince1970) % 100000)"
        createdName = name
        let bar = app.tabBars.firstMatch
        XCTAssertTrue(bar.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        app.tabBars.buttons.element(boundBy: 0).tap()
        let add = app.buttons["atem.list.add"]
        scrollUntilHittable(add)
        add.tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 15), "Namensfeld im Atem-Editor fehlt")
        clearAndType(field, name)
        field.typeText("\n")
    }

    /// Segmente des Umschalters "Darstellung": Position statt Text (0 = Ringe, 1 = Kreis).
    private enum Display: Int { case ringe = 0, kreis = 1 }

    /// Waehlt im Umschalter "Darstellung" das Segment an dieser Position.
    private func chooseDisplay(_ display: Display) {
        let picker = element("atem.editor.display")
        scrollUntilHittable(picker)
        let segment = picker.buttons.element(boundBy: display.rawValue)
        XCTAssertTrue(segment.waitForExistence(timeout: 5), "Segment \(display) fehlt im Umschalter atem.editor.display")
        segment.tap()
    }

    private func saveEditor() {
        let save = app.buttons["atem.editor.save"]
        XCTAssertTrue(save.waitForExistence(timeout: 10), "Speichern fehlt im Atem-Editor")
        save.tap()
        if let name = createdName {
            XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 10), "Neue Atemuebung \(name) nicht in der Liste")
        }
    }

    private func startCreatedPreset() throws {
        let name = try XCTUnwrap(createdName)
        let title = app.staticTexts[name].firstMatch
        for _ in 0..<6 where !(title.exists && title.isHittable) { app.scrollViews.firstMatch.swipeUp() }
        XCTAssertTrue(title.isHittable, "Zeile \(name) nicht sichtbar")
        let rowY = title.frame.midY
        let start = app.buttons["atem.row.\(name).start"]
        XCTAssertTrue(start.isHittable, "Start-Knopf von \(name) nicht antippbar (Zeile bei \(rowY))")
        start.tap()
        app.handleProgramStartHealthPrompts()
    }

    private func editButton(belowTitleAt rowY: CGFloat) -> XCUIElement? {
        app.buttons.matching(identifier: "Bearbeiten").allElementsBoundByIndex
            .filter { $0.isHittable && $0.frame.midY > rowY && $0.frame.midY - rowY < 150 }
            .min { $0.frame.midY < $1.frame.midY }
    }

    private func setWheel(_ id: String, to value: Int) {
        let host = element(id)
        scrollUntilHittable(host)
        let wheel = host.elementType == .pickerWheel ? host : host.pickerWheels.firstMatch
        XCTAssertTrue(wheel.waitForExistence(timeout: 5), "Rad \(id) fehlt")
        wheel.adjust(toPickerWheelValue: String(value))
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

    private func setSection(_ n: Int, inhale: Int, holdIn: Int, exhale: Int, holdOut: Int, rounds: Int) {
        expandSectionIfNeeded(n)
        setWheel("atem.editor.section.\(n).inhale", to: inhale)
        setWheel("atem.editor.section.\(n).holdIn", to: holdIn)
        setWheel("atem.editor.section.\(n).exhale", to: exhale)
        setWheel("atem.editor.section.\(n).holdOut", to: holdOut)
        setWheel("atem.editor.section.\(n).rounds", to: rounds)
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

    private func cleanUpCreatedPreset() {
        guard let name = createdName, app.state == .runningForeground else { return }
        if app.buttons["atem.editor.cancel"].exists { app.buttons["atem.editor.cancel"].tap() }
        if app.buttons["atem.session.end"].exists { app.buttons["atem.session.end"].tap(); dismissSystemAlertsIfAny() }
        let title = app.staticTexts[name].firstMatch
        guard title.waitForExistence(timeout: 3), title.isHittable else { return }
        let edit = editButton(belowTitleAt: title.frame.midY)
        edit?.tap()
        let delete = app.buttons["atem.editor.delete"]
        if delete.waitForExistence(timeout: 5) {
            for _ in 0..<10 where !delete.isHittable { app.swipeUp() }
            if delete.isHittable { app.tapDeleteConfirmingIfAsked(delete) }
        }
    }

    // MARK: - AC-7 / AC-8 Editor

    /// Verhalten: Der Editor zeigt "Darstellung" mit Umschalter "Ringe | Kreis"; vorgewaehlt ist "Ringe".
    func test_AC7_editorZeigtDarstellungMitRingeVorgewaehlt() throws {
        openNewPresetEditor()
        let picker = element("atem.editor.display")
        scrollUntilHittable(picker)
        let ringe = picker.buttons.element(boundBy: Display.ringe.rawValue), kreis = picker.buttons.element(boundBy: Display.kreis.rawValue)
        XCTAssertTrue(ringe.waitForExistence(timeout: 5), "Segment 'Ringe' fehlt")
        XCTAssertTrue(kreis.exists, "Segment 'Kreis' fehlt")
        XCTAssertTrue(ringe.isSelected, "'Ringe' muss vorgewaehlt sein")
        XCTAssertFalse(kreis.isSelected, "'Kreis' darf nicht vorgewaehlt sein")
    }

    /// Verhalten: Wer "Kreis" waehlt und sichert, findet "Kreis" beim erneuten Oeffnen gewaehlt.
    func test_AC8_kreisBleibtNachSichernUndErneutemOeffnenGewaehlt() throws {
        openNewPresetEditor()
        chooseDisplay(.kreis)
        XCTAssertTrue(element("atem.editor.display").buttons.element(boundBy: Display.kreis.rawValue).isSelected, "'Kreis' nach dem Tippen nicht gewaehlt")
        saveEditor()
        let name = try XCTUnwrap(createdName)
        let title = app.staticTexts[name].firstMatch
        for _ in 0..<6 where !(title.exists && title.isHittable) { app.scrollViews.firstMatch.swipeUp() }
        let edit = editButton(belowTitleAt: title.frame.midY)
        try XCTUnwrap(edit).tap()
        let picker = element("atem.editor.display")
        XCTAssertTrue(picker.waitForExistence(timeout: 10), "Umschalter fehlt nach erneutem Oeffnen")
        scrollUntilHittable(picker)
        XCTAssertTrue(picker.buttons.element(boundBy: Display.kreis.rawValue).isSelected, "'Kreis' ist nach erneutem Oeffnen nicht gewaehlt")
        XCTAssertFalse(picker.buttons.element(boundBy: Display.ringe.rawValue).isSelected)
    }

    // MARK: - AC-9 / AC-11 Sitzung im Kreis-Modus

    /// Verhalten: Im Kreis-Modus gibt es den Kreis und den Sitzungsring-Text, aber weder inneren Phasenring noch Pfeil.
    func test_AC9_sitzungKreisZeigtKreisOhnePhasenringUndPfeil() throws {
        openNewPresetEditor()
        chooseDisplay(.kreis)
        saveEditor()
        try startCreatedPreset()
        XCTAssertTrue(element("atem.session.circle").waitForExistence(timeout: 30), "Kreis atem.session.circle fehlt in der Sitzung")
        XCTAssertTrue(element("atem.session.roundLabel").exists, "'Runde x / y' fehlt im Kreis-Modus")
        XCTAssertFalse(element("atem.session.phaseRing").exists, "Innerer Phasenring darf im Kreis-Modus nicht da sein")
        XCTAssertFalse(element("atem.session.phaseIcon").exists, "Pfeil darf im Kreis-Modus nicht da sein")
    }

    /// Verhalten: In der Kreismitte steht erst "Einatmen", danach "Ausatmen".
    func test_AC11_kreismitteZeigtEinatmenUndAusatmen() throws {
        openNewPresetEditor()
        chooseDisplay(.kreis)
        saveEditor()
        try startCreatedPreset()
        let word = element("atem.session.circleWord")
        XCTAssertTrue(word.waitForExistence(timeout: 30), "Phasenwort atem.session.circleWord fehlt")
        XCTAssertTrue(waitForText(word, UITestCatalog.text("Inhale"), timeout: 20), "Erwartet 'Einatmen', ist: \(text(of: word))")
        XCTAssertTrue(waitForText(word, UITestCatalog.text("Exhale"), timeout: 20), "Erwartet 'Ausatmen', ist: \(text(of: word))")
    }

    // MARK: - AC-10 Sitzung im Ringe-Modus

    /// Verhalten: Im Ringe-Modus gibt es keinen Kreis, aber Phasenring und Pfeil wie heute.
    func test_AC10_sitzungRingeZeigtPhasenringUndPfeilOhneKreis() throws {
        openNewPresetEditor()
        saveEditor()
        try startCreatedPreset()
        XCTAssertTrue(element("atem.session.roundLabel").waitForExistence(timeout: 30), "Sitzung startet nicht")
        XCTAssertTrue(element("atem.session.phaseRing").waitForExistence(timeout: 5), "Phasenring atem.session.phaseRing fehlt im Ringe-Modus")
        XCTAssertTrue(element("atem.session.phaseIcon").exists, "Pfeil atem.session.phaseIcon fehlt im Ringe-Modus")
        XCTAssertFalse(element("atem.session.circle").exists, "Kreis darf im Ringe-Modus nicht da sein")
    }

    // MARK: - AC-14 Halten bis Tippen im Kreis

    /// Verhalten: Kreis-Modus mit "Halten bis Tippen": Halte-Uhr da, nach der Sperre beendet ein Tipp das Halten, "Gehalten: m:ss" erscheint.
    func test_AC14_kreisMitHaltenBisTippen() throws {
        openNewPresetEditor()
        chooseDisplay(.kreis)
        let add = element("atem.editor.addHold")
        scrollUntilHittable(add)
        add.tap()
        tapAddSection()
        setSection(1, inhale: 1, holdIn: 0, exhale: 1, holdOut: 0, rounds: 1)
        setSection(3, inhale: 30, holdIn: 0, exhale: 30, holdOut: 0, rounds: 1)
        saveEditor()
        try startCreatedPreset()

        let timer = element("atem.session.holdTimer")
        XCTAssertTrue(timer.waitForExistence(timeout: 30), "Halte-Uhr atem.session.holdTimer fehlt im Kreis-Modus")
        XCTAssertTrue(element("atem.session.circle").exists, "Kreis fehlt waehrend des Haltens")
        // Validierungsbefund: Halte-Uhr muss lesbar IM kleinen Kreis liegen, nicht darueber hinausragen
        let circleFrame = element("atem.session.circle").frame
        XCTAssertTrue(circleFrame.contains(timer.frame),
                      "Halte-Uhr \(timer.frame) ragt aus dem Kreis \(circleFrame)")
        // Validierungsbefund F001: Hinweis "Tippen zum Beenden" liegt unter dem kleinen Kreis, nicht darin
        let hint = element("atem.session.holdHint")
        XCTAssertTrue(hint.waitForExistence(timeout: 5), "Hinweis atem.session.holdHint fehlt im Kreis-Modus")
        XCTAssertGreaterThanOrEqual(hint.frame.minY, circleFrame.maxY,
                                    "Hinweis \(hint.frame) liegt nicht unter dem Kreis \(circleFrame)")
        waitUntilHoldTimerPastLock()
        let tap = element("atem.session.holdTap")
        XCTAssertTrue(tap.waitForExistence(timeout: 5), "Tipp-Flaeche atem.session.holdTap fehlt")
        tap.tap()
        let held = element("atem.session.heldLabel")
        XCTAssertTrue(held.waitForExistence(timeout: 10), "'Gehalten: m:ss' erscheint nach dem Tipp nicht")
        XCTAssertTrue(text(of: held).contains(UITestCatalog.text("Held: %@", "").trimmingCharacters(in: .whitespaces)), "Erwartet 'Gehalten: m:ss': \(text(of: held))")
        XCTAssertFalse(element("atem.session.holdTimer").exists, "Haltezeit darf nach dem Tipp nicht mehr hochlaufen")
        XCTAssertTrue(app.buttons["atem.session.end"].exists, "Uebung muss nach dem Tipp weiterlaufen (Abschnitt 3)")
    }
}
