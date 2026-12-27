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
    private static let seiten = "zusatz-s1-seitenwechsel.json"
    private static let physio = "zusatz-s1-physio-ruecken.json"
    private static let wandengel = "zusatz-s1-uebung-wandengel.json"
    private static let schultern = "zusatz-s1-programm-eigene-uebung.json"

    /// Gleichnamige Programme der Klasse WorkoutTeileUITests (Reste eines abgebrochenen Laufs wuerden die Karte doppeln).
    private static let foreignSameName = ["claude.kraft-zu-hause", "claude.physio-ruecken", "claude.tabata-klassisch-193"]
    private static var cleaned = false

    /// Alle Kennungen, die diese Klasse liefern kann (Basis und jede Variante der drei Paare).
    private static func allItemIds() -> [String] {
        var ids = foreignSameName
        for file in [tabata, kraft, seiten, physio, wandengel, schultern] {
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
        app.handleProgramStartHealthPrompts(until: roundLabel)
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
        // Reihenfolgeunabhaengig (#234): Der Start kann je nach Health-Zustand (z. B. "verweigert" nach
        // ProgrammFreigabeUITests) so lange dauern, dass die erste Arbeitsphase vorbei ist. Der Hinweis gehoert zum ersten
        // Schritt und kehrt in jeder Runde wieder: gewartet wird eine ganze Runde (Summe aus Arbeit und Pause) plus 15 s.
        let steps = try XCTUnwrap(try program(variant)["steps"] as? [Json], "Paar: Variante hinweis ohne steps")
        let roundSeconds = steps.reduce(0) { $0 + (($1["workSeconds"] as? Int) ?? 0) + (($1["restSeconds"] as? Int) ?? 0) }
        let shown = waitForLabel(element("workout.training.hint"), timeout: TimeInterval(roundSeconds + 15)) { $0.contains(hint) }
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

    // MARK: - Hintergrund-Absicherung (#31)

    /// #31: Waehrend des Trainings haelt ein stiller Dauerton die App im Hintergrund am Leben (wie in der Meditation);
    /// nach dem Beenden ist er wieder aus.
    func testStillerDauertonHaeltTrainingImHintergrundAmLeben() throws {
        let item = try ChainDelivery(Self.tabata).base()
        try deliverAndStart(item, "Dauerton")
        let keep = element("workout.training.keepAlive")
        XCTAssertTrue(keep.waitForExistence(timeout: 10), "Pruefelement fehlt")
        let end = Date().addingTimeInterval(15)
        while (try? keep.snapshot())?.value as? String != "on", Date() < end { wait(seconds: 0.3) }
        XCTAssertEqual((try? keep.snapshot())?.value as? String, "on", "Dauerton laeuft im Training nicht")
        app.tapWithoutIdleWait(element("workout.training.close"))
        let off = Date().addingTimeInterval(15)
        while (try? element("workout.training.keepAlive").snapshot())?.value as? String != "off", Date() < off { wait(seconds: 0.3) }
        XCTAssertEqual((try? element("workout.training.keepAlive").snapshot())?.value as? String, "off", "Dauerton bleibt nach dem Beenden an")
    }

    // MARK: - Klang am Seitenwechsel (#341)

    /// Klangprotokoll `workout.training.sounds`: `<klang>@<seite>` in Reihenfolge; bleibt nach dem Schliessen lesbar (AC-8).
    private func sounds() -> [String] {
        let value = (try? element("workout.training.sounds").snapshot())?.value as? String ?? ""
        return value.split(separator: ",").map(String.init)
    }

    private func waitForSounds(_ expected: [String], timeout: TimeInterval, _ ctx: String) {
        let end = Date().addingTimeInterval(timeout)
        while sounds().count < expected.count, Date() < end { wait(seconds: 0.3) }
        XCTAssertEqual(Array(sounds().prefix(expected.count)), expected, ctx)
    }

    private func startSides() throws -> ChainDelivery.Item {
        let item = try ChainDelivery(Self.seiten).base()
        try deliverAndStart(item, "Seitenwechsel")
        XCTAssertTrue(element("workout.training.sideLabel").waitForExistence(timeout: 10), "Seitenzeile fehlt")
        return item
    }

    /// Wartet auf die Wechselzeit der ersten Uebung und tippt sofort; vorher darf der Auftakt nicht begonnen haben.
    private func tapInSwitch(_ id: String) {
        XCTAssertTrue(element("workout.training.switchLabel").waitForExistence(timeout: 20), "Wechselzeit erscheint nicht")
        app.tapWithoutIdleWait(element(id))
    }

    /// AC-1 bis AC-5, AC-9: ganzer Ablauf der Lieferprobe mit allen Klaengen in Reihenfolge.
    func testSeitenwechselLieferprobeMitKlang() throws {
        _ = try startSides()
        let name = element("workout.training.exerciseName")
        let first = name.label
        XCTAssertFalse(first.isEmpty)
        let switchLabel = element("workout.training.switchLabel")
        XCTAssertTrue(switchLabel.waitForExistence(timeout: 20), "Wechselzeit nach der rechten Seite fehlt")
        // Zeituebung: rechts ohne Countdown, Wechsel, links mit Countdown, dann Auftakt der normalen Pause.
        let timed = ["auftakt@right", "kurz@switching", "auftakt@switching", "countdown-transition@left", "auftakt@right"]
        waitForSounds(timed, timeout: 40, "Zeituebung")
        // Wiederholungen: Wechsel erst nach "Fertig", kein Countdown.
        let done = element("workout.training.doneButton")
        XCTAssertTrue(done.waitForExistence(timeout: 20), "'Fertig' fehlt")
        XCTAssertNotEqual(name.label, first, "zweite Uebung zeigt denselben Namen")
        wait(seconds: 1.5)
        app.tapWithoutIdleWait(done)
        XCTAssertTrue(switchLabel.waitForExistence(timeout: 5), "Wechselzeit nach 'Fertig' fehlt")
        XCTAssertTrue(done.waitForExistence(timeout: 15), "'Fertig' der linken Seite fehlt")
        wait(seconds: 1.5)
        app.tapWithoutIdleWait(done)
        // Einseitige Uebung am Ende: Countdown wie bisher, kein `kurz`.
        let reps = ["kurz@switching", "auftakt@switching", "auftakt@right"]
        waitForSounds(timed + reps + ["countdown-transition@right"], timeout: 40, "Wiederholungen und einseitige Uebung")
    }

    /// AC-6, AC-7: Anhalten vor dem Auftakt: Stille, danach genau ein Auftakt; `kurz` wird nicht wiederholt.
    func testAnhaltenInDerWechselzeitPlantAuftaktNeu() throws {
        _ = try startSides()
        tapInSwitch("workout.training.pauseButton")
        let before = ["auftakt@right", "kurz@switching"]
        XCTAssertEqual(sounds(), before, "Klaenge bis zum Anhalten (Tipp kam vor dem Auftakt?)")
        wait(seconds: 6)
        XCTAssertEqual(sounds(), before, "Klang waehrend des Anhaltens")
        app.tapWithoutIdleWait(element("workout.training.pauseButton"))
        XCTAssertTrue(element("workout.training.sideLabel").waitForExistence(timeout: 10), "linke Seite beginnt nicht")
        XCTAssertEqual(sounds(), before + ["auftakt@switching"])
    }

    /// AC-7: Anhalten, nachdem der Auftakt begonnen hat: nach dem Fortsetzen kein zweiter Auftakt und kein zweites `kurz`.
    func testAnhaltenNachBeginnDesAuftaktsWiederholtNichts() throws {
        _ = try startSides()
        XCTAssertTrue(element("workout.training.switchLabel").waitForExistence(timeout: 20), "Wechselzeit erscheint nicht")
        let begun = ["auftakt@right", "kurz@switching", "auftakt@switching"]
        let end = Date().addingTimeInterval(6)
        while sounds().count < begun.count, Date() < end { wait(seconds: 0.05) }
        app.tapWithoutIdleWait(element("workout.training.pauseButton"))
        XCTAssertEqual(sounds(), begun, "Klaenge bis zum Anhalten")
        XCTAssertTrue(element("workout.training.switchLabel").exists, "Angehalten erst nach der Wechselzeit")
        wait(seconds: 3)
        XCTAssertEqual(sounds(), begun, "Klang waehrend des Anhaltens")
        XCTAssertTrue(element("workout.training.switchLabel").exists, "Wechselzeit lief trotz Anhalten weiter")
        app.tapWithoutIdleWait(element("workout.training.pauseButton"))
        XCTAssertTrue(element("workout.training.sideLabel").waitForExistence(timeout: 10), "linke Seite beginnt nicht")
        XCTAssertEqual(sounds(), begun, "Klang nach dem Fortsetzen wiederholt")
    }

    /// AC-8: Beenden in der Wechselzeit verwirft den geplanten Auftakt.
    func testBeendenInDerWechselzeitVerwirftAuftakt() throws {
        _ = try startSides()
        tapInSwitch("workout.training.close")
        wait(seconds: 6)
        let skip = element("workout.effort.skip")
        if skip.exists { skip.tap() }
        app.acknowledgeWriteFailedAlertIfAny()
        XCTAssertTrue(waitUntilGone(roundLabel, timeout: 10), "Training schliesst nicht")
        XCTAssertEqual(sounds(), ["auftakt@right", "kurz@switching"], "Auftakt nach dem Beenden")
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

    // MARK: - Eigene Uebung (exercise_define, Abschnitt 7)

    /// Uebung und Programm mit dieser Uebung aus den beiden Paaren: Basis bzw. Variante `x` und `uebung-x`.
    private func ownExercisePair(_ variant: String? = nil) throws -> (exercise: ChainDelivery.Item, program: ChainDelivery.Item) {
        let ex = try ChainDelivery(Self.wandengel), prog = try ChainDelivery(Self.schultern)
        guard let variant else { return (try ex.base(), try prog.base()) }
        return (try ex.variant(variant), try prog.variant("uebung-\(variant)"))
    }

    /// Der Uebungs-Eintrag der Lieferung (`items[0]`).
    private func exercise(_ item: ChainDelivery.Item) throws -> Json { try program(item) }

    /// Speist erst die Uebung, dann das Programm ein (zwei Starts); die App laeuft danach mit dem Programm.
    private func deliverExerciseAndProgram(_ pair: (exercise: ChainDelivery.Item, program: ChainDelivery.Item),
                                           extraArguments: [String] = []) {
        if !delivered.isEmpty {
            withdrawAndTerminate(delivered)
            delivered = []
        } else if app.state != .notRunning {
            app.terminate()
        }
        delivered += [pair.program.itemId, pair.exercise.itemId]
        launch(delivery: pair.exercise.json)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "App startet nicht mit der Uebung")
        app.terminate()
        launch(delivery: pair.program.json, extraArguments: extraArguments)
    }

    /// Oeffnet ueber das Info-Blatt des Programms das Uebungs-Blatt des ersten Schritts.
    private func openExerciseSheet(_ programName: String, _ ctx: String) {
        openCard(programName, ctx)
        let info = card(programName, "info")
        scrollUntilHittable(info)
        info.tap()
        let step = element("workout.programInfo.exerciseInfo.0")
        XCTAssertTrue(step.waitForExistence(timeout: 15), "Info-Knopf des ersten Schritts fehlt im Info-Blatt (\(ctx))")
        step.tap()
        XCTAssertTrue(element("exerciseDetail.effect").waitForExistence(timeout: 15), "Uebungs-Blatt oeffnet nicht (\(ctx))")
    }

    /// Liefert Uebung und Programm und liest den Text der Kennung im Uebungs-Blatt (nil = Element fehlt).
    private func shownInExerciseSheet(_ variant: String?, _ id: String) throws -> String? {
        let pair = try ownExercisePair(variant)
        deliverExerciseAndProgram(pair)
        openExerciseSheet(try programName(pair.program), variant ?? "Basis")
        let el = element(id)
        return el.waitForExistence(timeout: 5) ? el.label : nil
    }

    /// Startet das Programm (wenige Sekunden lang) und wartet, bis es laeuft. Die Health-Freigabe beim ersten Start kann
    /// laenger dauern als das ganze Programm (`handleProgramStartHealthPrompts` wartet nach "Erlauben" ohne `until`); dann
    /// endet der erste Durchgang ungesehen und das Programm wird ein zweites Mal gestartet, jetzt ohne Freigabe-Dialog.
    private func startShortProgram(_ name: String, _ ctx: String) {
        openCard(name, ctx)
        for attempt in 1...2 {
            let start = card(name, "start")
            XCTAssertTrue(start.waitForExistence(timeout: 30), "Karte fehlt vor Start \(attempt) (\(ctx))")
            scrollUntilHittable(start)
            start.tap()
            app.handleProgramStartHealthPrompts()
            app.dismissHealthSheetIfAny(until: roundLabel)
            if roundLabel.waitForExistence(timeout: 10) { return }
            app.acknowledgeWriteFailedAlertIfAny()
        }
        XCTFail("Training startet nicht: Rundenzeile fehlt (\(ctx))")
    }

    /// Verhalten: Ein Programm mit eigener Uebung startet, im Training laeuft der gelieferte Name der Uebung; eine Uebung
    /// mit anderem Namen zeigt den anderen.
    func testEigeneUebungLaeuftImProgramm() throws {
        let base = try ownExercisePair(), named = try ownExercisePair("name")
        let baseName = try XCTUnwrap(try exercise(base.exercise)["name"] as? String)
        let otherName = try XCTUnwrap(try exercise(named.exercise)["name"] as? String)
        XCTAssertNotEqual(baseName, otherName, "Paar: Variante name ohne anderen Namen")
        for (pair, name, ctx) in [(base, baseName, "Basis"), (named, otherName, "Variante name")] {
            deliverExerciseAndProgram(pair)
            startShortProgram(try programName(pair.program), ctx)
            let shown = waitForLabel(element("workout.training.exerciseName"), timeout: 10) { $0 == name }
            XCTAssertEqual(shown, name, "Name der eigenen Uebung im Training (\(ctx))")
        }
    }

    /// Verhalten: Die gelieferte Kategorie steht im Uebungs-Blatt; eine andere Kategorie zeigt einen anderen Text.
    func testKategorieWirktImUebungsBlatt() throws {
        let pair = try ChainDelivery(Self.wandengel)
        XCTAssertNotEqual(try exercise(try pair.base())["category"] as? String,
                          try exercise(try pair.variant("kategorie"))["category"] as? String, "Paar: kategorie ohne andere Kategorie")
        let base = try XCTUnwrap(try shownInExerciseSheet(nil, "exerciseDetail.category"), "Kennung der Kategorie fehlt (Basis)")
        let other = try XCTUnwrap(try shownInExerciseSheet("kategorie", "exerciseDetail.category"), "Kennung der Kategorie fehlt (Variante)")
        XCTAssertFalse(base.isEmpty, "Kategorie leer")
        XCTAssertNotEqual(base, other, "Andere Kategorie, gleiche Anzeige")
    }

    /// Verhalten: Die gelieferte Wirkung steht im Uebungs-Blatt; eine andere Wirkung zeigt den anderen Text.
    func testWirkungWirktImUebungsBlatt() throws {
        let pair = try ChainDelivery(Self.wandengel)
        for (variant, item) in [(nil, try pair.base()), ("wirkung", try pair.variant("wirkung"))] as [(String?, ChainDelivery.Item)] {
            let expected = try XCTUnwrap(try exercise(item)["effect"] as? String)
            XCTAssertEqual(try shownInExerciseSheet(variant, "exerciseDetail.effect"), expected, "Wirkung (\(variant ?? "Basis"))")
        }
    }

    /// Verhalten: Die gelieferte Anleitung steht im Uebungs-Blatt; eine andere Anleitung zeigt den anderen Text.
    func testAnleitungWirktImUebungsBlatt() throws {
        let pair = try ChainDelivery(Self.wandengel)
        for (variant, item) in [(nil, try pair.base()), ("anleitung", try pair.variant("anleitung"))] as [(String?, ChainDelivery.Item)] {
            let expected = try XCTUnwrap(try exercise(item)["instructions"] as? String)
            XCTAssertEqual(try shownInExerciseSheet(variant, "exerciseDetail.instructions"), expected, "Anleitung (\(variant ?? "Basis"))")
        }
    }

    /// Verhalten: Ohne Notizen zeigt das Uebungs-Blatt keine Notizen; mit gelieferten Notizen deren Text.
    func testNotizenWirkenImUebungsBlatt() throws {
        let pair = try ChainDelivery(Self.wandengel)
        XCTAssertNil(try exercise(try pair.base())["notes"], "Paar: Basis traegt Notizen")
        let notes = try XCTUnwrap(try exercise(try pair.variant("notizen"))["notes"] as? String, "Paar: notizen ohne Notizen")
        XCTAssertNil(try shownInExerciseSheet(nil, "exerciseDetail.notes"), "Notizen ohne gelieferte Notizen")
        XCTAssertEqual(try shownInExerciseSheet("notizen", "exerciseDetail.notes"), notes)
    }

    /// Verhalten: Given Uebung und Programm geliefert und das Programm bis zum Ende gespielt (neue, beendete Einheit im
    /// Tagebuch), When die App ohne Lieferung neu startet, Then sind Karte und Uebung noch da (Uebungs-Blatt mit der
    /// gelieferten Wirkung). Das Programm dauert nur Sekunden: der Start wartet nicht auf die Rundenzeile, das Tagebuch
    /// belegt das Spielen.
    func testProgrammMitEigenerUebungUeberstehtNeustart() throws {
        let pair = try ownExercisePair()
        let p = try program(pair.program), name = try programName(pair.program)
        let effect = try XCTUnwrap(try exercise(pair.exercise)["effect"] as? String)
        let steps = try XCTUnwrap(p["steps"] as? [Json]), rounds = try XCTUnwrap(p["rounds"] as? Int)
        let seconds = rounds * steps.reduce(0) { $0 + (($1["workSeconds"] as? Int) ?? 0) + (($1["restSeconds"] as? Int) ?? 0) }

        deliverExerciseAndProgram(pair, extraArguments: ["uitest-diary-readout"])
        openCard(name, "Basis")
        let before = Int(readout()["count"] ?? "") ?? 0
        let start = card(name, "start")
        scrollUntilHittable(start)
        start.tap()
        app.handleProgramStartHealthPrompts()
        app.dismissHealthSheetIfAny(until: roundLabel)
        let end = Date().addingTimeInterval(TimeInterval(seconds) + 45)
        while Date() < end, roundLabel.exists {
            app.acknowledgeWriteFailedAlertIfAny()
            wait(seconds: 1)
        }
        app.terminate()

        launch(extraArguments: ["uitest-diary-readout"])
        openCard(name, "nach dem Neustart")
        let entry = readout()
        XCTAssertEqual(Int(entry["count"] ?? "") ?? -1, before + 1, "Keine neue Einheit im Tagebuch: Programm nicht gespielt")
        XCTAssertEqual(entry["programId"], pair.program.itemId, "Tagebuch nennt nicht die Kennung der Lieferung")
        XCTAssertEqual(entry["completed"], "1", "Einheit zaehlt nicht als beendet")
        openExerciseSheet(name, "nach dem Neustart")
        XCTAssertEqual(element("exerciseDetail.effect").label, effect, "Uebung nach dem Neustart nicht mehr da")
    }

    /// Verhalten: Nach `update()` (gleicher Name, so gewollt) zeigt das Uebungs-Blatt die neue Wirkung.
    func testAenderungDerUebungZeigtNeueWirkung() throws {
        let pair = try ownExercisePair(), update = try ChainDelivery(Self.wandengel).update()
        XCTAssertEqual(update.itemId, pair.exercise.itemId, "Paar: update gilt einer anderen Kennung")
        let old = try XCTUnwrap(try exercise(pair.exercise)["effect"] as? String)
        let new = try XCTUnwrap(try exercise(update)["effect"] as? String)
        XCTAssertNotEqual(old, new, "Paar: update ohne andere Wirkung")
        let name = try programName(pair.program)

        deliverExerciseAndProgram(pair)
        openExerciseSheet(name, "Basis")
        XCTAssertEqual(element("exerciseDetail.effect").label, old)
        app.terminate()

        launch(delivery: update.json)
        openExerciseSheet(name, "nach der Aenderung")
        let shown = waitForLabel(element("exerciseDetail.effect"), timeout: 10) { $0 == new }
        XCTAssertEqual(shown, new, "Uebungs-Blatt zeigt nach der Aenderung nicht die neue Wirkung")
    }

    // MARK: Uebungsauswahl

    /// Oeffnet die Uebungsauswahl des ersten Schritts im Editor des Programms.
    private func openExercisePicker(_ programName: String, _ ctx: String) {
        openCard(programName, ctx)
        let edit = card(programName, "edit")
        scrollUntilHittable(edit)
        edit.tap()
        let row = element("workout.setEditor.phaseRow.0")
        XCTAssertTrue(row.waitForExistence(timeout: 15), "Programm-Editor oeffnet nicht (\(ctx))")
        row.tap()
        let picker = element("workout.phaseEditor.exercisePicker")
        XCTAssertTrue(picker.waitForExistence(timeout: 10), "Uebungsauswahl fehlt im Schrittdialog (\(ctx))")
        picker.tap()
        XCTAssertTrue(options.firstMatch.waitForExistence(timeout: 10), "Uebungsauswahl oeffnet nicht (\(ctx))")
    }

    private var options: XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'workout.exercisePicker.option.'"))
    }

    /// Scrollt das offene Menue in beide Richtungen und meldet, ob die Option vorkommt (Muster ClaudeUebungsauswahlUITests).
    private func pickerContains(_ id: String) -> Bool {
        var seen = Set<String>()
        for up in [true, false] {
            var idle = 0
            for _ in 0..<60 where idle < (up ? 3 : 6) {
                let before = seen.count
                options.allElementsBoundByIndex.forEach { seen.insert($0.identifier) }
                if seen.contains(id) { return true }
                idle = seen.count == before ? idle + 1 : 0
                dragMenu(up: up)
            }
        }
        options.allElementsBoundByIndex.forEach { seen.insert($0.identifier) }
        return seen.contains(id)
    }

    private func dragMenu(up: Bool) {
        if up {
            let win = app.windows.firstMatch
            win.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
                .press(forDuration: 0.05, thenDragTo: win.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)))
        } else {
            let visible = options.allElementsBoundByIndex.filter { $0.isHittable }
            guard !visible.isEmpty else { return }
            let from = visible[visible.count / 2].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 150)))
        }
    }

    /// Verhalten: Die gelieferte Uebung steht in der Uebungsauswahl; nach `withdraw()` steht sie dort nicht mehr.
    func testRuecknahmeEntferntUebungAusDerAuswahl() throws {
        let pair = try ownExercisePair(), withdraw = try ChainDelivery(Self.wandengel).withdraw()
        XCTAssertEqual(withdraw.itemId, pair.exercise.itemId, "Paar: withdraw gilt einer anderen Kennung")
        let name = try programName(pair.program), optionId = "workout.exercisePicker.option.\(pair.exercise.itemId)"

        deliverExerciseAndProgram(pair)
        openExercisePicker(name, "Basis")
        XCTAssertTrue(pickerContains(optionId), "Gelieferte Uebung fehlt in der Uebungsauswahl")
        app.terminate()

        launch(delivery: withdraw.json)
        openExercisePicker(name, "nach der Ruecknahme")
        XCTAssertFalse(pickerContains(optionId), "Uebung nach der Ruecknahme noch in der Uebungsauswahl")
    }

    // MARK: - #247 AC-8: Reihenfolge, Programmname und Begruendung (je zwei Lieferungen aus einem Paar)

    /// Alle Schritte der Lieferung in Abspielfolge (Teile nacheinander, je Teil die Schritte einmal).
    private func flatSteps(_ item: ChainDelivery.Item) throws -> [Json] {
        let p = try program(item)
        if let steps = p["steps"] as? [Json] { return steps }
        let parts = try XCTUnwrap(p["parts"] as? [Json], "weder steps noch parts")
        return parts.flatMap { ($0["steps"] as? [Json]) ?? [] }
    }

    /// Oeffnet das Info-Blatt des gelieferten Programms (Lieferung als einzige im Bestand).
    private func openInfo(_ item: ChainDelivery.Item, _ ctx: String) throws {
        deliver(item)
        let name = try programName(item)
        openCard(name, ctx)
        let info = card(name, "info")
        XCTAssertTrue(info.waitForExistence(timeout: 10), "Info-Knopf der Karte fehlt (\(ctx))")
        scrollUntilHittable(info)
        info.tap()
    }

    /// Text eines Elements im Info-Blatt (wartet auf die Kennung).
    private func infoLabel(_ id: String, _ ctx: String) -> String {
        let field = element(id)
        XCTAssertTrue(field.waitForExistence(timeout: 15), "Kennung \(id) fehlt im Info-Blatt (\(ctx))")
        return field.label
    }

    /// Die ersten `count` Uebungsnamen der Schrittliste im Info-Blatt.
    private func shownExerciseNames(_ item: ChainDelivery.Item, count: Int, _ ctx: String) throws -> [String] {
        try openInfo(item, ctx)
        return (0..<count).map { infoLabel("workout.programInfo.exerciseName.\($0)", ctx) }
    }

    /// Verhalten (Lieferprobe, D1): Vertauscht Claude die Teile, beginnt die Schrittliste mit dem ersten Schritt des
    /// frueheren zweiten Teils. Erwartung nur aus dem Paar: Name an Position 0 der Variante = Name an der Position, an der
    /// in der Basis der erste Schritt des zweiten Teils steht.
    func testReihenfolgeDerTeileWirktImInfoBlatt() throws {
        let pair = try ChainDelivery(Self.kraft)
        let base = try pair.base(), swapped = try pair.variant("reihenfolge-teile")
        let baseParts = try XCTUnwrap(try program(base)["parts"] as? [Json])
        let swappedParts = try XCTUnwrap(try program(swapped)["parts"] as? [Json])
        XCTAssertEqual(baseParts.count, swappedParts.count, "Paar: reihenfolge-teile aendert die Zahl der Teile")
        XCTAssertEqual(baseParts[1]["name"] as? String, swappedParts[0]["name"] as? String, "Paar: Teil 1 steht nicht vorn")
        let secondPartStart = try XCTUnwrap(baseParts[0]["steps"] as? [Json]).count
        XCTAssertEqual(try flatSteps(swapped)[0]["exerciseId"] as? String, try flatSteps(base)[secondPartStart]["exerciseId"] as? String)

        let baseNames = try shownExerciseNames(base, count: secondPartStart + 1, "Basis")
        let swappedNames = try shownExerciseNames(swapped, count: 1, "Variante reihenfolge-teile")
        XCTAssertFalse(swappedNames[0].isEmpty, "Uebungsname leer (Variante reihenfolge-teile)")
        XCTAssertNotEqual(baseNames[0], swappedNames[0], "Andere Reihenfolge der Teile, gleicher erster Schritt")
        XCTAssertEqual(swappedNames[0], baseNames[secondPartStart], "Erster Schritt ist nicht der des frueheren zweiten Teils")
    }

    /// Verhalten: Vertauscht Claude die Schritte innerhalb eines Teils, folgt die Schrittliste der gelieferten Folge.
    func testReihenfolgeDerSchritteWirktImInfoBlatt() throws {
        let pair = try ChainDelivery(Self.kraft)
        let base = try pair.base(), swapped = try pair.variant("reihenfolge-schritte")
        let b = try flatSteps(base).map { $0["exerciseId"] as? String }, v = try flatSteps(swapped).map { $0["exerciseId"] as? String }
        XCTAssertEqual(b.count, v.count, "Paar: reihenfolge-schritte aendert die Zahl der Schritte")
        XCTAssertEqual(v[0], b[1], "Paar: Schritt 1 steht nicht vorn")
        XCTAssertEqual(v[1], b[0], "Paar: Schritt 0 steht nicht an zweiter Stelle")

        let baseNames = try shownExerciseNames(base, count: 2, "Basis")
        let swappedNames = try shownExerciseNames(swapped, count: 2, "Variante reihenfolge-schritte")
        XCTAssertNotEqual(baseNames[0], baseNames[1], "Basis: zwei Schritte mit gleichem Namen, Reihenfolge nicht pruefbar")
        XCTAssertEqual(swappedNames, [baseNames[1], baseNames[0]], "Schrittliste folgt nicht der gelieferten Reihenfolge")
    }

    /// Verhalten: Ein anderer gelieferter Programmname steht auf der Karte; die Karte unter dem alten Namen fehlt.
    func testProgrammnameWirktAufDerKarte() throws {
        let pair = try ChainDelivery(Self.kraft)
        let base = try pair.base(), renamed = try pair.variant("programm-name")
        let baseName = try programName(base), newName = try programName(renamed)
        XCTAssertNotEqual(baseName, newName, "Paar: programm-name traegt denselben Namen")

        deliver(base)
        openCard(baseName, "Basis")
        deliver(renamed)
        openCard(newName, "Variante programm-name")
        XCTAssertFalse(card(baseName, "start").exists, "Karte unter dem alten Namen steht noch da")
    }

    /// Verhalten: Die gelieferte Begruendung (`why`) steht im Info-Blatt unter der empfohlenen Anwendung; eine Lieferung mit
    /// anderer Begruendung zeigt die andere.
    func testBegruendungWirktImInfoBlatt() throws {
        let pair = try ChainDelivery(Self.kraft)
        let base = try pair.base(), variant = try pair.variant("why")
        func why(_ item: ChainDelivery.Item) throws -> String {
            let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(item.json.utf8)) as? Json)
            return try XCTUnwrap(root["why"] as? String, "why fehlt")
        }
        let baseWhy = try why(base), variantWhy = try why(variant)
        XCTAssertNotEqual(baseWhy, variantWhy, "Paar: Variante why traegt dieselbe Begruendung")

        try openInfo(base, "Basis")
        XCTAssertEqual(infoLabel("workout.programInfo.recommendedText", "Basis"), baseWhy)
        try openInfo(variant, "Variante why")
        XCTAssertEqual(infoLabel("workout.programInfo.recommendedText", "Variante why"), variantWhy)
    }
}
