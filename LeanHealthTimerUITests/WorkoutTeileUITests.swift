//
//  WorkoutTeileUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #193 (S1 Workout: Teile, Wiederholungen und Seiten von Claude beschreiben).
//  Spec: DOCS/specs/features/feature-193-workout-teile.md, Test Plan Punkte 1, 5, 7, 8, 9 (AC-1, AC-2, AC-3, AC-6, AC-7, AC-8).
//  Aufruf: ./Scripts/run-uitests.sh WorkoutTeileUITests/<Methode>   (immer mit Klasse)
//
//  Die Lieferung kommt wie in ClaudeSpeichernUITests ueber den DEBUG-Testeinstieg: Startargument `uitest-claude-apply`,
//  Umgebungsvariable `UITEST_CLAUDE_DELIVERY`. Der Inhalt wird unveraendert aus `Contracts/deliveries/valid/` gelesen
//  (Pfad ueber #filePath); nur `deliveryId` wird je Lauf neu vergeben. Programme liegen in UserDefaults und bleiben
//  zwischen Laeufen; der Teardown nimmt sie per Ruecknahme (`kind: withdrawal`, `itemId`) wieder zurueck.
//
//  Die Laeufe sind echte Zeit (Pausen und Zeitschritte, kein Ueberspringen). Jeder Schritt wartet mit eigener Frist
//  (Schrittzeit + 20 s) auf seine Anzeige, nie mit einem festen Schlaf ueber den ganzen Lauf.
//  Heute rot, weil der Leser die Lieferungen mit Teilen verwirft (Programmzeile fehlt).
//
//  Abweichung zur Spec, Test 7: Die Rundenzeile wird dort ueber den Text ("Runde x / y") gesucht, nicht ueber die Kennung
//  `workout.training.roundLabel`, die es erst mit der Umsetzung gibt; sonst waere der Bestandsschutz-Test heute nicht gruen.
//
//  #234 (D9): ohne erzwungene Sprache. Die Rundenzeile wird ueber ihre Kennung gelesen und mit Lieferwerten (Teilname)
//  und Ziffern ("1 / 3") verglichen, nicht mit dem Wort "Runde"; die Seiten ueber den Wechsel der Beschriftung
//  (rechts -> andere Beschriftung), nicht ueber "Rechte Seite"/"Linke Seite". Wortlaut: WorkoutSpracheTests.
//

import XCTest

final class WorkoutTeileUITests: XCTestCase {
    var app: XCUIApplication!
    private var itemIds: [String] = []

    private typealias Json = [String: Any]

