//
//  ClaudeUebungsauswahlUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #141: Von Claude gelieferte Uebungen in der Uebungsauswahl des Schritt-Editors.
//  Spec: DOCS/specs/features/feature-141-claude-uebungen-auswahl.md (AC-7 bis AC-13);
//  seit #149 ohne Zusatz "von Claude" (DOCS/specs/features/feature-149-kein-claude-hinweis.md, AC-8, AC-9, AC-13).
//  Aufruf: ./Scripts/run-uitests.sh ClaudeUebungsauswahlUITests/<Methode>
//
//  Lieferweg wie ClaudeSpeichernUITests: Startargument `uitest-claude-apply` + `UITEST_CLAUDE_DELIVERY`.
//  Die gelieferte Uebung heisst "Aaa UITest Uebung <suffix>" und steht damit alphabetisch direkt vor der ersten
//  Katalogzeile (Standardauswahl neuer Schritte): das Menue legt nur Eintraege rund um die Auswahl im
//  Zugaenglichkeitsbaum an. Programme/Uebungen bleiben im Simulator; der Teardown nimmt Pakete zurueck und loescht
//  von Henning geaenderte Programme.
//
//  #234 (D9): ohne erzwungene Sprache, Suche nur ueber Kennungen. Die Abwesenheit eines Herkunftshinweises prueft die
//  Oberflaeche ueber die Abwesenheit der Kennungen (`claudeOrigin.*`, `.claudeBadge`); den Wortlaut je Sprache
//  ("von Claude"/"from Claude", englische Fassung des Eintrags) prueft LeanHealthTimerTests/WorkoutSpracheTests.swift.
//
//  #247 (AC-7): Faelle mit bestehendem Schritt auf der gelieferten Uebung speisen Uebung und Programm aus den Paaren
//  `zusatz-s1-uebung-wandengel` und `zusatz-s1-programm-eigene-uebung` ueber `ChainDelivery` ein (zwei Lieferungen
//  nacheinander, wie der Dienst sie erzeugt). Die Menue-Faelle bleiben bei `delivery()`, obwohl es seit #252 Paare mit
//  package gibt (`zusatz-s1-paket-*`): Sie brauchen Paket und Kennungen mit Zufallsendung je Lauf (Ruecknahme im Teardown);
//  zudem braucht das Menue den Namen "Aaa UITest Uebung …" (steht nur so im Baum, s. oben).
//

import XCTest

