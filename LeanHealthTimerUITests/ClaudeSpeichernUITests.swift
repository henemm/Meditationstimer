//
//  ClaudeSpeichernUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #51 Schnitt 2b, Runde 2b-1: Lieferungen von Claude werden gespeichert und in den Tabs gezeigt.
//  Rundenspec: DOCS/specs/features/feature-51-s2b-speichern.md (AC-11 bis AC-15).
//  Aufruf: ./Scripts/run-uitests.sh ClaudeSpeichernUITests/<Methode>
//
//  Die Lieferung kommt ueber den DEBUG-Testeinstieg: Startargument `uitest-claude-apply`, Umgebungsvariable
//  `UITEST_CLAUDE_DELIVERY` (JSON-Text), optional `UITEST_CLAUDE_DELAY` (Sekunden).
//
//  #229 Runde 6 (AC-42, Spec DOCS/specs/fast/feat-229-runde6-la-why-paare.md AC-5): keine Lieferung von Hand. Das Programm
//  kommt aus dem Paar `s1-kraft-zu-hause.json`, die Atemuebung aus `zusatz-s2-kreis-flach.json` (`ChainDelivery`, Name und
//  Kennungen aus der Lieferung); eine neue Revision ist eine sichtbar abgeleitete Kopie der Paar-Lieferung (`revised`).
//  Der Fall mit gelieferter Uebung nutzt die Paare `zusatz-s1-uebung-wandengel.json` und `zusatz-s1-programm-eigene-uebung.json`
//  (s1 hat keine Claude-Uebung). Ruecknahmen kommen aus dem Paar (`Item.withdrawalJSON`). Programme und Atemuebungen liegen in
//  UserDefaults: jeder Fall startet mit `uitest-reset-store` (ausser Neustart-Pruefungen), der Teardown leert ebenso.
//
//  Abweichung zur Spec (AC-11): Verzoegerung 8 statt 3 Sekunden, damit der Tab sicher sichtbar ist, bevor die Lieferung eintrifft.
//
//  #234 (D9): Workout-Faelle ohne erzwungene Sprache, Suche nur ueber Kennungen (Atem-Zeilen ueber `atem.row.<Name>.info`).
//  Die drei Atem-Faelle (Bereich Meditation, Schnitt 3 #235) starten weiter deutsch; sie stehen in der Ausnahmeliste von
//  Tests/release/test-234-sprache.sh.
//

import XCTest

final class ClaudeSpeichernUITests: XCTestCase {
    var app: XCUIApplication!
    /// Die App wurde in diesem Fall gestartet; der Teardown leert dann den Bestand (`uitest-reset-store`).
    private var launched = false

