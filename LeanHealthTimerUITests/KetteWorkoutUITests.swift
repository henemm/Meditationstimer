//
//  KetteWorkoutUITests.swift
//  LeanHealthTimerUITests
//
//  #234 (S12 Schnitt 2, Epic #160): Wirkungsnachweis Workout.
//  Spec: DOCS/specs/fast/feat-234-wirkungsnachweis-workout.md, Abschnitt 4.
//  Aufruf: ./Scripts/run-uitests.sh KetteWorkoutUITests/<Methode>   (immer mit Klasse)
//
//  Jede Lieferung kommt ueber `ChainDelivery` aus den Paar-Dateien unter Contracts/deliveries/vertrag/ (so, wie der
//  Dienst sie erzeugt). Erwartungswerte werden aus derselben Lieferung gelesen oder sind Ziffern; kein Test haengt an
//  einer Sprache. Je Beobachtung liegt genau eine Lieferung im Bestand: Varianten tragen denselben Namen (die Kennungen
//  der Karte haengen am Namen), deshalb wird vor jeder weiteren Lieferung die vorige zurueckgenommen. Programme liegen in
//  UserDefaults und ueberstehen jeden Start; aufgeraeumt wird einmal je Lauf vorab und im tearDown (Muster
//  WorkoutTeileUITests).
//

import XCTest

final class KetteWorkoutUITests: XCTestCase {
    var app: XCUIApplication!
    private var delivered: [String] = []

    private typealias Json = [String: Any]

    private static let tabata = "zusatz-s1-tabata-klassisch.json"
    private static let kraft = "s1-kraft-zu-hause.json"
    private static let physio = "zusatz-s1-physio-ruecken.json"

    /// Gleichnamige Programme der Klasse WorkoutTeileUITests (Reste eines abgebrochenen Laufs wuerden die Karte doppeln).
    private static let foreignSameName = ["claude.kraft-zu-hause", "claude.physio-ruecken", "claude.tabata-klassisch-193"]
    private static var cleaned = false

    /// Alle Kennungen, die diese Klasse liefern kann (Basis und jede Variante der drei Paare).
    private static func allItemIds() -> [String] {
        var ids = foreignSameName
        for file in [tabata, kraft, physio] {
            guard let pair = try? ChainDelivery(file) else { continue }
            if let base = try? pair.base() { ids.append(base.itemId) }
            for name in pair.variantNames { if let item = try? pair.variant(name) { ids.append(item.itemId) } }
        }
        return ids
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        if !Self.cleaned {
            Self.cleaned = true
            withdrawAndTerminate(Self.allItemIds())
        }
    }

    override func tearDown() {
        if !delivered.isEmpty {
            withdrawAndTerminate(delivered)
            delivered = []
        }
        super.tearDown()
    }

    // MARK: - Lieferungen

    private func withdrawalJSON(_ ids: [String]) -> String {
        let json: Json = ["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
                          "createdAt": "2026-12-07T13:00:00Z", "why": "UI-Test Ruecknahme",
                          "items": ids.map { ["kind": "withdrawal", "itemId": $0] as Json }]
        return String(decoding: try! JSONSerialization.data(withJSONObject: json), as: UTF8.self)
    }

    private func withdrawAndTerminate(_ ids: [String]) {
        if app.state != .notRunning { app.terminate() }
        launch(delivery: withdrawalJSON(ids))
        _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
        app.terminate()
    }

