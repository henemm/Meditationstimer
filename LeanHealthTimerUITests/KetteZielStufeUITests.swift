//
//  KetteZielStufeUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #233 (S12 Schnitt 1, Epic #160), Ziel-Stufe S8 in der geschlossenen Kette: Lieferung aus dem Paar -> App ->
//  Karte, die sich aus einer ECHTEN Sitzung fuellt (`uitest-seed-session`, Health-Fenster nur ueber `HealthSheetHelper`).
//  Spec: DOCS/specs/features/feature-233-wirkung-gewohnheiten.md (AC-G15, AC-G21 bis AC-G23).
//  Aufruf: ./Scripts/run-uitests.sh KetteZielStufeUITests/<Methode>   (oder KetteZielStufeUITests/)
//
//  Paare: s8-meditation-einueben (Stufen 2, 5, 10 Minuten Meditation; am ersten Tag gilt 2 Minuten),
//  zusatz-s8-bewegung-am-tag (Workout, 20 Minuten), zusatz-s8-noalc (Quelle Tracker NoAlc).
//  Geprueft wird ueber Kennungen und Existenz (`challengeDoneState`, `challengeAutoLabel_<itemId>`,
//  `challengeGoalLine_<itemId>`, `challengeImpulseText`), nie ueber deutschen Text. Jeder Seed-Lauf setzt
//  `UITEST_SEED_RESET=1` (eigene Sitzungen von heute vorher weg), damit kein Test vom Vortest abhaengt.
//  `startDaysAgo` wirkt erst, wenn `ChainDelivery` es anwendet (E3).
//

import XCTest

final class KetteZielStufeUITests: KetteUITestCase {

    private let meditation = "s8-meditation-einueben.json"
    private let bewegung = "zusatz-s8-bewegung-am-tag.json"
    private let noalc = "zusatz-s8-noalc.json"

    // MARK: - Kennungen und Lesen

    private func autoLabelId(_ d: ChainDelivery.Item) -> String { "challengeAutoLabel_\(d.itemId)" }
    private func goalLineId(_ d: ChainDelivery.Item) -> String { "challengeGoalLine_\(d.itemId)" }

    private func stages(_ d: ChainDelivery.Item) -> [[String: Any]] { itemDict(d)["stages"] as? [[String: Any]] ?? [] }

    /// Minuten des Ziels der ersten Stufe (`stages[0].content.goal.minutes`).
    private func firstGoalMinutes(_ d: ChainDelivery.Item) -> Int? {
        let goal = (stages(d).first?["content"] as? [String: Any])?["goal"] as? [String: Any]
        return goal?["minutes"] as? Int
    }