    private static let kraft = "s1-kraft-zu-hause.json"
    private static let atem = "zusatz-s2-kreis-flach.json"
    private static let uebung = "zusatz-s1-uebung-wandengel.json"
    private static let programmMitUebung = "zusatz-s1-programm-eigene-uebung.json"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        // Gelieferte und geaenderte Bausteine liegen in UserDefaults: ein Start mit `uitest-reset-store` raeumt alles weg
        // (auch von Henning geaenderte Programme, die keine Ruecknahme annehmen, CHANGED_ON_IPHONE).
        if launched {
            if app.state != .notRunning { app.terminate() }
            launch(reset: true)
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
        }
        super.tearDown()
    }

    // MARK: - Lieferungen aus den Paaren

    private typealias Json = [String: Any]

    /// Programm aus `s1-kraft-zu-hause` und Atemuebung aus `zusatz-s2-kreis-flach` (Basis), Namen aus der Lieferung.
    private struct Names {
        let programItem: ChainDelivery.Item
        let breathItem: ChainDelivery.Item
        let program: String
        let breath: String
    }

    private func makeNames() throws -> Names {
        let program = try ChainDelivery(Self.kraft).base(), breath = try ChainDelivery(Self.atem).base()
        return Names(programItem: program, breathItem: breath, program: try name(program), breath: try name(breath))
    }

    private func object(_ item: ChainDelivery.Item) throws -> Json {
        try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(item.json.utf8)) as? Json, "Lieferung ist kein JSON-Objekt")
    }

    /// Name des letzten Eintrags (`items.last`, das Programm bzw. die Atemuebung).
    private func name(_ item: ChainDelivery.Item) throws -> String {
        try XCTUnwrap(((try object(item)["items"] as? [Json])?.last?["name"]) as? String, "Lieferung ohne name")
    }

    private func json(_ object: Json) -> String {
        let data = try! JSONSerialization.data(withJSONObject: object)
        return String(decoding: data, as: UTF8.self)
    }

    /// Sichtbar abgeleitete Kopie der Paar-Lieferung `item`: einzige Aenderungen sind `revision` und `name` des Programms
    /// (`items.last`) und eine frische `deliveryId`; alles andere bleibt, wie der Dienst es erzeugt.
    private func revised(_ item: ChainDelivery.Item, revision: Int, name: String) throws -> String {
        var root = try object(item)
        var items = try XCTUnwrap(root["items"] as? [Json], "Lieferung ohne items")
        var program = try XCTUnwrap(items.last)
        XCTAssertLessThan((program["revision"] as? Int) ?? 0, revision, "Abgeleitete Kopie muss eine hoehere Revision tragen")
        program["revision"] = revision
        program["name"] = name
        items[items.count - 1] = program
        root["items"] = items
        root["deliveryId"] = UUID().uuidString.lowercased()
        return json(root)
    }

    /// Name der Variante `programm-name` aus `s1-kraft-zu-hause` (Name einer neuen Revision).
    private func revisionName() throws -> String {
        try name(try ChainDelivery(Self.kraft).variant("programm-name"))
    }

    // MARK: - Start und Tabs

    /// Startet die App; ohne `delivery` ohne Testeinstieg (normaler Start). `extraArguments`: nur fuer die Atem-Faelle.
    /// `reset`: leert vorher den Bestand (`uitest-reset-store`), fuer den ersten Start eines Falls.
    private func launch(delivery: String? = nil, delay: Double = 0, extraArguments: [String] = [], reset: Bool = false) {
        launched = true
        app.launchArguments = ["enable-testing"] + (reset ? ["uitest-reset-store"] : []) + extraArguments
        app.launchEnvironment = [:]
        if let delivery {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery
            if delay > 0 { app.launchEnvironment["UITEST_CLAUDE_DELAY"] = String(delay) }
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
        let bar = app.tabBars.firstMatch
        XCTAssertTrue(bar.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        XCTAssertEqual(app.tabBars.buttons.count, 4, "Erwartet 4 Tabs")
        app.tabBars.buttons.element(boundBy: index).tap()
    }

    /// Wartet ohne Schlaf-Aufruf (nie vorzeitig erfuellte, umgekehrte Erwartung).
    private func wait(seconds: TimeInterval) {
        let never = XCTestExpectation(description: "Wartezeit")
        never.isInverted = true
        _ = XCTWaiter().wait(for: [never], timeout: seconds)
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func scrollUntilHittable(_ button: XCUIElement, up: Bool = true) {
        _ = button.waitForExistence(timeout: 20)
        for _ in 0..<10 where !button.isHittable {
            if up { app.swipeUp() } else { app.swipeDown() }
        }
        XCTAssertTrue(button.isHittable, "Knopf \(button.identifier) \(button.label) nicht antippbar")
    }

    // MARK: - Lesen der Listen

    private func programEditId(_ name: String) -> String { "workout.programRow.\(name).edit" }

    /// Namen der Programme im Workout-Tab (aus den Kennungen der Bearbeiten-Knoepfe), sortiert.
    private func workoutNames() -> [String] {
        openTab(1)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'workout.programRow.'"))
            .firstMatch.waitForExistence(timeout: 20), "Keine Programmzeile sichtbar")
        let ids = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'workout.programRow.' AND identifier ENDSWITH '.edit'"))
            .allElementsBoundByIndex.map(\.identifier)
        return ids.map { $0.replacingOccurrences(of: "workout.programRow.", with: "")
            .replacingOccurrences(of: ".edit", with: "") }.sorted()
    }

    /// Info-Knoepfe der Atem-Zeilen (`atem.row.<Name>.info`), je Atemuebung einer.
    private var breathRowInfos: XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'atem.row.' AND identifier ENDSWITH '.info'"))
    }

    /// Namen der Atemuebungen im Meditation-Tab (aus den Kennungen der Info-Knoepfe), sortiert.
    private func breathNames() -> [String] {
        openTab(0)
        XCTAssertTrue(breathRowInfos.firstMatch.waitForExistence(timeout: 20), "Keine Atemuebung mit Info-Knopf sichtbar")
        return breathRowInfos.allElementsBoundByIndex.map(\.identifier).map {
            String($0.dropFirst("atem.row.".count).dropLast(".info".count))
        }.sorted()
    }

    private func breathEditCount() -> Int {
        openTab(0)
        XCTAssertTrue(breathRowInfos.firstMatch.waitForExistence(timeout: 20))
        return breathRowInfos.count
    }

    /// Wartet, bis die Programmzeile existiert, scrollt sie ins Bild und prueft, dass sie antippbar (sichtbar) ist.
    private func assertProgramVisible(_ name: String, _ ctx: String = "") {
        let edit = element(programEditId(name))
        XCTAssertTrue(edit.waitForExistence(timeout: 20), "Programm \(name) nicht in der Liste \(ctx)")
        scrollUntilHittable(edit)
    }

    private func assertBreathVisible(_ name: String, _ ctx: String = "") {
        let text = app.staticTexts[name]
        XCTAssertTrue(text.waitForExistence(timeout: 20), "Atemuebung \(name) nicht sichtbar \(ctx)")
        for _ in 0..<10 where !text.isHittable { app.swipeUp() }
        XCTAssertTrue(text.isHittable, "Atemuebung \(name) liegt nicht im sichtbaren Bereich \(ctx)")
    }

    /// Mindestens ein Vorgabe-Programm steht noch da (eines, das nicht von der Lieferung stammt).
    private func assertDefaultProgramVisible(excluding names: Names) {
        let others = workoutNames().filter { $0 != names.program }
        XCTAssertFalse(others.isEmpty, "Kein Vorgabe-Programm mehr sichtbar")
    }

    // MARK: - AC-11

    /// Verhalten (AC-11, Workout): Given ein Start mit Testeinstieg und Verzoegerung, When der Workout-Tab schon sichtbar ist
    /// und die Verzoegerung ablaeuft, Then erscheint das gelieferte Programm in der Liste (ohne Tabwechsel), und mindestens
    /// ein Vorgabe-Programm ist weiterhin sichtbar.
    func testAC11_GeliefertesProgrammErscheintImSichtbarenWorkoutTab() throws {
        let names = try makeNames()
        let before = Date()
        launch(delivery: names.programItem.json, delay: 8, reset: true)
        openTab(1)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'workout.programRow.'"))
            .firstMatch.waitForExistence(timeout: 20), "Keine Programmzeile sichtbar")
        if Date().timeIntervalSince(before) < 8 {
            XCTAssertFalse(element(programEditId(names.program)).exists, "Programm darf vor Ablauf der Verzoegerung noch nicht da sein")
        }
        XCTAssertTrue(element(programEditId(names.program)).waitForExistence(timeout: 30),
                      "Gelieferte Programm \(names.program) erscheint nicht im sichtbaren Workout-Tab")
        assertProgramVisible(names.program)
        assertDefaultProgramVisible(excluding: names)
    }

    /// Verhalten (AC-11, Atem): Given ein Start mit Testeinstieg und Verzoegerung, When der Meditation-Tab schon sichtbar ist
    /// und die Verzoegerung ablaeuft, Then erscheint die gelieferte Atemuebung in der Liste, und Vorgaben bleiben sichtbar.
    func testAC11_GelieferteAtemuebungErscheintImSichtbarenMeditationTab() throws {
        let names = try makeNames()
        launch(delivery: names.breathItem.json, delay: 8, extraArguments: ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"], reset: true)
        openTab(0)
        let editButtons = app.buttons["Bearbeiten"].firstMatch
        XCTAssertTrue(editButtons.waitForExistence(timeout: 20), "Keine Atemuebung sichtbar")
        XCTAssertTrue(app.staticTexts[names.breath].waitForExistence(timeout: 30),
                      "Gelieferte Atemuebung \(names.breath) erscheint nicht im sichtbaren Meditation-Tab")
        assertBreathVisible(names.breath)
        XCTAssertGreaterThan(app.buttons.matching(identifier: "Bearbeiten").count, 1, "Vorgabe-Atemuebungen fehlen")
    }

    // MARK: - AC-12

    /// Verhalten (AC-12, Workout): Given die Lieferung trifft ein, waehrend ein anderer Tab sichtbar ist, When danach zum Workout-Tab
    /// gewechselt und ein anderer Eintrag im Editor gespeichert wird, Then ist das gelieferte Programm sichtbar und bleibt
    /// nach dem Speichern (auch nach erneutem Tabwechsel) in der Liste (keine veraltete Kopie ueberschreibt es).
    func testAC12_GeliefertesProgrammNachTabwechselUndSpeichernEinesAnderenEintrags() throws {
        let names = try makeNames()
        launch(delivery: names.programItem.json, delay: 3, reset: true)
        openTab(2)
        wait(seconds: 6)
        openTab(1)
        assertProgramVisible(names.program, "nach Tabwechsel")

        let others = app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH 'workout.programRow.' AND identifier ENDSWITH '.edit' AND NOT identifier CONTAINS %@", names.program))
        let other = others.firstMatch
        XCTAssertTrue(other.waitForExistence(timeout: 10), "Kein anderer Eintrag zum Bearbeiten")
        scrollUntilHittable(other, up: false)
        other.tap()
        let save = element("workout.setEditor.save")
        XCTAssertTrue(save.waitForExistence(timeout: 10), "Speichern fehlt im Programm-Editor")
        save.tap()

        assertProgramVisible(names.program, "nach Speichern eines anderen Eintrags")
        openTab(2)
        openTab(1)
        assertProgramVisible(names.program, "nach erneutem Tabwechsel")
    }

    /// Verhalten (AC-12, Atem): Gleiches fuer die gelieferte Atemuebung im Meditation-Tab.
    func testAC12_GelieferteAtemuebungNachTabwechselUndSpeichernEinesAnderenEintrags() throws {
        let names = try makeNames()
        launch(delivery: names.breathItem.json, delay: 3, extraArguments: ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"], reset: true)
        openTab(2)
        wait(seconds: 6)
        openTab(0)
        assertBreathVisible(names.breath, "nach Tabwechsel")

        // Die Vorgaben stehen vor der gelieferten Atemuebung: der erste Bearbeiten-Knopf gehoert zu einem anderen Eintrag.
        let other = app.buttons.matching(identifier: "Bearbeiten").firstMatch
        scrollUntilHittable(other, up: false)
        other.tap()
        let save = app.buttons["Speichern"]
        XCTAssertTrue(save.waitForExistence(timeout: 10), "Speichern fehlt im Atem-Editor")
        save.tap()

        assertBreathVisible(names.breath, "nach Speichern eines anderen Eintrags")
        openTab(2)
        openTab(0)
        assertBreathVisible(names.breath, "nach erneutem Tabwechsel")
    }

    // MARK: - AC-13 und AC-14

    /// Verhalten (AC-13 und AC-14): Given gelieferte Bausteine, When die App beendet und ohne Testeinstieg neu gestartet wird,
    /// Then sind Programm und Atemuebung weiter da und die Vorgaben unveraendert; When danach je Eintrag die Ruecknahme aus dem
    /// Paar geliefert wird (Runde 6: die Paare tragen kein Paket), Then sind beide weg, Vorgaben und Stand wie vorher, und auch
    /// ein weiterer Neustart zeigt das so.
    func testAC13_AC14_LieferungUebersteht_NeustartUndRuecknahmeRaeumtAuf() throws {
        let names = try makeNames()
        launch(reset: true)
        let workoutBaseline = workoutNames()
        let breathCountBaseline = breathEditCount()

        app.terminate()
        launch(delivery: names.programItem.json)
        _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
        app.terminate()
        launch(delivery: names.breathItem.json)
        let workoutDelivered = workoutNames()
        XCTAssertTrue(workoutDelivered.contains(names.program), "Programm nach Lieferung nicht in der Liste")
        XCTAssertEqual(workoutDelivered.filter { $0 != names.program }, workoutBaseline, "Vorgaben/Eigenes veraendert")
        openTab(0)
        assertBreathVisible(names.breath, "nach Lieferung")
        let breathCountDelivered = breathEditCount()
        XCTAssertEqual(breathCountDelivered, breathCountBaseline + 1)

        // AC-13: Neustart ohne Startargument
        app.terminate()
        launch()
        let workoutRestart = workoutNames()
        XCTAssertEqual(workoutRestart, workoutDelivered, "Programme nach Neustart nicht gleich")
        openTab(0)
        assertBreathVisible(names.breath, "nach Neustart")
        XCTAssertEqual(breathEditCount(), breathCountDelivered, "Anzahl der Atemuebungen nach Neustart nicht gleich")

        // AC-14: Ruecknahme je Eintrag aus dem Paar
        app.terminate()
        launch(delivery: names.programItem.withdrawalJSON)
        _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
        app.terminate()
        launch(delivery: names.breathItem.withdrawalJSON)
        XCTAssertEqual(workoutNames(), workoutBaseline, "Programm nach Ruecknahme noch da oder Vorgaben veraendert")
        XCTAssertEqual(breathEditCount(), breathCountBaseline)
        XCTAssertFalse(breathNames().contains(names.breath), "Atemuebung nach Ruecknahme noch da")

        app.terminate()
        launch()
        XCTAssertEqual(workoutNames(), workoutBaseline, "Programm nach Neustart wieder da")
        XCTAssertEqual(breathEditCount(), breathCountBaseline)
        XCTAssertFalse(breathNames().contains(names.breath))
    }

    // MARK: - AC-15

    /// Verhalten (AC-15): Given der Testeinstieg mit unlesbarem Inhalt, When die App startet, Then erscheinen die Tabs wie ohne
    /// Lieferung (gleiche Programme und Atemuebungen); eine anschliessende gueltige Lieferung zeigt, dass der Einstieg existiert.
    func testAC15_UnlesbareLieferungBrichtNichtsUndGueltigeWirkt() throws {
        let names = try makeNames()
        launch(reset: true)
        let workoutBaseline = workoutNames()
        let breathCountBaseline = breathEditCount()
        app.terminate()

        launch(delivery: "{ das ist kein json", delay: 0)
        XCTAssertEqual(workoutNames(), workoutBaseline, "Programme mit unlesbarer Lieferung veraendert")
        XCTAssertEqual(breathEditCount(), breathCountBaseline, "Atemuebungen mit unlesbarer Lieferung veraendert")
        XCTAssertEqual(app.state, .runningForeground, "App nach unlesbarer Lieferung nicht mehr im Vordergrund")
        app.terminate()

        // Positivkontrolle: derselbe Weg mit gueltiger Lieferung wirkt.
        launch(delivery: names.programItem.json)
        XCTAssertTrue(workoutNames().contains(names.program), "Testeinstieg wendet gueltige Lieferung nicht an")
    }

    // MARK: - Runde 2b-2 (AC-11, AC-12): Hennings Aenderung bleibt

    private func openProgramEditor(_ name: String) {
        openTab(1)
        assertProgramVisible(name, "vor dem Bearbeiten")
        element(programEditId(name)).tap()
        XCTAssertTrue(element("workout.setEditor.save").waitForExistence(timeout: 10), "Programm-Editor oeffnet nicht")
    }

    private func saveProgramEditor() {
        let save = element("workout.setEditor.save")
        XCTAssertTrue(save.isHittable, "Speichern im Programm-Editor nicht antippbar")
        save.tap()
        XCTAssertTrue(waitUntilGone(save), "Programm-Editor schliesst nach Speichern nicht")
    }

    private func waitUntilGone(_ el: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: el)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    /// Aendert im geoeffneten Programm-Editor den Namen (Feld `workout.setEditor.nameField`).
    private func renameInOpenProgramEditor(to newName: String) {
        let field = element("workout.setEditor.nameField")
        XCTAssertTrue(field.waitForExistence(timeout: 10), "Namensfeld im Programm-Editor fehlt")
        field.tap()
        let current = (field.value as? String) ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
        field.typeText(newName)
    }

    /// Verhalten (AC-11): Henning aendert den Namen eines gelieferten Programms; eine spaetere Revision 2 und eine Ruecknahme
    /// per itemId lassen Hennings Fassung stehen.
    func testBearbeitetesClaudeProgrammBleibtBeiNeuerRevision() throws {
        let names = try makeNames()
        let henning = "Henning Fassung"
        launch(delivery: names.programItem.json, reset: true)
        openProgramEditor(names.program)
        renameInOpenProgramEditor(to: henning)
        saveProgramEditor()
        assertProgramVisible(henning, "nach Speichern")
        XCTAssertFalse(element(programEditId(names.program)).exists, "Alter Name darf nach Umbenennen nicht mehr in der Liste stehen")

        // Neustart mit Revision 2: Hennings Fassung bleibt, Revision 2 erscheint nicht.
        app.terminate()
        let rev2Name = try revisionName()
        launch(delivery: try revised(names.programItem, revision: 2, name: rev2Name))
        openTab(1)
        assertProgramVisible(henning, "nach Revision 2")
        wait(seconds: 5)
        XCTAssertFalse(element(programEditId(rev2Name)).exists, "Revision 2 hat Hennings Aenderung ueberschrieben")
        XCTAssertFalse(element(programEditId(names.program)).exists, "Urspruenglicher Name ist wieder da")
        assertProgramVisible(henning, "nach Wartezeit")

        // Ruecknahme per itemId wird ebenfalls abgelehnt.
        app.terminate()
        launch(delivery: names.programItem.withdrawalJSON)
        openTab(1)
        assertProgramVisible(henning, "nach Ruecknahme")
        wait(seconds: 5)
        assertProgramVisible(henning, "nach Wartezeit nach Ruecknahme")
    }

    /// Verhalten (AC-11): Wird das Programm geoeffnet und unveraendert bestaetigt, gilt es nicht als von Henning geaendert;
    /// Revision 2 wird dann angewendet.
    func testUnveraendertBestaetigtesClaudeProgrammWirdAktualisiert() throws {
        let names = try makeNames()
        launch(delivery: names.programItem.json, reset: true)
        openProgramEditor(names.program)
        saveProgramEditor()
        assertProgramVisible(names.program, "nach unveraendertem Speichern")

        app.terminate()
        let rev2Name = try revisionName()
        launch(delivery: try revised(names.programItem, revision: 2, name: rev2Name))
        openTab(1)
        XCTAssertTrue(element(programEditId(rev2Name)).waitForExistence(timeout: 30),
                      "Revision 2 wurde trotz unveraendertem Speichern nicht angewendet")
        assertProgramVisible(rev2Name, "nach Revision 2")
        XCTAssertFalse(element(programEditId(names.program)).exists, "Alter Name steht nach Revision 2 noch da")
    }

    /// Verhalten (AC-12): Im Schritt-Editor bleibt die gelieferte Uebung bei unveraendertem Namen; die Aenderung am Schritt
    /// zaehlt als Aenderung des Programms, eine neue Revision wird abgelehnt.
    func testSchrittEditorBehaeltClaudeUebung() throws {
        let exerciseItem = try ChainDelivery(Self.uebung).base()
        let programItem = try ChainDelivery(Self.programmMitUebung).base()
        let exercise = try name(exerciseItem), program = try name(programItem)
        launch(delivery: exerciseItem.json, reset: true)
        _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
        app.terminate()
        launch(delivery: programItem.json)
        openProgramEditor(program)

        let row = element("workout.setEditor.phaseRow.0")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Schrittzeile fehlt")
        XCTAssertTrue(row.label.contains(exercise), "Schritt zeigt nicht die gelieferte Uebung: \(row.label)")
        row.tap()

        // Schritt-Editor (#141): gelieferte Uebung ist in der Auswahl gewaehlt (Picker-Wert enthaelt den Namen), kein Namensfeld;
        // Aenderung am Schritt ueber das Hinweisfeld (Dauer-Rad hat keine Kennung).
        let picker = element("workout.phaseEditor.exercisePicker")
        XCTAssertTrue(picker.waitForExistence(timeout: 10), "Uebungsauswahl im Schritt-Editor fehlt")
        let shown = (picker.value as? String).flatMap { $0.isEmpty ? nil : $0 } ?? picker.label
        XCTAssertTrue(shown.contains(exercise), "Picker-Wert enthaelt den Namen der gelieferten Uebung nicht: \(shown)")
        XCTAssertFalse(element("workout.phaseEditor.ownNameField").exists, "Namensfeld darf bei gelieferter Uebung nicht erscheinen")
        let hint = element("workout.phaseEditor.hintField")
        XCTAssertTrue(hint.isHittable)
        hint.tap()
        hint.typeText("Neu")
        let phaseSave = element("workout.phaseEditor.save")
        XCTAssertTrue(phaseSave.isHittable, "Speichern im Schritt-Editor nicht antippbar")
        phaseSave.tap()
        XCTAssertTrue(waitUntilGone(phaseSave), "Schritt-Editor schliesst nicht")

        let rowAfter = element("workout.setEditor.phaseRow.0")
        XCTAssertTrue(rowAfter.waitForExistence(timeout: 10))
        XCTAssertTrue(rowAfter.label.contains(exercise), "Schritt hat die gelieferte Uebung verloren: \(rowAfter.label)")
        saveProgramEditor()

        // Programm gilt als von Henning geaendert: Revision 2 wird abgelehnt, Schritt zeigt weiter die gelieferte Uebung.
        app.terminate()
        let rev2Name = try revisionName()
        launch(delivery: try revised(programItem, revision: 2, name: rev2Name))
        openTab(1)
        assertProgramVisible(program, "nach Revision 2")
        wait(seconds: 5)
        XCTAssertFalse(element(programEditId(rev2Name)).exists, "Revision 2 hat Hennings Aenderung ueberschrieben")
        element(programEditId(program)).tap()
        let reopened = element("workout.setEditor.phaseRow.0")
        XCTAssertTrue(reopened.waitForExistence(timeout: 10), "Schrittzeile nach Neustart fehlt")
        XCTAssertTrue(reopened.label.contains(exercise), "Schritt nach Neustart ohne gelieferte Uebung: \(reopened.label)")
    }

    /// Verhalten (AC-14): Neu-Karte im Atem-Tab, sofort Speichern ohne Aenderung: die neue Atemuebung steht in der Liste.
    func testNeueAtemuebungOhneAenderungWirdAngelegt() throws {
        launch(extraArguments: ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"])
        openTab(0)
        let add = app.buttons["Neues Preset hinzufügen"]
        scrollUntilHittable(add)
        let before = app.staticTexts.matching(identifier: "New Preset").count
        add.tap()
        let save = app.buttons["Speichern"]
        XCTAssertTrue(save.waitForExistence(timeout: 10), "Atem-Editor oeffnet nicht")
        save.tap()
        XCTAssertTrue(waitUntilGone(save), "Atem-Editor schliesst nicht")

        let created = app.staticTexts.matching(identifier: "New Preset")
        let appeared = NSPredicate(format: "count == %d", before + 1)
        XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: appeared, object: created)], timeout: 10),
                       .completed, "Neue Atemuebung steht nicht in der Liste")

        // Aufraeumen: die neue Uebung ist die letzte Zeile; ueber den Editor loeschen.
        let edits = app.buttons.matching(identifier: "Bearbeiten")
        let last = edits.element(boundBy: edits.count - 1)
        scrollUntilHittable(last)
        last.tap()
        let delete = app.buttons["atem.editor.delete"]
        XCTAssertTrue(app.buttons["Speichern"].waitForExistence(timeout: 10), "Atem-Editor oeffnet nicht")
        // Der Loeschen-Knopf liegt am Ende des Formulars (Lazy-Liste): bis zum Erscheinen scrollen.
        for _ in 0..<6 where !(delete.exists && delete.isHittable) { app.swipeUp() }
        XCTAssertTrue(delete.waitForExistence(timeout: 10), "Loeschen im Atem-Editor fehlt")
        app.tapDeleteConfirmingIfAsked(delete)
    }
}