final class ClaudeUebungsauswahlUITests: XCTestCase {
    var app: XCUIApplication!
    private var packageIds: [String] = []
    /// #247 AC-7: aus Paaren gelieferte Kennungen, im Teardown per itemId zurueckgenommen.
    private var pairItemIds: [String] = []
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
                let edit = element(programEditId(name))
                guard edit.waitForExistence(timeout: 8) else { continue }
                for _ in 0..<10 where !edit.isHittable { app.swipeUp() }
                edit.tap()
                let delete = element("workout.setEditor.delete")
                // Loeschen liegt am Formularende (Lazy-Liste): erst hinscrollen, sonst bleibt das Programm stehen und
                // die Ruecknahme des Pakets scheitert (CHANGED_ON_IPHONE); die gelieferte Uebung bliebe in der Auswahl (#141).
                for _ in 0..<6 where !(delete.exists && delete.isHittable) { app.swipeUp() }
                if delete.waitForExistence(timeout: 8) { app.tapDeleteConfirmingIfAsked(delete) }
            }
            app.terminate()
            editedProgramNames = []
        }
        for id in packageIds {
            if app.state != .notRunning { app.terminate() }
            launch(delivery: withdrawalJSON(packageId: id))
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
        }
        packageIds = []
        for id in pairItemIds {
            if app.state != .notRunning { app.terminate() }
            launch(delivery: withdrawalJSON(itemId: id))
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
        }
        pairItemIds = []
        super.tearDown()
    }

    // MARK: - Lieferungen

    private struct Names {
        let suffix: String
        let package: String
        var program: String { "UITest Prog \(suffix)" }
        var exercise: String { "Aaa UITest Uebung \(suffix)" }
        var exerciseId: String { "claude.uitest-ex-\(suffix)" }
        var optionId: String { "workout.exercisePicker.option.\(exerciseId)" }
    }

    private func makeNames() -> Names {
        let suffix = String(UUID().uuidString.prefix(6)).lowercased()
        let names = Names(suffix: suffix, package: "claude.uitest-\(suffix)")
        packageIds.append(names.package)
        return names
    }

    private func json(_ object: [String: Any]) -> String {
        let data = try! JSONSerialization.data(withJSONObject: object)
        return String(decoding: data, as: UTF8.self)
    }

    /// #247 AC-7: Namen der aus den Paaren gelieferten Uebung und des Programms, dessen erster Schritt sie nutzt.
    private struct PairNames {
        let exercise: String
        let exerciseId: String
        let program: String
    }

    private func firstItem(_ item: ChainDelivery.Item) throws -> [String: Any] {
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(item.json.utf8)) as? [String: Any])
        return try XCTUnwrap((root["items"] as? [[String: Any]])?.first, "items[0] fehlt")
    }

    /// Liefert erst die Uebung, dann das Programm (je eine Lieferung aus dem Paar); die App laeuft danach weiter.
    private func deliverPairs() throws -> PairNames {
        let exercise = try ChainDelivery("zusatz-s1-uebung-wandengel.json").base()
        let program = try ChainDelivery("zusatz-s1-programm-eigene-uebung.json").base()
        let step = try XCTUnwrap((try firstItem(program)["steps"] as? [[String: Any]])?.first)
        XCTAssertEqual(step["exerciseId"] as? String, exercise.itemId, "Paar: Programm zeigt nicht auf die Uebung")
        pairItemIds += [program.itemId, exercise.itemId]
        launch(delivery: exercise.json)
        _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
        app.terminate()
        launch(delivery: program.json)
        return PairNames(exercise: try XCTUnwrap(try firstItem(exercise)["name"] as? String), exerciseId: exercise.itemId,
                         program: try XCTUnwrap(try firstItem(program)["name"] as? String))
    }

    /// Paket mit einer Uebung (Kategorie `core`) und einem Programm; `stepOnClaude`: der Schritt nutzt die Uebung.
    /// Von Hand trotz der Paket-Paare `zusatz-s1-paket-*` (#252): Paket und Kennungen tragen eine Zufallsendung je Lauf.
    private func delivery(_ names: Names, program: Bool, stepOnClaude: Bool = false) -> String {
        var items: [[String: Any]] = [
            ["kind": "exercise", "itemId": names.exerciseId, "revision": 1, "name": names.exercise,
             "category": "core", "effect": "Rumpf", "instructions": "Langsam"]
        ]
        if program {
            let step: [String: Any] = ["exerciseId": stepOnClaude ? names.exerciseId : "builtin.planke",
                                       "workSeconds": 30, "restSeconds": 10]
            items.append(["kind": "program", "itemId": "claude.uitest-prog-\(names.suffix)", "revision": 1,
                          "name": names.program, "symbol": "💪", "rounds": 2, "steps": [step]])
        }
        return json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
                     "createdAt": "2026-11-13T10:15:00Z", "why": "UI-Test Lieferung",
                     "package": ["packageId": names.package, "name": "UITest Paket \(names.suffix)"],
                     "items": items])
    }

    private func withdrawalJSON(packageId: String) -> String {
        json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-11-14T10:15:00Z", "why": "UI-Test Ruecknahme",
              "items": [["kind": "withdrawal", "packageId": packageId]]])
    }

    private func withdrawalJSON(itemId: String) -> String {
        json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-11-14T10:15:00Z", "why": "UI-Test Ruecknahme",
              "items": [["kind": "withdrawal", "itemId": itemId]]])
    }

    // MARK: - Start, Navigation, Helfer

    private func launch(delivery: String? = nil) {
        app.launchArguments = ["enable-testing"]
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

    private func openTab(_ index: Int) {
        let bar = app.tabBars.firstMatch
        XCTAssertTrue(bar.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        XCTAssertEqual(app.tabBars.buttons.count, 4, "Erwartet 4 Tabs")
        app.tabBars.buttons.element(boundBy: index).tap()
    }

    private func wait(seconds: TimeInterval) {
        let never = XCTestExpectation(description: "Wartezeit")
        never.isInverted = true
        _ = XCTWaiter().wait(for: [never], timeout: seconds)
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func waitUntilGone(_ el: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: el)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    private func programEditId(_ name: String) -> String { "workout.programRow.\(name).edit" }

    private func openProgramEditor(_ name: String) {
        openTab(1)
        let edit = element(programEditId(name))
        XCTAssertTrue(edit.waitForExistence(timeout: 20), "Programm \(name) nicht in der Liste")
        for _ in 0..<10 where !edit.isHittable { app.swipeUp() }
        XCTAssertTrue(edit.isHittable, "Bearbeiten von \(name) nicht antippbar")
        edit.tap()
        XCTAssertTrue(element("workout.setEditor.save").waitForExistence(timeout: 15), "Programm-Editor oeffnet nicht")
    }

    /// Oeffnet im Programm-Editor einen neuen Schritt (Knopf "Uebung hinzufuegen", `workout.setEditor.addExercise`).
    private func openNewStepEditor() {
        let button = element("workout.setEditor.addExercise")
        for _ in 0..<10 where !(button.exists && button.isHittable) { app.swipeUp() }
        XCTAssertTrue(button.waitForExistence(timeout: 10), "Knopf 'Übung hinzufügen' fehlt")
        button.tap()
        XCTAssertTrue(element("workout.phaseEditor.save").waitForExistence(timeout: 10), "Schrittdialog oeffnet nicht")
    }

    private func openStepEditor(row: Int) {
        let r = element("workout.setEditor.phaseRow.\(row)")
        XCTAssertTrue(r.waitForExistence(timeout: 10), "Schrittzeile \(row) fehlt")
        r.tap()
        XCTAssertTrue(element("workout.phaseEditor.save").waitForExistence(timeout: 10), "Schrittdialog oeffnet nicht")
    }

    /// Irgendeine Option des geoeffneten Menues (ein neuer Schritt steht auf dem ersten Katalogeintrag, nicht auf "Planke").
    private func anyOption() -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'workout.exercisePicker.option.'")).firstMatch
    }

    private func openPicker() {
        let picker = element("workout.phaseEditor.exercisePicker")
        XCTAssertTrue(picker.waitForExistence(timeout: 10), "Uebungsauswahl fehlt im Schrittdialog")
        picker.tap()
    }

    /// Angezeigte Auswahl der geschlossenen Uebungsauswahl (Wert, sonst letzter Teil der Beschriftung).
    private func shownSelection() -> String {
        let picker = element("workout.phaseEditor.exercisePicker")
        XCTAssertTrue(picker.waitForExistence(timeout: 10), "Uebungsauswahl fehlt im Schrittdialog")
        if let value = picker.value as? String, !value.isEmpty { return value }
        return picker.label.components(separatedBy: ", ").last ?? picker.label
    }

    /// Scrollt das offene Auswahlmenue (Muster WorkoutHintUITests).
    private func dragMenu(up: Bool) {
        if up {
            let win = app.windows.firstMatch
            let from = win.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
            let to = win.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
            from.press(forDuration: 0.05, thenDragTo: to)
        } else {
            let visible = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'workout.exercisePicker.option.'"))
                .allElementsBoundByIndex.filter { $0.isHittable }
            guard !visible.isEmpty else { return }
            let from = visible[visible.count / 2].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 150)))
        }
    }

    /// Sammelt bei offenem Menue alle Options-Kennungen durch Scrollen in beide Richtungen.
    private func collectAllOptionIds() -> (ids: Set<String>, sawOwn: Bool) {
        var ids = Set<String>()
        var sawOwn = false
        func collect() -> Int {
            let before = ids.count + (sawOwn ? 1 : 0)
            let opts = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'workout.exercisePicker.option.'"))
            for b in opts.allElementsBoundByIndex { ids.insert(b.identifier) }
            if app.buttons["workout.exercisePicker.own"].exists { sawOwn = true }
            return ids.count + (sawOwn ? 1 : 0) - before
        }
        for direction in [true, false] {
            var idle = 0
            for _ in 0..<60 {
                if collect() == 0 { idle += 1 } else { idle = 0 }
                if idle >= (direction ? 3 : 6) { break }
                dragMenu(up: direction)
            }
        }
        _ = collect()
        return (ids, sawOwn)
    }

    /// Kein Element im ganzen Baum traegt eine Herkunfts-Kennung (#149): `claudeOrigin.*` oder `*.claudeBadge`.
    /// Der Wortlaut "von Claude"/"from Claude" je Sprache: WorkoutSpracheTests.testKeinHerkunftshinweisImWortlaut.
    private func assertNoClaudeHint(_ context: String) {
        let hints = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier BEGINSWITH 'claudeOrigin.' OR identifier CONTAINS '.claudeOrigin' OR identifier ENDSWITH '.claudeBadge'"))
        XCTAssertEqual(hints.count, 0, "\(context): kein Hinweis 'von Claude'/'from Claude' erwartet")
    }

    private func renameInOpenProgramEditor(to newName: String) {
        let field = element("workout.setEditor.nameField")
        XCTAssertTrue(field.waitForExistence(timeout: 10), "Namensfeld im Programm-Editor fehlt")
        field.tap()
        let current = (field.value as? String) ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
        field.typeText(newName)
    }

    private func openMenuWithNewStep(delivery: String?, program: String) {
        launch(delivery: delivery)
        openProgramEditor(program)
        openNewStepEditor()
        openPicker()
    }

    // MARK: - AC-7

    /// Verhalten (#149): Eine gelieferte Uebung steht im Menue "Name" nur mit ihrem Namen, ohne "von Claude";
    /// die 75 Katalogoptionen bleiben.
    func testGelieferteUebungStehtImAuswahlmenue() throws {
        let names = makeNames()
        openMenuWithNewStep(delivery: delivery(names, program: true), program: names.program)
        let option = element(names.optionId)
        XCTAssertTrue(option.waitForExistence(timeout: 10), "Option \(names.optionId) fehlt im Menue")
        XCTAssertEqual(option.label, names.exercise)
        assertNoClaudeHint("Uebungsauswahl")
        let all = collectAllOptionIds()
        let catalogIds = all.ids.filter { !$0.contains(".claude.") }
        XCTAssertEqual(catalogIds.count, 75, "Katalogoptionen muessen weiter vorhanden sein (gefunden: \(catalogIds.count))")
        XCTAssertTrue(all.ids.contains(names.optionId), "Gelieferte Option beim Durchsuchen nicht gefunden")
        XCTAssertTrue(all.sawOwn, "'Eigene Übung…' fehlt")
    }

    // MARK: - AC-8

    /// Verhalten (#149): Die Wahl uebernimmt die Uebung; Feld "Name" zeigt nur den Namen, kein Namensfeld,
    /// und die Schrittzeile zeigt nach dem Speichern des Schritts den gelieferten Namen.
    func testWahlUebernimmtGelieferteUebungInSchritt() throws {
        let names = makeNames()
        openMenuWithNewStep(delivery: delivery(names, program: true), program: names.program)
        let option = element(names.optionId)
        XCTAssertTrue(option.waitForExistence(timeout: 10), "Option \(names.optionId) fehlt im Menue")
        XCTAssertTrue(option.isHittable, "Option nicht antippbar")
        option.tap()

        let shown = shownSelection()
        XCTAssertTrue(shown.contains(names.exercise), "Feld 'Name' zeigt nicht die gelieferte Uebung: \(shown)")
        assertNoClaudeHint("Schrittdialog nach der Wahl")
        XCTAssertFalse(element("workout.phaseEditor.ownNameField").exists, "Namensfeld darf bei Auswahl nicht erscheinen")

        let save = element("workout.phaseEditor.save")
        XCTAssertTrue(save.isHittable, "Speichern im Schrittdialog nicht antippbar")
        save.tap()
        XCTAssertTrue(waitUntilGone(save), "Schrittdialog schliesst nicht")
        let row = element("workout.setEditor.phaseRow.1")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Neue Schrittzeile fehlt")
        XCTAssertTrue(row.label.contains(names.exercise), "Schrittzeile zeigt nicht den gelieferten Namen: \(row.label)")
    }

    // MARK: - AC-9

    /// Verhalten (#149): Ein bestehender Schritt auf eine gelieferte Uebung oeffnet mit dem Eintrag gewaehlt
    /// (nur Name, ohne "von Claude"), ohne Namensfeld.
    func testBestehenderSchrittZeigtGelieferteUebungAlsAuswahl() throws {
        let names = try deliverPairs()
        openProgramEditor(names.program)
        openStepEditor(row: 0)
        let shown = shownSelection()
        XCTAssertTrue(shown.contains(names.exercise), "Picker-Wert zeigt nicht den Namen der Uebung: \(shown)")
        assertNoClaudeHint("Schrittdialog mit bestehendem Schritt")
        XCTAssertFalse(element("workout.phaseEditor.ownNameField").exists, "Namensfeld darf nicht erscheinen")
    }

    // MARK: - AC-10

    /// Verhalten: Nach dem Rueckzug der Uebung ist die Option nicht mehr im Menue (vorher war sie da).
    func testNachRueckzugVerschwindetEintragAusAuswahl() throws {
        let names = makeNames()
        openMenuWithNewStep(delivery: delivery(names, program: true), program: names.program)
        XCTAssertTrue(element(names.optionId).waitForExistence(timeout: 10), "Vorbedingung: Option fehlt vor dem Rueckzug")
        app.terminate()

        launch(delivery: withdrawalJSON(itemId: names.exerciseId))
        wait(seconds: 4)
        openProgramEditor(names.program)
        openNewStepEditor()
        openPicker()
        XCTAssertTrue(anyOption().waitForExistence(timeout: 10), "Menue nicht geoeffnet (keine Option sichtbar)")
        XCTAssertFalse(element(names.optionId).exists, "Option steht nach dem Rueckzug noch im Menue")
    }

    // MARK: - AC-11

    /// Verhalten: Ein Schritt auf eine zurueckgezogene Uebung oeffnet als "Eigene Uebung..." mit Namensfeld
    /// und unveraendertem Namen; nach dem Speichern behaelt der Schritt den Namen.
    func testSchrittOhneEintragFaelltAufEigeneUebungZurueck() throws {
        let henning = "Henning Fassung \(String(UUID().uuidString.prefix(6)).uppercased())"
        editedProgramNames.append(henning)
        let names = try deliverPairs()
        openProgramEditor(names.program)
        renameInOpenProgramEditor(to: henning)
        let save = element("workout.setEditor.save")
        save.tap()
        XCTAssertTrue(waitUntilGone(save), "Programm-Editor schliesst nach Speichern nicht")
        app.terminate()

        launch(delivery: withdrawalJSON(itemId: names.exerciseId))
        wait(seconds: 4)
        openProgramEditor(henning)
        openStepEditor(row: 0)
        let ownName = element("workout.phaseEditor.ownNameField")
        XCTAssertTrue(ownName.waitForExistence(timeout: 10), "Namensfeld fehlt (leerer Picker statt 'Eigene Übung...')")
        XCTAssertEqual(ownName.value as? String, names.exercise, "Name der zurueckgezogenen Uebung nicht erhalten")
        let shown = shownSelection()
        XCTAssertFalse(shown.isEmpty, "Picker ist leer")
        XCTAssertFalse(shown.contains(names.exercise), "Picker zeigt noch den Claude-Eintrag: \(shown)")

        let phaseSave = element("workout.phaseEditor.save")
        phaseSave.tap()
        XCTAssertTrue(waitUntilGone(phaseSave), "Schrittdialog schliesst nicht")
        let row = element("workout.setEditor.phaseRow.0")
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertTrue(row.label.contains(names.exercise), "Schritt hat den Namen verloren: \(row.label)")
    }

    // MARK: - AC-12

    // testEintragIstEnglischLokalisiert (englische Fassung ohne "from Claude") liegt seit #234 auf Unit-Ebene:
    // WorkoutSpracheTests.testGelieferteUebungEnglischOhneZusatz.

    // MARK: - AC-13

    /// Verhalten: Ohne Lieferung zeigt das Menue genau 75 Katalogoptionen und keine claude.*-Eintraege (Bestandsverhalten).
    func testOhneLieferungNurKatalogUebungen() throws {
        openMenuWithNewStep(delivery: nil, program: "Core Circuit")
        XCTAssertTrue(anyOption().waitForExistence(timeout: 10), "Menue nicht geoeffnet (keine Option sichtbar)")
        let all = collectAllOptionIds()
        XCTAssertEqual(all.ids.count, 75, "Genau 75 Optionen erwartet (gefunden: \(all.ids.count))")
        XCTAssertFalse(all.ids.contains { $0.contains(".claude.") }, "claude.*-Option ohne Lieferung")
        XCTAssertTrue(all.sawOwn, "'Eigene Übung…' fehlt")
    }
}