    /// Der Programm-Eintrag der Lieferung (`items[0]`), als Quelle aller Erwartungswerte.
    private func program(_ item: ChainDelivery.Item) throws -> Json {
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(item.json.utf8)) as? Json)
        return try XCTUnwrap((root["items"] as? [Json])?.first, "items[0] fehlt")
    }

    private func programName(_ item: ChainDelivery.Item) throws -> String {
        try XCTUnwrap(try program(item)["name"] as? String, "name fehlt")
    }

    /// Erster Schritt der Lieferung (aus `steps` oder aus dem ersten Teil).
    private func firstStep(_ item: ChainDelivery.Item) throws -> Json {
        let p = try program(item)
        if let step = (p["steps"] as? [Json])?.first { return step }
        return try XCTUnwrap(((p["parts"] as? [Json])?.first?["steps"] as? [Json])?.first, "erster Schritt fehlt")
    }

    private func firstPart(_ item: ChainDelivery.Item) throws -> Json {
        try XCTUnwrap((try program(item)["parts"] as? [Json])?.first, "erster Teil fehlt")
    }

    /// Speist die Lieferung als einzige ein: was dieser Test zuvor geliefert hat, wird erst zurueckgenommen.
    private func deliver(_ item: ChainDelivery.Item, extraArguments: [String] = []) {
        if !delivered.isEmpty {
            withdrawAndTerminate(delivered)
            delivered = []
        } else if app.state != .notRunning {
            app.terminate()
        }
        delivered.append(item.itemId)
        launch(delivery: item.json, extraArguments: extraArguments)
    }

    // MARK: - Start und Suche

    private func launch(delivery: String? = nil, extraArguments: [String] = []) {
        app.launchArguments = ["enable-testing"] + extraArguments
        app.launchEnvironment = [:]
        if let delivery {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery
        }
        app.launch()
        app.dismissHealthSheetIfAny()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func openWorkoutTab() {
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht")
        XCTAssertEqual(app.tabBars.buttons.count, 4, "Erwartet 4 Tabs")
        app.tabBars.buttons.element(boundBy: 1).tap()
    }

    /// Wartet ohne Schlaf-Aufruf (nie vorzeitig erfuellte, umgekehrte Erwartung).
    private func wait(seconds: TimeInterval) {
        let never = XCTestExpectation(description: "Wartezeit")
        never.isInverted = true
        _ = XCTWaiter().wait(for: [never], timeout: seconds)
    }

    /// Aktueller Text des Elements oder nil, wenn es fehlt (ueber `snapshot()`, kein Wettlauf zwischen exists und label).
    private func currentLabel(_ element: XCUIElement) -> String? {
        (try? element.snapshot())?.label
    }

    /// Fragt in kurzem Takt ab, bis der Text die Bedingung erfuellt; liefert den zuletzt gelesenen Text.
    private func waitForLabel(_ element: XCUIElement, timeout: TimeInterval, where matches: (String) -> Bool) -> String? {
        let end = Date().addingTimeInterval(timeout)
        var last: String?
        repeat {
            last = currentLabel(element)
            if let last, matches(last) { return last }
            wait(seconds: 0.5)
        } while Date() < end
        return last
    }

    private func waitUntilGone(_ element: XCUIElement, timeout: TimeInterval) -> Bool {
        let exp = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [exp], timeout: timeout) == .completed
    }

    private func scrollUntilHittable(_ button: XCUIElement) {
        for _ in 0..<10 where !button.isHittable { app.swipeUp() }
    }

    private func card(_ name: String, _ part: String) -> XCUIElement { element("workout.programRow.\(name).\(part)") }

    private var roundLabel: XCUIElement { element("workout.training.roundLabel") }

    /// Oeffnet den Workout-Tab und wartet auf die Karte des Programms.
    private func openCard(_ name: String, _ ctx: String) {
        openWorkoutTab()
        XCTAssertTrue(card(name, "start").waitForExistence(timeout: 30), "Karte '\(name)' fehlt (\(ctx)): die Lieferung wurde nicht angenommen")
    }

    /// Startet das Programm von der Karte und wartet, bis das Training laeuft (Rundenzeile sichtbar).
    private func startTraining(_ name: String, _ ctx: String) {
        openCard(name, ctx)
        let start = card(name, "start")
        scrollUntilHittable(start)
        start.tap()
        app.handleProgramStartHealthPrompts()
        // `until`: sofort zurueck, sobald das Training laeuft (ohne die Angabe wartet der Helfer laenger, als ein
        // kurzes Programm dauert).
        app.dismissHealthSheetIfAny(until: roundLabel)
        XCTAssertTrue(roundLabel.waitForExistence(timeout: 60), "Training startet nicht: Rundenzeile fehlt (\(ctx))")
    }

    /// Liefert und startet; die Lieferung ist danach die einzige im Bestand und laeuft im ersten Arbeitsschritt.
    private func deliverAndStart(_ item: ChainDelivery.Item, _ ctx: String) throws {
        deliver(item)
        startTraining(try programName(item), ctx)
    }

    /// Belegt, dass ein Element im laufenden ersten Arbeitsschritt fehlt (zweimal gelesen, Training laeuft noch).
    private func assertAbsentWhileTraining(_ id: String, _ message: String) {
        XCTAssertFalse(element(id).exists, message)
        wait(seconds: 2)
        XCTAssertTrue(roundLabel.exists, "Training laeuft nicht mehr")
        XCTAssertFalse(element(id).exists, message)
    }

    // MARK: - Lieferprobe (AC-3)

    /// Verhalten: Given die Lieferung "Tabata klassisch" aus dem Paar ohne Zutun eingespeist, When das Programm von der
    /// Karte gestartet wird, Then ist die Karte da und das Training laeuft (Rundenzeile sichtbar).
    func testKetteTabataErscheintUndStartet() throws {
        let base = try ChainDelivery(Self.tabata).base()
        try deliverAndStart(base, "Basis")
        let rounds = try XCTUnwrap(try program(base)["rounds"] as? Int)
        let text = waitForLabel(roundLabel, timeout: 10) { $0.hasSuffix("1 / \(rounds)") }
        XCTAssertTrue(text?.hasSuffix("1 / \(rounds)") == true, "Rundenzeile endet nicht auf '1 / \(rounds)': \(text ?? "(fehlt)")")
    }

    // MARK: - Angaben der Karte und des Info-Blatts

    private func shownSymbol(_ item: ChainDelivery.Item, _ ctx: String) throws -> String {
        deliver(item)
        let name = try programName(item)
        openCard(name, ctx)
        let symbol = card(name, "symbol")
        XCTAssertTrue(symbol.waitForExistence(timeout: 10), "Kennung des Symbols fehlt auf der Karte (\(ctx))")
        return symbol.label
    }

    /// Verhalten: Das gelieferte Symbol steht auf der Karte; eine Lieferung mit anderem Symbol zeigt das andere.
    func testSymbolWirktAufDerKarte() throws {
        let pair = try ChainDelivery(Self.tabata)
        let base = try pair.base(), variant = try pair.variant("symbol")
        let baseSymbol = try XCTUnwrap(try program(base)["symbol"] as? String)
        let variantSymbol = try XCTUnwrap(try program(variant)["symbol"] as? String)
        XCTAssertNotEqual(baseSymbol, variantSymbol, "Paar: Variante symbol traegt dasselbe Symbol")
        XCTAssertEqual(try shownSymbol(base, "Basis"), baseSymbol)
        XCTAssertEqual(try shownSymbol(variant, "Variante symbol"), variantSymbol)
    }

    private func shownDescription(_ item: ChainDelivery.Item, _ ctx: String) throws -> String {
        deliver(item)
        let name = try programName(item)
        openCard(name, ctx)
        let info = card(name, "info")
        XCTAssertTrue(info.waitForExistence(timeout: 10), "Info-Knopf der Karte fehlt (\(ctx))")
        scrollUntilHittable(info)
        info.tap()
        let description = element("workout.programInfo.description")
        XCTAssertTrue(description.waitForExistence(timeout: 15), "Kennung der Beschreibung fehlt im Info-Blatt (\(ctx))")
        return description.label
    }

    /// Verhalten: Die gelieferte Beschreibung steht im Info-Blatt; eine Lieferung mit anderem Text zeigt den anderen.
    func testBeschreibungWirktImInfoBlatt() throws {
        let pair = try ChainDelivery(Self.tabata)
        let base = try pair.base(), variant = try pair.variant("beschreibung")
        let baseText = try XCTUnwrap(try program(base)["description"] as? String)
        let variantText = try XCTUnwrap(try program(variant)["description"] as? String)
        XCTAssertNotEqual(baseText, variantText, "Paar: Variante beschreibung traegt denselben Text")
        XCTAssertEqual(try shownDescription(base, "Basis"), baseText)
        XCTAssertEqual(try shownDescription(variant, "Variante beschreibung"), variantText)
    }

    // MARK: - Angaben des Schritts im Training

    /// Verhalten: Ohne Hinweis zeigt der erste Schritt keine Hinweiszeile; mit geliefertem Hinweis zeigt er dessen Text.
    func testHinweisWirktImTraining() throws {
        let pair = try ChainDelivery(Self.tabata)
        let base = try pair.base(), variant = try pair.variant("hinweis")
        XCTAssertNil(try firstStep(base)["hint"], "Paar: Basis traegt schon einen Hinweis")
        let hint = try XCTUnwrap(try firstStep(variant)["hint"] as? String, "Paar: Variante hinweis ohne Hinweis")

        try deliverAndStart(base, "Basis")
        assertAbsentWhileTraining("workout.training.hint", "Hinweiszeile ohne gelieferten Hinweis")

        try deliverAndStart(variant, "Variante hinweis")
        let shown = waitForLabel(element("workout.training.hint"), timeout: 10) { $0.contains(hint) }
        XCTAssertTrue(shown?.contains(hint) == true, "Hinweis zeigt nicht den gelieferten Text: \(shown ?? "(fehlt)")")
    }

    private func shownExerciseName(_ item: ChainDelivery.Item, _ ctx: String) throws -> String {
        try deliverAndStart(item, ctx)
        let exercise = element("workout.training.exerciseName")
        XCTAssertTrue(exercise.waitForExistence(timeout: 10), "Kennung des Uebungsnamens fehlt im Training (\(ctx))")
        return exercise.label
    }

    /// Verhalten: Der Name der laufenden Uebung folgt der gelieferten `exerciseId`: zwei verschiedene Uebungen zeigen
    /// zwei verschiedene, nicht leere Namen.
    func testUebungsnameWirktImTraining() throws {
        let pair = try ChainDelivery(Self.tabata)
        let base = try pair.base(), variant = try pair.variant("uebung")
        XCTAssertNotEqual(try firstStep(base)["exerciseId"] as? String, try firstStep(variant)["exerciseId"] as? String,
                          "Paar: Variante uebung traegt dieselbe Uebung")
        let baseName = try shownExerciseName(base, "Basis")
        let variantName = try shownExerciseName(variant, "Variante uebung")
        XCTAssertFalse(baseName.isEmpty, "Uebungsname leer (Basis)")
        XCTAssertFalse(variantName.isEmpty, "Uebungsname leer (Variante uebung)")
        XCTAssertNotEqual(baseName, variantName, "Andere Uebung, gleicher Name")
    }

    /// Prueft die Rundenzeile des ersten Schritts gegen Teilname und Rundenzahl des ersten Teils der Lieferung.
    private func assertRoundLine(_ item: ChainDelivery.Item, _ ctx: String) throws {
        let part = try firstPart(item)
        let partName = try XCTUnwrap(part["name"] as? String), rounds = try XCTUnwrap(part["rounds"] as? Int)
        try deliverAndStart(item, ctx)
        let text = waitForLabel(roundLabel, timeout: 10) { $0.contains(partName) && $0.hasSuffix("1 / \(rounds)") }
        XCTAssertTrue(text?.contains(partName) == true, "Rundenzeile ohne Teilnamen '\(partName)' (\(ctx)): \(text ?? "(fehlt)")")
        XCTAssertTrue(text?.hasSuffix("1 / \(rounds)") == true, "Rundenzeile endet nicht auf '1 / \(rounds)' (\(ctx)): \(text ?? "(fehlt)")")
    }

    /// Verhalten: Die Rundenzeile nennt den gelieferten Namen des Teils und dessen Rundenzahl; ein anderer Name und eine
    /// andere Rundenzahl aendern die Zeile.
    func testTeilNameUndRundenWirkenInDerRundenzeile() throws {
        let pair = try ChainDelivery(Self.kraft)
        let base = try pair.base(), named = try pair.variant("teil-name"), twice = try pair.variant("teil-runden-2")
        XCTAssertNotEqual(try firstPart(base)["name"] as? String, try firstPart(named)["name"] as? String, "Paar: teil-name ohne anderen Namen")
        XCTAssertNotEqual(try firstPart(base)["rounds"] as? Int, try firstPart(twice)["rounds"] as? Int, "Paar: teil-runden-2 ohne andere Rundenzahl")
        try assertRoundLine(base, "Basis")
        try assertRoundLine(named, "Variante teil-name")
        try assertRoundLine(twice, "Variante teil-runden-2")
    }

    private func assertRepsCount(_ item: ChainDelivery.Item, _ ctx: String) throws -> Int {
        let reps = try XCTUnwrap(try firstStep(item)["reps"] as? Int, "Paar: erster Schritt ohne reps (\(ctx))")
        try deliverAndStart(item, ctx)
        let count = element("workout.training.repsCount")
        let text = waitForLabel(count, timeout: 15) { $0.filter(\.isNumber) == String(reps) }
        XCTAssertEqual(text?.filter(\.isNumber), String(reps), "Anzahl der Wiederholungen (\(ctx)): \(text ?? "(fehlt)")")
        return reps
    }

    /// Verhalten: Der erste Schritt zeigt die gelieferte Zahl der Wiederholungen; eine andere Zahl zeigt die andere.
    func testWiederholungenWirkenImTraining() throws {
        let pair = try ChainDelivery(Self.physio)
        let baseReps = try assertRepsCount(try pair.base(), "Basis")
        let variantReps = try assertRepsCount(try pair.variant("wiederholungen-7"), "Variante wiederholungen-7")
        XCTAssertNotEqual(baseReps, variantReps, "Paar: wiederholungen-7 ohne andere Zahl")
    }

    /// Verhalten: Mit `bothSides: true` zeigt der erste Schritt die Seitenzeile; mit `bothSides: false` nicht.
    func testSeitenwechselWirktImTraining() throws {
        let pair = try ChainDelivery(Self.tabata)
        let on = try pair.variant("seiten-an"), off = try pair.variant("seiten-aus")
        XCTAssertEqual(try firstStep(on)["bothSides"] as? Bool, true, "Paar: seiten-an ohne bothSides true")
        XCTAssertEqual(try firstStep(off)["bothSides"] as? Bool, false, "Paar: seiten-aus ohne bothSides false")

        try deliverAndStart(on, "Variante seiten-an")
        XCTAssertTrue(element("workout.training.sideLabel").waitForExistence(timeout: 10), "Seitenzeile fehlt trotz bothSides true")

        try deliverAndStart(off, "Variante seiten-aus")
        assertAbsentWhileTraining("workout.training.sideLabel", "Seitenzeile trotz bothSides false")
    }

    // MARK: - Aendern und Zuruecknehmen (AC-6)

    /// Verhalten: Given die Basis ist geliefert, When die Aenderung eingespeist wird, Then gibt es genau eine Karte mit
    /// dem neuen Symbol; When danach die Ruecknahme eingespeist wird, Then gibt es keine Karte mehr.
    func testAenderungWirktUndRuecknahmeEntfernt() throws {
        let pair = try ChainDelivery(Self.tabata)
        let base = try pair.base(), update = try pair.update(), withdraw = try pair.withdraw()
        XCTAssertEqual(update.itemId, base.itemId, "Paar: update gilt einer anderen Kennung")
        let name = try programName(base), updatedName = try programName(update)
        let newSymbol = try XCTUnwrap(try program(update)["symbol"] as? String)
        XCTAssertNotEqual(try program(base)["symbol"] as? String, newSymbol, "Paar: update ohne anderes Symbol")

        deliver(base)
        openCard(name, "Basis")
        app.terminate()

        launch(delivery: update.json)
        openCard(updatedName, "nach der Aenderung")
        let shown = waitForLabel(card(updatedName, "symbol"), timeout: 15) { $0 == newSymbol }
        XCTAssertEqual(shown, newSymbol, "Karte zeigt nach der Aenderung nicht das neue Symbol")
        let cards = app.buttons.matching(identifier: "workout.programRow.\(updatedName).start")
        XCTAssertEqual(cards.count, 1, "Nach der Aenderung nicht genau eine Karte")
        if updatedName != name { XCTAssertFalse(card(name, "start").exists, "Alte Karte neben der geaenderten") }
        app.terminate()

        launch(delivery: withdraw.json)
        openWorkoutTab()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'workout.programRow.'")).firstMatch
            .waitForExistence(timeout: 30), "Keine Programmkarte sichtbar")
        XCTAssertTrue(waitUntilGone(card(updatedName, "start"), timeout: 15), "Karte nach der Ruecknahme noch da")
    }

    // MARK: - Neustart nach dem Training (AC-4)

    private func readout() -> [String: String] {
        let label = element("diaryReadout")
        XCTAssertTrue(label.waitForExistence(timeout: 15), "diaryReadout fehlt")
        var dict: [String: String] = [:]
        for part in label.label.split(separator: ";") {
            let kv = part.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            if kv.count == 2 { dict[String(kv[0])] = String(kv[1]) }
        }
        return dict
    }

    /// Verhalten: Given das kurze Programm ist geliefert und bis zum Ende gespielt, When die App ohne Lieferung neu
    /// startet, Then ist die Karte noch da und das Tagebuch nennt eine neue, beendete Einheit mit der Kennung der Lieferung.
    func testGespieltesTrainingUeberstehtNeustart() throws {
        let short = try ChainDelivery(Self.tabata).variant("kurz")
        let p = try program(short), name = try programName(short)
        let steps = try XCTUnwrap(p["steps"] as? [Json]), rounds = try XCTUnwrap(p["rounds"] as? Int)
        let seconds = rounds * steps.reduce(0) { $0 + (($1["workSeconds"] as? Int) ?? 0) + (($1["restSeconds"] as? Int) ?? 0) }

        deliver(short, extraArguments: ["uitest-diary-readout"])
        openCard(name, "Variante kurz")
        let before = Int(readout()["count"] ?? "") ?? 0
        startTraining(name, "Variante kurz")

        // Bis zum natuerlichen Ende: die Rundenzeile verschwindet, wenn die Karte schliesst. Der Hinweis zum nicht gespeicherten Training wird quittiert.
        let end = Date().addingTimeInterval(TimeInterval(seconds) + 45)
        while Date() < end, roundLabel.exists {
            app.acknowledgeWriteFailedAlertIfAny()
            wait(seconds: 1)
        }
        app.terminate()

        launch(extraArguments: ["uitest-diary-readout"])
        openCard(name, "nach dem Neustart")
        let entry = readout()
        XCTAssertEqual(Int(entry["count"] ?? "") ?? -1, before + 1, "Keine neue Einheit im Tagebuch")
        XCTAssertEqual(entry["kind"], "workout")
        XCTAssertEqual(entry["programId"], short.itemId, "Tagebuch nennt nicht die Kennung der Lieferung")
        XCTAssertEqual(entry["completed"], "1", "Einheit zaehlt nicht als beendet")
    }
}
