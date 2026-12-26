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
//  #234 (D9): Workout-Faelle ohne erzwungene Sprache, Suche nur ueber Kennungen. Die Abwesenheit eines Herkunftshinweises
//  prueft die Oberflaeche ueber die Abwesenheit der Kennungen (`claudeOrigin.*`, `.claudeBadge`); den Wortlaut je Sprache
//  ("von Claude"/"from Claude", "Empfohlene Anwendung"/"Recommended Application") prueft
//  LeanHealthTimerTests/WorkoutSpracheTests.swift (dorthin verlegt: testNoClaudeHintInEnglish). Die zwei Atem-Faelle
//  (Bereich Meditation, Schnitt 3 #235) starten weiter deutsch; sie stehen in der Ausnahmeliste von
//  Tests/release/test-234-sprache.sh.
//
//  #247 (AC-7): Der Programmfall ohne Paket (eingebaute Programme ohne Kapsel) speist das Programm aus dem Paar
//  `s1-kraft-zu-hause` ueber `ChainDelivery` ein.
//
//  #252 (AC-3): Die Paket-Faelle aus Uebung plus Programm (Programmzeile mit Info, Uebungs-Info beim ersten Tippen,
//  Bearbeiten ohne "angepasst") speisen die Paare `zusatz-s1-paket-uebung` und `zusatz-s1-paket-programm` ueber
//  `ChainDelivery` ein (erst Uebung, dann Programm, gleiches Paket "Schultern lösen"); Ruecknahme per Paket.
//  Von Hand gebaut bleiben nur die Atem-Faelle (`mixedDelivery`: Paket mit Atemuebung, ausserhalb von "Uebung plus
//  Programm"; `minimalBreathDelivery`), Ausnahme mit Grund in Tests/release/test-229-6-paare.sh.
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
                let delete = element("workout.setEditor.delete")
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
        var why: String { "Warum-Text \(suffix) fuer den Ruecken" }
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

    /// #247 AC-7: Programm aus dem Paar (Lieferung des Dienstes, kein Paket), Ruecknahme per itemId; liefert JSON und Namen.
    private func pairProgram() throws -> (json: String, name: String) {
        let item = try ChainDelivery("s1-kraft-zu-hause.json").base()
        withdrawals.append(withdrawalJSON("itemId", item.itemId))
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(item.json.utf8)) as? [String: Any])
        let name = try XCTUnwrap(((root["items"] as? [[String: Any]])?.first?["name"]) as? String, "Programmname fehlt")
        return (item.json, name)
    }

    /// Paket mit Programm und Atemuebung (Form von package-mixed.json), Rücknahme per Paket. Nur fuer den Atem-Fall:
    /// ein Paket mit Atemuebung liegt ausserhalb der Paare "Uebung plus Programm" (#252).
    private func mixedDelivery(_ names: Names) -> String {
        withdrawals.append(withdrawalJSON("packageId", names.package))
        return envelope([programItem(names), breathItem(names, description: "Ruhige Atmung am Abend.")], why: names.why,
                        package: ["packageId": names.package, "name": names.packageName])
    }

    /// #252 AC-3: Werte aus den beiden Paket-Paaren (Lieferungen des Dienstes) fuer die Pruefungen der Paket-Faelle.
    private struct PaketPair {
        let packageName: String
        let program: String
        let programWhy: String
        let exercise: String
        let effect: String
        let instructions: String
    }

    private func object(_ item: ChainDelivery.Item) throws -> [String: Any] {
        try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(item.json.utf8)) as? [String: Any], "Lieferung ist kein JSON-Objekt")
    }

    private func firstItem(_ delivery: [String: Any]) throws -> [String: Any] {
        try XCTUnwrap((delivery["items"] as? [[String: Any]])?.first, "items[0] fehlt")
    }

    /// #252 AC-3: Paket aus Uebung plus Programm aus den Paaren `zusatz-s1-paket-uebung` und `zusatz-s1-paket-programm`,
    /// zwei Lieferungen nacheinander wie vom Dienst (erst die Uebung, dann das Programm, dessen Schritt sie nutzt); die App
    /// laeuft danach mit dem Programm. Ruecknahme per Paket (beide Teile).
    private func launchPaket() throws -> PaketPair {
        let exercise = try ChainDelivery("zusatz-s1-paket-uebung.json").base()
        let program = try ChainDelivery("zusatz-s1-paket-programm.json").base()
        let exerciseRoot = try object(exercise), programRoot = try object(program)
        let pkg = try XCTUnwrap(exerciseRoot["package"] as? [String: Any], "Paar: Uebung traegt kein Paket")
        let packageId = try XCTUnwrap(pkg["packageId"] as? String, "Paar: packageId fehlt")
        XCTAssertEqual((programRoot["package"] as? [String: Any])?["packageId"] as? String, packageId,
                       "Paar: Programm liegt nicht im Paket der Uebung")
        let exerciseEntry = try firstItem(exerciseRoot), programEntry = try firstItem(programRoot)
        let step = try XCTUnwrap((programEntry["steps"] as? [[String: Any]])?.first, "Paar: Programm ohne Schritt")
        XCTAssertEqual(step["exerciseId"] as? String, exercise.itemId, "Paar: Programm zeigt nicht auf die Uebung")
        let pair = PaketPair(
            packageName: try XCTUnwrap(pkg["name"] as? String, "Paar: Paketname fehlt"),
            program: try XCTUnwrap(programEntry["name"] as? String, "Paar: Programmname fehlt"),
            programWhy: try XCTUnwrap(programRoot["why"] as? String, "Paar: why des Programms fehlt"),
            exercise: try XCTUnwrap(exerciseEntry["name"] as? String, "Paar: Uebungsname fehlt"),
            effect: try XCTUnwrap(exerciseEntry["effect"] as? String, "Paar: Wirkung fehlt"),
            instructions: try XCTUnwrap(exerciseEntry["instructions"] as? String, "Paar: Ausfuehrung fehlt"))
        withdrawals.append(withdrawalJSON("packageId", packageId))
        launch(delivery: exercise.json)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "App startet nicht mit der Uebung")
        app.terminate()
        launch(delivery: program.json)
        return pair
    }

    /// Nur eine Atemuebung ohne Beschreibung und ohne Paket (Form von breath-minimal.json), Rücknahme per itemId.
    private func minimalBreathDelivery(_ names: Names) -> String {
        withdrawals.append(withdrawalJSON("itemId", "claude.uitest-kz-atem-\(names.suffix)"))
        return envelope([breathItem(names, description: nil)], why: "", package: nil)
    }

    // MARK: - Start und Tabs

    /// `extraArguments`: nur fuer die Atem-Faelle.
    private func launch(delivery: String? = nil, extraArguments: [String] = []) {
        app.launchArguments = ["enable-testing"] + extraArguments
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

    /// Zaehlt Elemente im ganzen Baum mit einer Herkunfts-Kennung (`claudeOrigin.*`, `*.claudeOrigin`, `*.claudeBadge`).
    /// Der Wortlaut "von Claude"/"from Claude" je Sprache: WorkoutSpracheTests.testKeinHerkunftshinweisImWortlaut.
    private func claudeHintCount() -> Int {
        app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier BEGINSWITH 'claudeOrigin.' OR identifier CONTAINS '.claudeOrigin' OR identifier ENDSWITH '.claudeBadge'")).count
    }

    /// Alle Beschriftungen im Baum (ein Schnappschuss), fuer Abwesenheitspruefungen mit Lieferwerten.
    private func allLabels() -> [String] {
        func walk(_ e: XCUIElementSnapshot) -> [String] { [e.label] + e.children.flatMap(walk) }
        return (try? app.snapshot()).map(walk) ?? []
    }

    private func assertNoClaudeHint(_ context: String) {
        XCTAssertEqual(claudeHintCount(), 0, "\(context): kein Hinweis 'von Claude'/'from Claude' erwartet")
    }

    /// Info-Blatt ohne Herkunft: Ueberschrift "Empfohlene Anwendung" (`heading`), optional der Warum-Text von Claude
    /// (`whyElement`, dessen Beschriftung `whyText` enthaelt); kein Abschnitt "Von Claude", keine Ueberschrift "Warum"
    /// (`hidden`), kein Paketname, kein Lieferdatum.
    private func assertInfoSheet(heading: XCUIElement, whyElement: XCUIElement?, whyText: String? = nil, package: String? = nil,
                                 hidden: [XCUIElement] = []) {
        scrollUntilHittable(heading, "Ueberschrift 'Empfohlene Anwendung'")
        if let whyElement {
            scrollUntilHittable(whyElement, "Warum-Text von Claude unter 'Empfohlene Anwendung'")
            if let whyText { XCTAssertTrue(whyElement.label.contains(whyText), "Warum-Text falsch: \(whyElement.label)") }
        }
        for el in hidden {
            XCTAssertFalse(el.exists, "Ueberschrift '\(el.label)' darf es nicht mehr geben")
        }
        XCTAssertFalse(element("claudeOrigin.deliveredAt").exists, "Zeile 'Geliefert am' darf es nicht mehr geben")
        XCTAssertFalse(element("claudeOrigin.package").exists, "Paketzeile darf es nicht mehr geben")
        XCTAssertFalse(element("claudeOrigin.why").exists, "Abschnitt 'Von Claude' mit Warum darf es nicht mehr geben")
        if let package {
            XCTAssertFalse(allLabels().contains { $0.contains(package) }, "Paketname darf nirgends stehen")
        }
        assertNoClaudeHint("Info-Blatt")
    }

    /// Info-Blatt eines Programms: Ueberschrift und Text "Empfohlene Anwendung" ueber ihre Kennungen.
    private func assertProgramInfoSheet(why: String, package: String) {
        assertInfoSheet(heading: element("workout.programInfo.recommendedHeading"),
                        whyElement: element("workout.programInfo.recommendedText"), whyText: why, package: package)
    }

    // MARK: - AC-2 und AC-5

    /// Verhalten: Ein geliefertes Programm sieht aus wie ein eigenes (keine Kapsel); die Info zeigt Claudes Begruendung
    /// unter "Empfohlene Anwendung", ohne "Von Claude", "Warum", Paketname oder Lieferdatum.
    func testWorkoutRowHasNoBadgeAndInfoShowsWhy() throws {
        let paket = try launchPaket()
        openTab(1)
        assertDelivered(paket.program)
        let info = element("workout.programRow.\(paket.program).info")
        scrollUntilHittable(info, "Info-Knopf der Programmzeile")
        XCTAssertFalse(element("workout.programRow.\(paket.program).claudeBadge").exists, "Programmzeile traegt noch eine Kapsel")
        assertNoClaudeHint("Programm-Liste")
        info.tap()
        assertProgramInfoSheet(why: paket.programWhy, package: paket.packageName)
    }

    /// Verhalten: Eingebaute Programme tragen keine Kapsel, das gelieferte daneben ebenfalls nicht.
    func testBuiltinProgramHasNoClaudeBadge() throws {
        let program = try pairProgram()
        launch(delivery: program.json)
        openTab(1)
        assertDelivered(program.name)
        scrollUntilHittable(element("workout.programRow.\(program.name).edit"), "Zeile des gelieferten Programms")
        XCTAssertFalse(element("workout.programRow.\(program.name).claudeBadge").exists, "Gelieferte Zeile traegt eine Kapsel")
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
        launch(delivery: mixedDelivery(names), extraArguments: ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"])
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
        assertInfoSheet(heading: app.staticTexts["Empfohlene Anwendung"],
                        whyElement: app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", names.why)).firstMatch,
                        package: names.packageName, hidden: [app.staticTexts["Von Claude"], app.staticTexts["Warum"]])
    }

    // MARK: - AC-6

    /// Verhalten: Auch eine Atemuebung ohne Beschreibung und ohne Paket hat einen Info-Knopf; das Blatt zeigt
    /// "Empfohlene Anwendung" mit dem Standardtext wie bei eigenen Eintraegen (leeres why, AC-6),
    /// aber keinen Abschnitt "Von Claude" und kein "Warum".
    func testBreathMinimalDeliveryStillHasInfoButton() throws {
        let names = makeNames()
        launch(delivery: minimalBreathDelivery(names), extraArguments: ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"])
        openTab(0)
        assertDelivered(names.breath)
        let info = element("atem.row.\(names.breath).info")
        scrollUntilHittable(info, "Info-Knopf der Atem-Zeile ohne Beschreibung")
        info.tap()
        assertInfoSheet(heading: app.staticTexts["Empfohlene Anwendung"],
                        whyElement: app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Regelmäßiges Üben für beste Ergebnisse.")).firstMatch,
                        hidden: [app.staticTexts["Von Claude"], app.staticTexts["Warum"]])
    }

    // MARK: - AC-10

    /// Verhalten: Beim ersten Antippen der Info einer gelieferten Uebung zeigt das Blatt ihre Texte und die Kategorie,
    /// aber keine Zeile "Von Claude geliefert am"; nicht "Uebungsinformationen nicht verfuegbar".
    func testClaudeExerciseInfoShowsTextsOnFirstTap() throws {
        let paket = try launchPaket()
        openTab(1)
        assertDelivered(paket.program)
        let info = element("workout.programRow.\(paket.program).info")
        scrollUntilHittable(info, "Info-Knopf der Programmzeile")
        info.tap()
        let stepInfo = element("workout.programInfo.exerciseName.0")
        scrollUntilHittable(stepInfo, "Schritt-Zeile mit der gelieferten Uebung im Programm-Info")
        XCTAssertTrue(stepInfo.label.contains(paket.exercise), "Schritt-Zeile zeigt nicht die gelieferte Uebung: \(stepInfo.label)")
        stepInfo.tap()
        let effect = element("exerciseDetail.effect")
        XCTAssertTrue(effect.waitForExistence(timeout: 10), "Wirkungstext fehlt beim ersten Tippen")
        XCTAssertTrue(effect.label.contains(paket.effect), "Wirkung falsch: \(effect.label)")
        let instructions = element("exerciseDetail.instructions")
        XCTAssertTrue(instructions.waitForExistence(timeout: 10), "Ausfuehrungstext fehlt")
        XCTAssertTrue(instructions.label.contains(paket.instructions), "Ausfuehrung falsch: \(instructions.label)")
        // Kategorie nur vorhanden und beschriftet; ihren Wortlaut je Lieferwert prueft KettenprobeWorkoutUITests (Namen aus forms).
        let category = element("exerciseDetail.category")
        XCTAssertTrue(category.exists && !category.label.isEmpty, "Kategorie fehlt")
        XCTAssertFalse(element("exerciseDetail.claudeOrigin").exists, "Zeile 'Von Claude geliefert am' darf es nicht mehr geben")
        assertNoClaudeHint("Uebungsdetail")
        // Fallback "Übungsinformationen nicht verfügbar" ersetzt Wirkung und Ausfuehrung; beide stehen oben (Kennungen).
    }

    // MARK: - AC-3

    /// Verhalten: Nach dem Umbenennen und Speichern im Editor steht an der Programmzeile weder "von Claude"
    /// noch "angepasst"; vorher ebenfalls nicht.
    func testEditedClaudeProgramHasNoAngepasst() throws {
        let henning = "KZ Henning Fassung \(makeNames().suffix.uppercased())"
        editedProgramNames.append(henning)
        // #252: Paket aus den Paaren. Das Bearbeiten macht das Programm zu Hennings Fassung, eine Ruecknahme greift danach
        // nicht mehr; der Teardown loescht die Fassung im Editor (eindeutiger Name je Lauf), dann nimmt die Paket-Ruecknahme
        // die Uebung zurueck. Die Kennungen der Paket-Paare nutzt keine andere Klasse (anders als `s1-kraft-zu-hause`, #247).
        let paket = try launchPaket()
        openTab(1)
        assertDelivered(paket.program)
        let edit = element("workout.programRow.\(paket.program).edit")
        scrollUntilHittable(edit, "Bearbeiten-Knopf")
        assertNoClaudeHint("Vor dem Bearbeiten")
        edit.tap()
        let field = element("workout.setEditor.nameField")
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
        // Kein Zusatz "angepasst": die Zeile traegt nur ihre vier Bausteine (Symbol, Start, Info, Bearbeiten).
        let rowParts = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier BEGINSWITH %@", "workout.programRow.\(henning).")).allElementsBoundByIndex.map(\.identifier)
        let extra = Set(rowParts).subtracting(["symbol", "start", "info", "edit"].map { "workout.programRow.\(henning).\($0)" })
        XCTAssertTrue(extra.isEmpty, "Programmzeile darf kein 'angepasst' tragen: \(extra)")
        assertNoClaudeHint("Nach dem Bearbeiten")
    }

    // MARK: - AC-1, AC-2, AC-13

    // testNoClaudeHintInEnglish (englische Geraetesprache, kein "from Claude", "Recommended Application") liegt seit #234
    // auf Unit-Ebene: WorkoutSpracheTests.testKeinHerkunftshinweisImWortlaut und
    // WorkoutSpracheTests.testEmpfohleneAnwendungJeSprache. Die Listen ohne Kapsel prueft diese Klasse oben.
}