    private func numbers(in text: String) -> [Int] { text.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) } }

    // MARK: - Zustand der Karte

    /// Wartet auf "Erledigt" der Karte. Kam die Sitzung erst nach dem ersten Laden an, holt ein Hintergrund-Zyklus das Neuladen nach.
    private func waitForDone(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        if inCard(d, doneStateId).waitForExistence(timeout: 10) { return }
        backgroundAndReturn()
        openTab(2)
        waitForCard(d, file: file, line: line)
        XCTAssertTrue(inCard(d, doneStateId).waitForExistence(timeout: 15),
                      "\(doneStateId) fehlt: die Sitzung hat den Tag nicht gefuellt", file: file, line: line)
    }

    /// Die Karte muss nach Sitzung UND Neuladen offen bleiben: erst Neuladen erzwingen, dann Abwesenheit pruefen.
    private func assertStaysOpen(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        waitForCard(d, file: file, line: line)
        XCTAssertTrue(inCard(d, goalLineId(d)).waitForExistence(timeout: 10), "\(goalLineId(d)) fehlt: Karte nicht geladen", file: file, line: line)
        backgroundAndReturn()
        openTab(2)
        waitForCard(d, file: file, line: line)
        XCTAssertFalse(inCard(d, doneStateId).waitForExistence(timeout: 8),
                       "\(doneStateId) darf nicht erscheinen: die Sitzung erfuellt das Ziel nicht", file: file, line: line)
    }

    private func assertNoManualEntry(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(inCard(d, completeButtonId).exists, "Knopf \(completeButtonId) darf an einer Ziel-Karte nicht stehen", file: file, line: line)
        XCTAssertEqual(card(d).textFields.count + card(d).textViews.count, 0, "Ziel-Karte hat ein Eingabefeld", file: file, line: line)
        let scales = card(d).descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", checkinScalePrefix))
        XCTAssertEqual(scales.count, 0, "Ziel-Karte hat eine Skala", file: file, line: line)
    }

    // MARK: - AC-G15 Meditation

    /// Verhalten: Eine Sitzung von genau 2 Minuten (echt in Health geschrieben) fuellt den Tag der Ziel-Stufe: `challengeDoneState`
    /// da, `challengeAutoLabel_<itemId>` da, kein Knopf zum Eintragen.
    func testSitzungFuelltTagDerZielStufe() throws {
        let d = try ChainDelivery(meditation, startDaysAgo: 0).base()
        XCTAssertEqual(firstGoalMinutes(d), 2, "Die erste Stufe der Datei muss 2 Minuten Meditation verlangen")
        start(d, seed: KetteSeed(kind: "meditation", minutes: "2"))
        waitForCard(d)
        XCTAssertTrue(inCard(d, autoLabelId(d)).waitForExistence(timeout: 10), "\(autoLabelId(d)) fehlt")
        XCTAssertTrue(inCard(d, goalLineId(d)).waitForExistence(timeout: 10), "\(goalLineId(d)) fehlt")
        waitForDone(d)
        assertNoManualEntry(d)
    }

    /// Verhalten: Eine Sitzung von 1 Minute fuellt den Tag (Ziel 2 Minuten) nicht: `challengeDoneState` fehlt.
    func testZuWenigMinutenFuelltNicht() throws {
        let d = try ChainDelivery(meditation, startDaysAgo: 0).base()
        start(d, seed: KetteSeed(kind: "meditation", minutes: "1"))
        assertStaysOpen(d)
        assertNoManualEntry(d)
    }

    /// Verhalten: Die Variante `minutes-andere` setzt das Stufenziel auf 3 Minuten: 2 Minuten fuellen nicht, 3 Minuten fuellen.
    func testVarianteMinutesAendertSchwelle() throws {
        let zwei = try ChainDelivery(meditation, startDaysAgo: 0).variant("minutes-andere")
        XCTAssertEqual(firstGoalMinutes(zwei), 3, "Die Variante minutes-andere muss 3 Minuten verlangen")
        start(zwei, seed: KetteSeed(kind: "meditation", minutes: "2"))
        assertStaysOpen(zwei)
        app.terminate()

        let drei = try ChainDelivery(meditation, startDaysAgo: 0).variant("minutes-andere")
        start(drei, seed: KetteSeed(kind: "meditation", minutes: "3"), reset: true)
        waitForCard(drei)
        waitForDone(drei)
    }

    // MARK: - AC-G15 Gemischte Stufen

    /// Verhalten: Gemischte Stufen (Variante `stufen-gemischt`: Impuls-Stufe, dann Ziel-Stufe) zeigen am Impuls-Tag den Impuls
    /// (`challengeImpulseText`, keine Ziel-Zeile) und am ersten Tag der Ziel-Stufe die Ziel-Zeile (`challengeGoalLine_<itemId>`,
    /// kein Impuls).
    func testGemischteStufenZeigenJeTagDieRichtigeZeile() throws {
        let probe = try ChainDelivery(meditation).variant("stufen-gemischt")
        let impulseDays = try XCTUnwrap(stages(probe).first?["days"] as? Int, "Variante stufen-gemischt: erste Stufe ohne days")
        let firstContent = stages(probe).first?["content"] as? [String: Any]
        XCTAssertEqual(firstContent?["type"] as? String, "impulses", "Die erste Stufe der Variante muss eine Impuls-Stufe sein")
        XCTAssertEqual(stages(probe).dropFirst().first.flatMap { ($0["content"] as? [String: Any])?["type"] as? String }, "goal",
                       "Die zweite Stufe der Variante muss eine Ziel-Stufe sein")

        let impulseDay = try ChainDelivery(meditation, startDaysAgo: 0).variant("stufen-gemischt")
        start(impulseDay)
        waitForCard(impulseDay)
        XCTAssertTrue(inCard(impulseDay, "challengeImpulseText").waitForExistence(timeout: 10), "Impuls-Tag: challengeImpulseText fehlt")
        XCTAssertFalse(inCard(impulseDay, goalLineId(impulseDay)).exists, "Impuls-Tag: Ziel-Zeile darf nicht stehen")
        app.terminate()

        let goalDay = try ChainDelivery(meditation, startDaysAgo: impulseDays).variant("stufen-gemischt")
        start(goalDay, reset: true)
        waitForCard(goalDay)
        XCTAssertTrue(inCard(goalDay, goalLineId(goalDay)).waitForExistence(timeout: 10), "Ziel-Tag: \(goalLineId(goalDay)) fehlt")
        XCTAssertFalse(inCard(goalDay, "challengeImpulseText").exists, "Ziel-Tag: challengeImpulseText darf nicht stehen")
    }

    // MARK: - AC-G15 Workout und Tracker

    /// Verhalten: "Bewegung am Tag" (20 Minuten Workout): 19 Minuten Workout fuellen den Tag nicht, 20 Minuten Workout fuellen ihn.
    func testBewegungAmTagFuelltNachWorkout() throws {
        let knapp = try ChainDelivery(bewegung, startDaysAgo: 0).base()
        XCTAssertEqual(firstGoalMinutes(knapp), 20, "Die Stufe der Datei muss 20 Minuten verlangen")
        start(knapp, seed: KetteSeed(kind: "workout", minutes: "19"))
        assertStaysOpen(knapp)
        app.terminate()

        let genau = try ChainDelivery(bewegung, startDaysAgo: 0).base()
        start(genau, seed: KetteSeed(kind: "workout", minutes: "20"), reset: true)
        waitForCard(genau)
        waitForDone(genau)
        assertNoManualEntry(genau)
    }

    /// Verhalten: 20 Minuten Meditation zaehlen fuer "Bewegung am Tag" nicht (nur Workout-Minuten).
    func testBewegungAmTagMeditationZaehltNicht() throws {
        let d = try ChainDelivery(bewegung, startDaysAgo: 0).base()
        start(d, seed: KetteSeed(kind: "meditation", minutes: "20"))
        assertStaysOpen(d)
    }

    /// Verhalten: Die Karte mit Quelle Tracker NoAlc zeigt Ziel-Zeile und Unterzeile "fuellt sich von selbst", ohne Eintragen-Knopf.
    func testNoalcKarteIstQuelleTracker() throws {
        let d = try ChainDelivery(noalc, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        XCTAssertTrue(inCard(d, goalLineId(d)).waitForExistence(timeout: 10), "\(goalLineId(d)) fehlt")
        XCTAssertTrue(inCard(d, autoLabelId(d)).waitForExistence(timeout: 10), "\(autoLabelId(d)) fehlt")
        assertNoManualEntry(d)
    }

    // MARK: - AC-G21 Neustart

    /// Verhalten: Die Ziel-Stufe uebersteht einen Neustart ohne Lieferung, ohne Reset und ohne neue Sitzung: dieselbe Karte,
    /// Ziel-Zeile da, der Tag bleibt von der echten Sitzung gefuellt.
    func testZielStufeUeberstehtNeustart() throws {
        let d = try ChainDelivery(meditation, startDaysAgo: 0).base()
        start(d, seed: KetteSeed(kind: "meditation", minutes: "2"))
        waitForCard(d)
        waitForDone(d)
        restart()
        waitForCard(d)
        XCTAssertTrue(inCard(d, goalLineId(d)).waitForExistence(timeout: 10), "\(goalLineId(d)) fehlt nach dem Neustart")
        waitForDone(d)
    }

    // MARK: - AC-G22 Aendern

    /// Verhalten: `update.delivery` in denselben Speicher: genau eine Karte, die Ziel-Zeile nennt die Minuten der geaenderten
    /// Fassung. Die Aenderung der Datei muss sichtbar sein: Minuten der ersten Stufe oder Stufenzahl unterscheiden sich.
    func testUpdateAendertZielStufe() throws {
        let pair = try ChainDelivery(meditation, startDaysAgo: 0)
        let vorher = try pair.base()
        let nachher = try pair.update()
        XCTAssertEqual(nachher.itemId, vorher.itemId, "update.delivery gilt derselben itemId")
        let minutesVorher = try XCTUnwrap(firstGoalMinutes(vorher))
        let minutesNachher = try XCTUnwrap(firstGoalMinutes(nachher), "update: erste Stufe ist keine Ziel-Stufe")
        XCTAssertTrue(minutesVorher != minutesNachher || stages(vorher).count != stages(nachher).count,
                      "Das update der Datei aendert nichts Sichtbares (Minuten der ersten Stufe, Stufenzahl)")

        start(vorher)
        waitForCard(vorher)
        let lineVorher = inCard(vorher, goalLineId(vorher))
        XCTAssertTrue(lineVorher.waitForExistence(timeout: 10), "\(goalLineId(vorher)) fehlt")
        XCTAssertTrue(numbers(in: lineVorher.label).contains(minutesVorher), "Ziel-Zeile nennt nicht \(minutesVorher): \(lineVorher.label)")
        app.terminate()

        launch(delivery: nachher, seed: nil, reset: false)
        openTab(2)
        waitForCard(nachher)
        let lineNachher = inCard(nachher, goalLineId(nachher))
        XCTAssertTrue(lineNachher.waitForExistence(timeout: 10), "\(goalLineId(nachher)) fehlt nach dem Update")
        XCTAssertTrue(numbers(in: lineNachher.label).contains(minutesNachher),
                      "Ziel-Zeile zeigt nicht die geaenderte Fassung (\(minutesNachher) Minuten): \(lineNachher.label)")
        XCTAssertEqual(allCards().count, 1, "Nach dem Update darf genau eine Karte unter Heute stehen")
    }

    // MARK: - AC-G23 Zuruecknehmen

    /// Verhalten: `withdraw.delivery` in denselben Speicher: die Karte verschwindet aus "Heute", nichts bleibt geplant
    /// (keine Karte, keine Stufe, keine Ziel-Zeile).
    func testWithdrawNimmtZielStufeAusHeute() throws {
        let pair = try ChainDelivery(meditation, startDaysAgo: 0)
        let d = try pair.base()
        start(d)
        waitForCard(d)
        app.terminate()

        let withdraw = try pair.withdraw()
        XCTAssertEqual(withdraw.itemId, d.itemId, "withdraw.delivery gilt derselben itemId")
        launch(delivery: withdraw, seed: nil, reset: false)
        openTab(2)
        assertNothingPlanned(d)
    }
}
