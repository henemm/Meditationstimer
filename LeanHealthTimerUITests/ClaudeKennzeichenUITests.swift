//
//  ClaudeKennzeichenUITests.swift
//  LeanHealthTimerUITests
//
//  Gelieferte Bausteine sehen aus wie eigene (#149): kein Hinweis "von Claude"; Info zeigt "Empfohlene Anwendung".
//  Spec: DOCS/specs/features/feature-149-kein-claude-hinweis.md (AC-1 bis AC-7, AC-10, AC-13); Alt: #51 Schnitt 3.
//  Aufruf: ./Scripts/run-uitests.sh ClaudeKennzeichenUITests/<Methode>
//
//  Lieferung ueber den DEBUG-Testeinstieg (`uitest-claude-apply`, `UITEST_CLAUDE_DELIVERY`), Muster wie
//  ClaudeSpeichernUITests. Alle Bausteine tragen eindeutige ASCII-Namen; der Teardown nimmt sie zurueck
//  (Paket bzw. itemId) und loescht von Henning geaenderte Programme im Editor.
//

import XCTest

final class ClaudeKennzeichenUITests: XCTestCase {
    var app: XCUIApplication!
    private var withdrawals: [String] = []
    private var editedProgramNames: [String] = []

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        if !editedProgramNames.isEmpty {
            if app.state != .notRunning { app.terminate() }
            launch()
            openTab(1)
            for name in editedProgramNames {
                let edit = element("workout.programRow.\(name).edit")
                guard edit.waitForExistence(timeout: 8) else { continue }
                for _ in 0..<10 where !edit.isHittable { app.swipeUp() }
                edit.tap()
                let delete = app.buttons["Löschen"]
                // Loeschen liegt am Formularende (Lazy-Liste): erst hinscrollen, sonst bleibt das Programm stehen und
                // die Ruecknahme des Pakets scheitert (CHANGED_ON_IPHONE); die gelieferte Uebung bliebe in der Auswahl (#141).
                for _ in 0..<6 where !(delete.exists && delete.isHittable) { app.swipeUp() }
                if delete.waitForExistence(timeout: 8) { app.tapDeleteConfirmingIfAsked(delete) }
            }
            app.terminate()
            editedProgramNames = []
        }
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
        var package: String { "claude.uitest-kz-\(suffix)" }
        var packageName: String { "UITest Paket \(suffix)" }
        var program: String { "UITest KZ Prog \(suffix)" }
        var breath: String { "UITest KZ Atem \(suffix)" }
        var exercise: String { "UITest KZ Uebung \(suffix)" }
        var why: String { "Warum-Text \(suffix) fuer den Ruecken" }
        var effectText: String { "Wirkung \(suffix) staerkt den Rumpf" }
        var instructionsText: String { "Ausfuehrung \(suffix) langsam und kontrolliert" }
    }

    private func makeNames() -> Names { Names(suffix: String(UUID().uuidString.prefix(6)).lowercased()) }

    private func json(_ object: [String: Any]) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: object), as: UTF8.self)
    }

    private func envelope(_ items: [[String: Any]], why: String, package: [String: Any]?) -> String {
        var object: [String: Any] = ["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(),
                                     "source": "claude", "createdAt": "2026-11-13T10:15:00Z", "why": why, "items": items]
        if let package { object["package"] = package }
        return json(object)
    }

    private func withdrawalJSON(_ key: String, _ value: String) -> String {
        json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-11-14T10:15:00Z", "why": "UI-Test Ruecknahme",
              "items": [["kind": "withdrawal", key: value]]])
    }

    private func programItem(_ names: Names, exerciseId: String = "builtin.planke") -> [String: Any] {
        ["kind": "program", "itemId": "claude.uitest-kz-prog-\(names.suffix)", "revision": 1, "name": names.program,
         "symbol": "💪", "rounds": 2, "steps": [["exerciseId": exerciseId, "workSeconds": 30, "restSeconds": 10]]]
    }

    private func breathItem(_ names: Names, description: String?) -> [String: Any] {
        var item: [String: Any] = ["kind": "breath", "itemId": "claude.uitest-kz-atem-\(names.suffix)", "revision": 1,
                                   "name": names.breath, "symbol": "🌙", "inhaleSeconds": 4, "holdInSeconds": 2,
                                   "exhaleSeconds": 6, "holdOutSeconds": 0, "rounds": 10]
        if let description { item["description"] = description }
        return item
    }

    /// Paket mit Programm und Atemuebung (Form von package-mixed.json), Rücknahme per Paket.
    private func mixedDelivery(_ names: Names) -> String {
        withdrawals.append(withdrawalJSON("packageId", names.package))
        return envelope([programItem(names), breathItem(names, description: "Ruhige Atmung am Abend.")], why: names.why,
                        package: ["packageId": names.package, "name": names.packageName])
    }

    /// Paket mit gelieferter Uebung und einem Programm, dessen Schritt sie nutzt.
    private func exerciseDelivery(_ names: Names) -> String {
        withdrawals.append(withdrawalJSON("packageId", names.package))
        let exId = "claude.uitest-kz-ex-\(names.suffix)"
        let exercise: [String: Any] = ["kind": "exercise", "itemId": exId, "revision": 1, "name": names.exercise,
                                       "category": "core", "effect": names.effectText, "instructions": names.instructionsText]
        return envelope([exercise, programItem(names, exerciseId: exId)], why: names.why,
                        package: ["packageId": names.package, "name": names.packageName])
    }

    /// Nur eine Atemuebung ohne Beschreibung und ohne Paket (Form von breath-minimal.json), Rücknahme per itemId.
    private func minimalBreathDelivery(_ names: Names) -> String {
        withdrawals.append(withdrawalJSON("itemId", "claude.uitest-kz-atem-\(names.suffix)"))
        return envelope([breathItem(names, description: nil)], why: "", package: nil)
    }

    // MARK: - Start und Tabs

    private func launch(delivery: String? = nil, language: String = "de", locale: String = "de_DE") {
        app.launchArguments = ["enable-testing", "-AppleLanguages", "(\(language))", "-AppleLocale", locale]
        app.launchEnvironment = [:]
        if let delivery {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery
        }
        app.launch()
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

    /// Tabs haben keine Kennung: positionsbasiert (0 = Meditation/Atem, 1 = Workout).
    private func openTab(_ index: Int) {
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        XCTAssertEqual(app.tabBars.buttons.count, 4, "Erwartet 4 Tabs")
        app.tabBars.buttons.element(boundBy: index).tap()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// Wartet auf das Element, scrollt es ins Bild und prueft, dass es antippbar (sichtbar) ist.
    private func scrollUntilHittable(_ el: XCUIElement, _ what: String) {
        XCTAssertTrue(el.waitForExistence(timeout: 20), "\(what) fehlt")
        for _ in 0..<10 where !el.isHittable { app.swipeUp() }
        if !el.isHittable { for _ in 0..<10 where !el.isHittable { app.swipeDown() } }
        XCTAssertTrue(el.isHittable, "\(what) nicht sichtbar/antippbar")
    }

    private func waitUntilGone(_ el: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: el)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    /// Vorbedingung: die Lieferung wurde angenommen, der Baustein steht mit seinem Namen in der Liste.
    /// Sichert, dass ein RED an fehlender Kapsel/Info liegt und nicht an einer abgelehnten Lieferung.
    private func assertDelivered(_ name: String) {
        scrollUntilHittable(app.staticTexts[name].firstMatch, "Gelieferter Baustein \(name) (Lieferung angenommen?)")
    }

    // MARK: - Pruefungen (#149: kein Herkunftshinweis)

    /// Zaehlt Elemente im ganzen Baum, deren Beschriftung einen Herkunftshinweis traegt (DE oder EN, ohne Ausnahme).
    private func claudeHintCount() -> Int {
        app.descendants(matching: .any).matching(NSPredicate(
            format: "label CONTAINS[c] 'von Claude' OR label CONTAINS[c] 'from Claude'")).count
    }

    private func assertNoClaudeHint(_ context: String) {
        XCTAssertEqual(claudeHintCount(), 0, "\(context): kein Hinweis 'von Claude'/'from Claude' erwartet")
    }

    /// Info-Blatt ohne Herkunft: Ueberschrift "Empfohlene Anwendung", optional der Warum-Text von Claude;
    /// kein Abschnitt "Von Claude", keine Ueberschrift "Warum", kein Paketname, kein Lieferdatum.
    private func assertInfoSheet(heading: String = "Empfohlene Anwendung", why: String?, package: String? = nil,
                                 hiddenHeadings: [String] = ["Von Claude", "Warum"]) {
        scrollUntilHittable(app.staticTexts[heading], "Ueberschrift \(heading)")
        if let why {
            let text = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", why)).firstMatch
            scrollUntilHittable(text, "Warum-Text von Claude unter \(heading)")
        }
        for hidden in hiddenHeadings {
            XCTAssertFalse(app.staticTexts[hidden].exists, "Ueberschrift '\(hidden)' darf es nicht mehr geben")
        }
        XCTAssertFalse(element("claudeOrigin.deliveredAt").exists, "Zeile 'Geliefert am' darf es nicht mehr geben")
        XCTAssertFalse(element("claudeOrigin.package").exists, "Paketzeile darf es nicht mehr geben")
        XCTAssertFalse(element("claudeOrigin.why").exists, "Abschnitt 'Von Claude' mit Warum darf es nicht mehr geben")
        if let package {
            XCTAssertEqual(app.descendants(matching: .any).matching(NSPredicate(
                format: "label CONTAINS %@", package)).count, 0, "Paketname darf nirgends stehen")
        }
        assertNoClaudeHint("Info-Blatt")
    }

    // MARK: - AC-2 und AC-5

    /// Verhalten: Ein geliefertes Programm sieht aus wie ein eigenes (keine Kapsel); die Info zeigt Claudes Begruendung
    /// unter "Empfohlene Anwendung", ohne "Von Claude", "Warum", Paketname oder Lieferdatum.
    func testWorkoutRowHasNoBadgeAndInfoShowsWhy() throws {
        let names = makeNames()
        launch(delivery: mixedDelivery(names))
        openTab(1)
        assertDelivered(names.program)
        let info = element("workout.programRow.\(names.program).info")
        scrollUntilHittable(info, "Info-Knopf der Programmzeile")
        XCTAssertFalse(element("workout.programRow.\(names.program).claudeBadge").exists, "Programmzeile traegt noch eine Kapsel")
        assertNoClaudeHint("Programm-Liste")
        info.tap()
        assertInfoSheet(why: names.why, package: names.packageName)
    }

    /// Verhalten: Eingebaute Programme tragen keine Kapsel, das gelieferte daneben ebenfalls nicht.
    func testBuiltinProgramHasNoClaudeBadge() throws {
        let names = makeNames()
        launch(delivery: mixedDelivery(names))
        openTab(1)
        assertDelivered(names.program)
        scrollUntilHittable(element("workout.programRow.\(names.program).edit"), "Zeile des gelieferten Programms")
        XCTAssertFalse(element("workout.programRow.\(names.program).claudeBadge").exists, "Gelieferte Zeile traegt eine Kapsel")
        for builtin in ["Tabata Classic", "Core Circuit", "Full Body Burn", "Quick Burn"] {
            scrollUntilHittable(element("workout.programRow.\(builtin).edit"), "Zeile \(builtin)")
            XCTAssertFalse(element("workout.programRow.\(builtin).claudeBadge").exists, "Eingebautes Programm \(builtin) darf keine Kapsel tragen")
        }
    }

    // MARK: - AC-1 und AC-4

    /// Verhalten: Eine gelieferte Atemuebung sieht aus wie eine eigene (kein "von Claude", kein "angepasst");
    /// ihre Info zeigt Claudes Begruendung unter "Empfohlene Anwendung".
    func testBreathRowHasNoBadgeAndInfoShowsWhy() throws {
        let names = makeNames()
        launch(delivery: mixedDelivery(names))
        openTab(0)
        assertDelivered(names.breath)
        let info = element("atem.row.\(names.breath).info")
        scrollUntilHittable(info, "Info-Knopf der Atem-Zeile")
        XCTAssertFalse(element("atem.row.\(names.breath).claudeBadge").exists, "Atem-Zeile traegt noch eine Kapsel")
        let angepasst = app.descendants(matching: .any).matching(NSPredicate(
            format: "label CONTAINS[c] 'angepasst' AND identifier BEGINSWITH 'atem.row.'"))
        XCTAssertEqual(angepasst.count, 0, "Atem-Zeile darf kein 'angepasst' tragen")
        assertNoClaudeHint("Atem-Liste")
        info.tap()
        assertInfoSheet(why: names.why, package: names.packageName)
    }

    // MARK: - AC-6

    /// Verhalten: Auch eine Atemuebung ohne Beschreibung und ohne Paket hat einen Info-Knopf; das Blatt zeigt
    /// "Empfohlene Anwendung" mit dem Standardtext wie bei eigenen Eintraegen (leeres why, AC-6),
    /// aber keinen Abschnitt "Von Claude" und kein "Warum".
    func testBreathMinimalDeliveryStillHasInfoButton() throws {
        let names = makeNames()
        launch(delivery: minimalBreathDelivery(names))
        openTab(0)
        assertDelivered(names.breath)
        let info = element("atem.row.\(names.breath).info")
        scrollUntilHittable(info, "Info-Knopf der Atem-Zeile ohne Beschreibung")
        info.tap()
        assertInfoSheet(why: "Regelmäßiges Üben für beste Ergebnisse.")
    }

    // MARK: - AC-10

    /// Verhalten: Beim ersten Antippen der Info einer gelieferten Uebung zeigt das Blatt ihre Texte und die Kategorie,
    /// aber keine Zeile "Von Claude geliefert am"; nicht "Uebungsinformationen nicht verfuegbar".
    func testClaudeExerciseInfoShowsTextsOnFirstTap() throws {
        let names = makeNames()
        launch(delivery: exerciseDelivery(names))
        openTab(1)
        assertDelivered(names.program)
        let info = element("workout.programRow.\(names.program).info")
        scrollUntilHittable(info, "Info-Knopf der Programmzeile")
        info.tap()
        let stepInfo = app.descendants(matching: .any).matching(NSPredicate(
            format: "label CONTAINS %@", names.exercise)).firstMatch
        scrollUntilHittable(stepInfo, "Schritt-Zeile mit der gelieferten Uebung im Programm-Info")
        stepInfo.tap()
        let effect = element("exerciseDetail.effect")
        XCTAssertTrue(effect.waitForExistence(timeout: 10), "Wirkungstext fehlt beim ersten Tippen")
        XCTAssertTrue(effect.label.contains(names.effectText), "Wirkung falsch: \(effect.label)")
        let instructions = element("exerciseDetail.instructions")
        XCTAssertTrue(instructions.waitForExistence(timeout: 10), "Ausfuehrungstext fehlt")
        XCTAssertTrue(instructions.label.contains(names.instructionsText), "Ausfuehrung falsch: \(instructions.label)")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'core'")).firstMatch.exists, "Kategorie fehlt")
        XCTAssertFalse(element("exerciseDetail.claudeOrigin").exists, "Zeile 'Von Claude geliefert am' darf es nicht mehr geben")
        assertNoClaudeHint("Uebungsdetail")
        XCTAssertFalse(app.staticTexts["Übungsinformationen nicht verfügbar"].exists, "Fallback 'nicht verfuegbar' darf nicht erscheinen")
    }

    // MARK: - AC-3

    /// Verhalten: Nach dem Umbenennen und Speichern im Editor steht an der Programmzeile weder "von Claude"
    /// noch "angepasst"; vorher ebenfalls nicht.
    func testEditedClaudeProgramHasNoAngepasst() throws {
        let names = makeNames()
        let henning = "KZ Henning Fassung \(names.suffix.uppercased())"
        editedProgramNames.append(henning)
        launch(delivery: mixedDelivery(names))
        openTab(1)
        assertDelivered(names.program)
        let edit = element("workout.programRow.\(names.program).edit")
        scrollUntilHittable(edit, "Bearbeiten-Knopf")
        assertNoClaudeHint("Vor dem Bearbeiten")
        edit.tap()
        let field = app.textFields["Name"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10), "Namensfeld im Programm-Editor fehlt")
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: ((field.value as? String) ?? "").count))
        field.typeText(henning)
        let save = element("workout.setEditor.save")
        XCTAssertTrue(save.isHittable, "Speichern nicht antippbar")
        save.tap()
        XCTAssertTrue(waitUntilGone(save), "Programm-Editor schliesst nicht")
        scrollUntilHittable(element("workout.programRow.\(henning).edit"), "Programmzeile nach dem Bearbeiten")
        XCTAssertFalse(element("workout.programRow.\(henning).claudeBadge").exists, "Kapsel nach dem Bearbeiten")
        let angepasst = app.descendants(matching: .any).matching(NSPredicate(
            format: "label CONTAINS[c] 'angepasst' AND identifier BEGINSWITH 'workout.programRow.'"))
        XCTAssertEqual(angepasst.count, 0, "Programmzeile darf kein 'angepasst' tragen")
        assertNoClaudeHint("Nach dem Bearbeiten")
    }

    // MARK: - AC-1, AC-2, AC-13

    /// Verhalten: Mit englischer Geraetesprache steht in Atem- und Workout-Liste nirgends "from Claude" (oder
    /// "von Claude"); die Info zeigt "Recommended Application" mit Claudes Text, ohne "From Claude".
    func testNoClaudeHintInEnglish() throws {
        let names = makeNames()
        launch(delivery: mixedDelivery(names), language: "en", locale: "en_US")
        openTab(0)
        assertDelivered(names.breath)
        assertNoClaudeHint("Atem-Liste (EN)")
        openTab(1)
        assertDelivered(names.program)
        let info = element("workout.programRow.\(names.program).info")
        scrollUntilHittable(info, "Info-Knopf")
        XCTAssertFalse(element("workout.programRow.\(names.program).claudeBadge").exists, "Kapsel in englischer App")
        assertNoClaudeHint("Workout-Liste (EN)")
        info.tap()
        assertInfoSheet(heading: "Recommended Application", why: names.why, package: names.packageName,
                        hiddenHeadings: ["From Claude", "Von Claude", "FROM CLAUDE"])
    }
}