    /// Alle Programme, die diese Klasse liefert. Einmal je Lauf vorab zurueckgenommen, damit ein abgebrochener frueherer Lauf
    /// (Teardown nicht erreicht) keine Reste hinterlaesst, die Folgetests vergiften.
    private static let allItemIds = ["claude.kraft-zu-hause", "claude.huefte-oeffnen", "claude.physio-ruecken", "claude.tabata-klassisch-193"]
    private static var cleaned = false

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        if !Self.cleaned {
            Self.cleaned = true
            launch(delivery: withdrawalJSON(Self.allItemIds))
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
        }
    }

    override func tearDown() {
        // Gelieferte Programme zuruecknehmen (UserDefaults ueberleben Laeufe); eine nicht greifende Ruecknahme bleibt folgenlos.
        if !itemIds.isEmpty {
            if app.state != .notRunning { app.terminate() }
            launch(delivery: withdrawalJSON(itemIds))
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
            itemIds = []
        }
        super.tearDown()
    }

    // MARK: - Lieferungen

    private func root(_ file: StaticString = #filePath) -> URL {
        URL(fileURLWithPath: "\(file)").deletingLastPathComponent().appendingPathComponent("..").standardized
    }

    private func object(at url: URL) throws -> Json {
        try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? Json, url.lastPathComponent)
    }

    private func text(_ json: Json) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: json), as: UTF8.self)
    }

    /// Lieferung aus `Contracts/deliveries/valid/<name>`, nur mit neuer `deliveryId`. Merkt die `itemId` zum Zuruecknehmen.
    private func validDelivery(_ name: String) throws -> String {
        var file = try object(at: root().appendingPathComponent("Contracts/deliveries/valid/\(name)"))
        var delivery = try XCTUnwrap(file["delivery"] as? Json, "\(name): delivery fehlt")
        delivery["deliveryId"] = UUID().uuidString.lowercased()
        for item in (delivery["items"] as? [Json]) ?? [] { if let id = item["itemId"] as? String { itemIds.append(id) } }
        return text(delivery)
    }

    /// Tabata klassisch (Bestandsformat ohne Teile): Eingabe aus dem Vertragsbeispiel, als Lieferung /1 verpackt.
    private func tabataDelivery() throws -> String {
        let example = try object(at: root().appendingPathComponent("Contracts/deliveries/vertrag/zusatz-s1-tabata-klassisch.json"))
        var input = try XCTUnwrap(example["input"] as? Json)
        let why = try XCTUnwrap(input.removeValue(forKey: "why") as? String)
        input["kind"] = "program"; input["itemId"] = "claude.tabata-klassisch-193"; input["revision"] = 1
        itemIds.append("claude.tabata-klassisch-193")
        return text(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
                     "createdAt": "2026-12-05T10:15:00Z", "why": why, "items": [input]])
    }

    private func withdrawalJSON(_ ids: [String]) -> String {
        text(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-12-05T11:15:00Z", "why": "UI-Test Ruecknahme",
              "items": ids.map { ["kind": "withdrawal", "itemId": $0] as Json }])
    }

    // MARK: - Start und Suche

    private func launch(delivery: String? = nil) {
        app.launchArguments = ["enable-testing"]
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
        guard seconds > 0 else { return }
        let never = XCTestExpectation(description: "Wartezeit")
        never.isInverted = true
        _ = XCTWaiter().wait(for: [never], timeout: seconds)
    }

    private func waitUntil(_ predicate: String, _ element: XCUIElement, _ args: [Any] = [], timeout: TimeInterval) -> Bool {
        let exp = XCTNSPredicateExpectation(predicate: NSPredicate(format: predicate, argumentArray: args), object: element)
        return XCTWaiter().wait(for: [exp], timeout: timeout) == .completed
    }

    /// Aktueller Text des Elements oder nil, wenn es fehlt. Ueber `snapshot()` (wirft statt den Test abzubrechen), denn
    /// `exists` und danach `label` ist ein Wettlauf: verschwindet die Zeile dazwischen, scheitert der Test am Zugriff.
    private func currentLabel(_ element: XCUIElement) -> String? {
        (try? element.snapshot())?.label
    }

    /// Fragt in kurzem Takt ab; ein fehlendes Element ist kein Fehler, sondern "noch nicht da".
    private func waitForLabel(_ element: XCUIElement, contains: Bool = false, _ label: String, timeout: TimeInterval) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        repeat {
            if let current = currentLabel(element), contains ? current.contains(label) : current == label { return true }
            wait(seconds: 0.5)
        } while Date() < end
        return false
    }

    private func waitUntilGone(_ element: XCUIElement, timeout: TimeInterval) -> Bool {
        waitUntil("exists == false", element, timeout: timeout)
    }

    /// Wartet, bis das Element den Text `label` nicht mehr zeigt (verschwunden oder anderer Text).
    private func waitWhileLabel(_ element: XCUIElement, _ label: String, timeout: TimeInterval) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        repeat {
            guard currentLabel(element) == label else { return true }
            wait(seconds: 0.5)
        } while Date() < end
        return false
    }

    /// Rundenzeile in jeder Sprache: `<Teil> · <Wort> r / n` bzw. ohne Teil `<Wort> r / n`. Verglichen werden der Teilname
    /// (Lieferwert) am Anfang und die Ziffern am Ende.
    private struct Round: CustomStringConvertible {
        let part: String?
        let round: Int
        let of: Int
        func matches(_ label: String) -> Bool {
            guard label.hasSuffix(" \(round) / \(of)") else { return false }
            if let part { return label.hasPrefix(part + " · ") }
            return !label.contains("·")
        }
        var description: String { "\(part.map { $0 + " · " } ?? "")Runde \(round) / \(of)" }
    }

    private func waitForRound(_ round: Round, timeout: TimeInterval) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        repeat {
            if let current = currentLabel(roundLabel), round.matches(current) { return true }
            wait(seconds: 0.5)
        } while Date() < end
        return false
    }

    /// Wartet, bis die Seitenzeile existiert und eine andere Beschriftung als `label` traegt (Seitenwechsel).
    private func waitForOtherSide(than label: String, timeout: TimeInterval) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        repeat {
            if let current = currentLabel(element("workout.training.sideLabel")), current != label { return true }
            wait(seconds: 0.5)
        } while Date() < end
        return false
    }

    /// Beschriftung der rechten Seite (erste Seite eines beidseitigen Schritts), sobald die Seitenzeile erscheint.
    private func rightSideLabel(timeout: TimeInterval) -> String? {
        let side = element("workout.training.sideLabel")
        guard side.waitForExistence(timeout: timeout) else { return nil }
        return currentLabel(side)
    }

    /// Blaettert im Programm-Editor, indem auf einer sichtbaren Schrittzeile gezogen wird, nie ueber dem Rad
    /// "Wiederholungen" (ein Wischen darueber dreht das Rad und veraendert das Programm). `up` = weiter nach unten blaettern.
    /// Gezogen wird nur auf einer Zeile im mittleren Band des Fensters: am unteren Rand loest das Ziehen die Home-Geste aus
    /// (App geht in den Hintergrund), oben liegen die Knoepfe "Abbrechen"/"Speichern".
    private func dragEditorList(up: Bool) -> Bool {
        let window = app.windows.firstMatch.frame
        let band = (window.minY + window.height * 0.2)...(window.minY + window.height * 0.9)
        let rows = (0..<12).map { element("workout.setEditor.phaseRow.\($0)") }
            .filter { $0.exists && band.contains($0.frame.midY) }
        guard let row = rows.min(by: { abs($0.frame.midY - window.midY) < abs($1.frame.midY - window.midY) }) else { return false }
        let start = row.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: up ? -300 : 300)))
        return true
    }

    private func scrollUntilHittable(_ button: XCUIElement) {
        _ = button.waitForExistence(timeout: 20)
        for _ in 0..<10 where !button.isHittable { app.swipeUp() }
    }

    /// Startet das Programm aus der Liste (ohne etwas einzustellen). Liefert false, wenn die Zeile fehlt.
    private func startProgram(_ name: String) -> Bool {
        openWorkoutTab()
        let start = element("workout.programRow.\(name).start")
        guard start.waitForExistence(timeout: 30) else { return false }
        scrollUntilHittable(start)
        start.tap()
        app.handleProgramStartHealthPrompts()
        app.dismissHealthSheetIfAny()
        return true
    }

    // MARK: - Ablauf eines Programms

    /// Ein Schritt des erwarteten Ablaufs. `round` ist die erwartete Rundenzeile, `reps` nil = Zeitschritt.
    private struct Step {
        let round: Round
        let work: Int
        let rest: Int
        var reps: Int? = nil
        var both = false
        var hint: String? = nil
    }

    private var roundLabel: XCUIElement { element("workout.training.roundLabel") }
    private var roundLabelText: String { currentLabel(roundLabel) ?? "(Rundenzeile fehlt)" }
    private var doneButton: XCUIElement { element("workout.training.doneButton") }

    private func checkHint(_ hint: String?, _ ctx: String) {
        guard let hint else { return }
        let el = element("workout.training.hint")
        XCTAssertTrue(el.waitForExistence(timeout: 10), "Hinweis fehlt (\(ctx)): \(hint)")
        let snap = try? el.snapshot()
        XCTAssertTrue(snap?.label.contains(hint) == true || (snap?.value as? String)?.contains(hint) == true,
                      "Hinweis stimmt nicht (\(ctx)): \(snap?.label ?? "(fehlt)") statt \(hint)")
    }

    private func tapDone(_ ctx: String) {
        XCTAssertTrue(doneButton.waitForExistence(timeout: 10), "'Fertig' fehlt (\(ctx))")
        XCTAssertTrue(doneButton.isEnabled && doneButton.isHittable, "'Fertig' nicht tippbar (\(ctx))")
        doneButton.tap()
    }

    /// Restzeit, die nach dem letzten gespielten Schritt hoechstens noch laeuft (Ende nicht beobachtet); fuer `assertSessionEnds`.
    private var unobservedSeconds: TimeInterval = 0

    /// Spielt die Schritte der Reihe nach. Jede Anzeige wird abgefragt (nie fester Schlaf bis zum naechsten Schritt), mit
    /// eigener Frist ab Beginn des Wartens: 20 s plus die Zeit, die davor hoechstens noch laufen kann. Ist das Ende eines
    /// Schritts beobachtet ("Fertig" getippt, Seite beendet), ist das nur seine Pause; sonst (Zeitschritt ohne Seiten)
    /// kommen Arbeit und Pause dieses Schritts zur bisherigen Restzeit dazu, denn sein Beginn kann zu frueh erkannt sein.
    /// Gibt je Schritt den Zeitpunkt zurueck, an dem er erschien, und den, an dem "Fertig" getippt wurde (nur Wiederholungen).
    @discardableResult
    private func play(_ steps: [Step]) -> [(shown: Date, done: Date?)] {
        var log: [(shown: Date, done: Date?)] = []
        var pending: TimeInterval = 40   // erster Schritt: Start, Health-Hinweise, Vorlauf (Frist 60 s)
        for (i, step) in steps.enumerated() {
            let ctx = "Schritt \(i + 1): \(step.round)"
            let deadline = pending + 20
            // Anzeige: Wiederholungen ueber "n×", Zeit mit Hinweis ueber den Hinweis, sonst ueber den Text der Rundenzeile.
            if let reps = step.reps {
                XCTAssertTrue(waitForLabel(element("workout.training.repsCount"), "\(reps)×", timeout: deadline), "'\(reps)×' erscheint nicht (\(ctx))")
            } else if let hint = step.hint {
                XCTAssertTrue(waitForLabel(element("workout.training.hint"), contains: true, hint, timeout: deadline),
                              "Hinweis erscheint nicht (\(ctx))")
            } else {
                XCTAssertTrue(waitForRound(step.round, timeout: deadline),
                              "Rundenzeile zeigt nicht '\(step.round)' (\(ctx)): \(roundLabelText)")
            }
            let shown = Date()
            XCTAssertTrue(waitForRound(step.round, timeout: 10), "Rundenzeile zeigt nicht '\(step.round)' (\(ctx)): \(roundLabelText)")
            checkHint(step.hint, ctx)
            var doneAt: Date? = nil
            if step.reps != nil {
                var right: String? = nil
                if step.both {
                    right = rightSideLabel(timeout: 10)
                    XCTAssertNotNil(right, "'Rechte Seite' fehlt (\(ctx))")
                }
                wait(seconds: 5)   // bleibt stehen, bis "Fertig" getippt wird
                XCTAssertTrue(element("workout.training.repsCount").exists, "Wiederholungsschritt sprang von selbst weiter (\(ctx))")
                tapDone(ctx)
                if step.both {
                    XCTAssertTrue(element("workout.training.switchLabel").waitForExistence(timeout: 10), "Seitenwechsel fehlt (\(ctx))")
                    XCTAssertTrue(waitForOtherSide(than: right ?? "", timeout: 25), "'Linke Seite' fehlt (\(ctx))")
                    checkHint(step.hint, ctx + " links")
                    wait(seconds: 3)
                    tapDone(ctx + " links")
                }
                doneAt = Date()
            } else if step.both {
                let right = rightSideLabel(timeout: 10)
                XCTAssertNotNil(right, "'Rechte Seite' fehlt (\(ctx))")
                XCTAssertTrue(element("workout.training.switchLabel").waitForExistence(timeout: Double(step.work) + 20), "Seitenwechsel fehlt (\(ctx))")
                XCTAssertTrue(waitForOtherSide(than: right ?? "", timeout: 25), "'Linke Seite' fehlt (\(ctx))")
                let left = currentLabel(element("workout.training.sideLabel")) ?? ""
                checkHint(step.hint, ctx + " links")
                // Ende der linken Seite: die Seitenzeile verschwindet oder zeigt schon die rechte Seite des naechsten
                // beidseitigen Schritts (Pause 0, gewolltes Verhalten).
                XCTAssertTrue(waitWhileLabel(element("workout.training.sideLabel"), left, timeout: Double(step.work) + 20),
                              "Linke Seite endet nicht (\(ctx))")
            }
            log.append((shown, doneAt))
            if step.reps != nil || step.both {
                pending = Double(step.rest)
            } else {
                // Beginn sicher erkannt, wenn ein eigener Hinweis oder eine neue Rundenzeile ihn markiert; sonst kann der
                // Schritt schon waehrend des vorigen erkannt sein, dessen Restzeit dann dazukommt.
                let startSeen = step.hint != nil || (i > 0 && steps[i - 1].round.description != step.round.description)
                pending = (startSeen ? 0 : pending) + Double(step.work + step.rest)
            }
        }
        unobservedSeconds = pending
        return log
    }

    /// Nach dem letzten Schritt: die Sitzung endet, der Abspieler schliesst (Health-Hinweise werden quittiert).
    private func assertSessionEnds(within seconds: TimeInterval) {
        let end = Date().addingTimeInterval(seconds + unobservedSeconds)
        while Date() < end, roundLabel.exists {
            app.acknowledgeWriteFailedAlertIfAny()
            app.dismissHealthSheetIfAny()
            wait(seconds: 2)
        }
        XCTAssertFalse(roundLabel.exists, "Die Sitzung endet nicht: Rundenzeile steht noch")
    }

    // MARK: - Test 1: Lieferprobe (AC-1, AC-2)

    /// Verhalten (AC-1, AC-2): Given die Lieferung "Kraft zu Hause" ohne Zutun eingespeist, When das Programm gestartet wird,
    /// Then zeigt die Rundenzeile nacheinander Aufwaermen 1/1, Hauptteil 1/3 bis 3/3, Ausklang 1/1; Wiederholungsschritte warten
    /// auf "Fertig", das Rudern laeuft rechts, Wechsel, links; zwischen den Uebungen liegen 45 s Pause; die Kindhaltung endet
    /// nach 60 s ohne Tippen und die Sitzung endet.
    func testLieferprobeKraftZuHauseLaeuftOhneZutun() throws {
        launch(delivery: try validDelivery("program-kraft-zu-hause.json"))
        XCTAssertTrue(startProgram("Kraft zu Hause"), "Programmzeile 'Kraft zu Hause' fehlt: die Lieferung wurde nicht angenommen")
        var steps = [Step(round: Round(part: "Aufwärmen", round: 1, of: 1), work: 40, rest: 10),
                     Step(round: Round(part: "Aufwärmen", round: 1, of: 1), work: 30, rest: 0)]
        for r in 1...3 {
            let round = Round(part: "Hauptteil", round: r, of: 3)
            steps += [Step(round: round, work: 30, rest: 45, reps: 12),
                      Step(round: round, work: 30, rest: 45, reps: 15),
                      Step(round: round, work: 30, rest: 45, reps: 10, both: true)]
        }
        steps.append(Step(round: Round(part: "Ausklang", round: 1, of: 1), work: 60, rest: 0))
        let log = play(steps)
        // AC-2: nach "Fertig" bei den Liegestuetzen laeuft die Pause von 45 s (naechster Schritt fruehestens nach 40 s)
        let firstDone = try XCTUnwrap(log[2].done, "'Fertig' bei den Liegestuetzen nicht getippt")
        XCTAssertGreaterThanOrEqual(log[3].shown.timeIntervalSince(firstDone), 40, "Pause zwischen den Hauptteil-Uebungen kuerzer als 45 s")
        assertSessionEnds(within: 60)
    }

    // MARK: - Test 5: Raster (AC-3)

    /// Verhalten (AC-3): Given "Hüfte öffnen" ohne Zutun eingespeist, When es gestartet wird, Then zeigt jeder der fuenf Schritte
    /// seinen Hinweis, rechts, Wechsel, links (je 45 s), und die Sitzung endet.
    func testHuefteOeffnenLaeuftBisZumEndeMitHinweis() throws {
        launch(delivery: try validDelivery("program-huefte-oeffnen.json"))
        XCTAssertTrue(startProgram("Hüfte öffnen"), "Programmzeile 'Hüfte öffnen' fehlt: die Lieferung wurde nicht angenommen")
        let hints = ["Hüfte nach vorn sinken lassen.", "Knie sanft sinken lassen.", "Große, langsame Kreise.",
                     "Locker aus der Hüfte schwingen.", "Ruhig ausatmen."]
        play(hints.map { Step(round: Round(part: nil, round: 1, of: 1), work: 45, rest: 0, both: true, hint: $0) })
        assertSessionEnds(within: 60)
    }

    /// Verhalten (AC-3): Given "Rücken stabilisieren" ohne Zutun eingespeist, When es gestartet wird, Then zeigt die Rundenzeile
    /// Mobilisieren 1/1, Kraeftigen 1/2 und 2/2, Dehnen 1/1; jeder der sechs Schritte zeigt seinen Hinweis; die Sitzung endet.
    func testPhysioLaeuftBisZumEndeMitHinweis() throws {
        launch(delivery: try validDelivery("program-physio-ruecken.json"))
        XCTAssertTrue(startProgram("Rücken stabilisieren"), "Programmzeile 'Rücken stabilisieren' fehlt: die Lieferung wurde nicht angenommen")
        var steps = [Step(round: Round(part: "Mobilisieren", round: 1, of: 1), work: 30, rest: 10, reps: 10, hint: "Langsam mit dem Atem bewegen."),
                     Step(round: Round(part: "Mobilisieren", round: 1, of: 1), work: 30, rest: 15, hint: "Schultern weg von den Ohren, nur so weit wie angenehm.")]
        for r in 1...2 {
            let round = Round(part: "Kräftigen", round: r, of: 2)
            steps += [Step(round: round, work: 30, rest: 30, reps: 12, hint: "Becken anheben, ohne ins Hohlkreuz zu gehen."),
                      Step(round: round, work: 30, rest: 30, reps: 8, both: true, hint: "Unteren Rücken am Boden halten.")]
        }
        steps += [Step(round: Round(part: "Dehnen", round: 1, of: 1), work: 45, rest: 10, hint: "Rücken lang, Atem fließen lassen."),
                  Step(round: Round(part: "Dehnen", round: 1, of: 1), work: 60, rest: 0, hint: "Stirn ablegen, ruhig ausatmen.")]
        play(steps)
        assertSessionEnds(within: 60)
    }

    // MARK: - Test 7: Bestand (AC-6)

    /// Verhalten (Bestandsschutz, AC-6): Given Tabata klassisch (rounds und steps, keine Teile), When es gestartet wird,
    /// Then zeigt die Rundenzeile "Runde 1 / 4" ohne Teilnamen und ohne "·".
    func testProgrammOhneTeileZeigtBisherigeRundenzeile() throws {
        launch(delivery: try tabataDelivery())
        XCTAssertTrue(startProgram("Tabata klassisch"), "Programmzeile 'Tabata klassisch' fehlt")
        let round = roundLabel
        XCTAssertTrue(round.waitForExistence(timeout: 60), "Rundenzeile erscheint nicht")
        XCTAssertTrue(Round(part: nil, round: 1, of: 4).matches(round.label), "Rundenzeile zeigt nicht 'Runde 1 / 4': \(round.label)")
        XCTAssertFalse(round.label.contains("·"), "Teilanzeige ohne Teile")
    }

    // MARK: - Test 8: Editor (AC-7)

    /// Verhalten (AC-7): Given "Kraft zu Hause" ist geliefert, When das Bearbeiten-Blatt geoeffnet und ohne Aenderung geschlossen wird,
    /// Then zeigt es die 12 ausgerollten Schritte ohne Teilnamen, und das Programm startet danach weiter mit "Aufwärmen · Runde 1 / 1".
    func testEditorZeigtAusgerollteSchritteUndBehaeltTeile() throws {
        launch(delivery: try validDelivery("program-kraft-zu-hause.json"))
        openWorkoutTab()
        let edit = element("workout.programRow.Kraft zu Hause.edit")
        XCTAssertTrue(edit.waitForExistence(timeout: 30), "Programmzeile 'Kraft zu Hause' fehlt: die Lieferung wurde nicht angenommen")
        scrollUntilHittable(edit)
        edit.tap()
        let save = element("workout.setEditor.save")
        XCTAssertTrue(save.waitForExistence(timeout: 15), "Programm-Editor oeffnet nicht")
        let last = element("workout.setEditor.phaseRow.11")
        XCTAssertTrue(element("workout.setEditor.phaseRow.0").waitForExistence(timeout: 10), "Schritt 1 fehlt im Editor")
        for _ in 0..<12 where !(last.exists && last.isHittable) {
            XCTAssertTrue(dragEditorList(up: true), "Keine sichtbare Schrittzeile zum Blaettern im Editor")
        }
        XCTAssertTrue(last.exists, "Schritt 12 fehlt im Editor")
        XCTAssertFalse(element("workout.setEditor.phaseRow.12").exists, "Mehr als 12 Schritte im Editor")
        let editorTexts = app.staticTexts.allElementsBoundByIndex.map(\.label)
        for part in ["Aufwärmen", "Hauptteil", "Ausklang"] {  // Teilnamen aus der Lieferung
            XCTAssertFalse(editorTexts.contains { $0.contains(part) }, "Teilname '\(part)' im Editor sichtbar")
        }
        for _ in 0..<8 where !(save.exists && save.isHittable) {
            XCTAssertTrue(dragEditorList(up: false), "Keine sichtbare Schrittzeile zum Blaettern im Editor")
        }
        save.tap()
        XCTAssertTrue(waitUntilGone(save, timeout: 10), "Programm-Editor schliesst nicht")
        XCTAssertTrue(startProgram("Kraft zu Hause"))
        XCTAssertTrue(waitForRound(Round(part: "Aufwärmen", round: 1, of: 1), timeout: 60), "Teile nach dem Editor verloren: \(roundLabelText)")
    }

    // MARK: - Test 9: Ruecknahme (AC-8)

    /// Verhalten (AC-8): Given "Kraft zu Hause" ist geliefert, When die Ruecknahme derselben `itemId` eingespeist wird,
    /// Then ist das Programm aus der Programmliste verschwunden.
    func testRuecknahmeEntferntProgramm() throws {
        launch(delivery: try validDelivery("program-kraft-zu-hause.json"))
        openWorkoutTab()
        let row = element("workout.programRow.Kraft zu Hause.start")
        XCTAssertTrue(row.waitForExistence(timeout: 30), "Programmzeile 'Kraft zu Hause' fehlt: die Lieferung wurde nicht angenommen")
        app.terminate()
        launch(delivery: withdrawalJSON(["claude.kraft-zu-hause"]))
        openWorkoutTab()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'workout.programRow.'")).firstMatch
            .waitForExistence(timeout: 30), "Keine Programmzeile sichtbar")
        XCTAssertTrue(waitUntilGone(element("workout.programRow.Kraft zu Hause.start"), timeout: 15), "Programm nach der Ruecknahme noch in der Liste")
    }
}
