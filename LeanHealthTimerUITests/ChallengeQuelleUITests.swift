//
//  ChallengeQuelleUITests.swift
//  LeanHealthTimerUITests
//
//  #213 (S8/11): Die Karte "Heute" fuellt sich von selbst aus Meditation, Workout oder Tracker.
//  Spec: DOCS/specs/features/feature-213-karte-quelle.md (AC-1 bis AC-4, AC-7, AC-8).
//  TDD RED #233 (zweite rote Phase, AC-G-39, AC-G-46): auf die Kette umgehaengt.
//  Aufruf: ./Scripts/run-uitests.sh ChallengeQuelleUITests/<Methode>   (oder ChallengeQuelleUITests/)
//
//  Lieferprobe: Jede Lieferung kommt ueber `ChainDelivery` aus einem Paar unter Contracts/deliveries/vertrag/
//  (`s8-meditation-einueben`, `zusatz-s8-bewegung-am-tag`, `zusatz-s8-noalc`), eingespeist per `uitest-claude-apply`.
//  Das Meditations-Paar traegt drei Ziel-Stufen (2, 5, 10 Minuten); die Tests hier laufen in der dritten Stufe
//  (Start vor 14 Tagen, Ziel 10 Minuten), damit die Aussagen "9 Minuten reichen nicht, 10 schon" erhalten bleiben.
//  Geprueft wird ueber Kennungen, ihre Werte und Zustaende, nie ueber Text der App; keine Sprache erzwungen.
//
//  Sitzungen (Health-Persistenz): Der Simulator behaelt geschriebene Sitzungen ueber Tests und Starts hinweg. Jeder Lauf
//  mit `uitest-seed-session` setzt `UITEST_SEED_RESET=1` (Helfer `launch`): die App loescht vorher ihre eigenen Sitzungen.
//  Laeufe OHNE Sitzung (AC-1, AC-7, der zweite Start in AC-8) fassen Health nicht an.
//

import XCTest

final class ChallengeQuelleUITests: KetteUITestCase {

    private let meditation = "s8-meditation-einueben.json"
    private let bewegung = "zusatz-s8-bewegung-am-tag.json"
    private let noalc = "zusatz-s8-noalc.json"
    /// Start vor 14 Tagen: heute ist Tag 1 der dritten Stufe (7 + 7 Tage davor).
    private let thirdStageDaysAgo = 14

    // MARK: - Kennungen und Lesen

    private func autoLabelId(_ d: ChainDelivery.Item) -> String { "challengeAutoLabel_\(d.itemId)" }
    private func goalLineId(_ d: ChainDelivery.Item) -> String { "challengeGoalLine_\(d.itemId)" }

    /// Ziel der Stufe `index` (`stages[index].content.goal`).
    private func goal(_ d: ChainDelivery.Item, stage index: Int) -> [String: Any] {
        let stages = itemDict(d)["stages"] as? [[String: Any]] ?? []
        guard stages.indices.contains(index) else { return [:] }
        return (stages[index]["content"] as? [String: Any])?["goal"] as? [String: Any] ?? [:]
    }

    /// Meditations-Paar in der dritten Stufe; prueft, dass die Lieferung dort 10 Minuten Meditation verlangt.
    private func meditationThirdStage() throws -> ChainDelivery.Item {
        let d = try ChainDelivery(meditation, startDaysAgo: thirdStageDaysAgo).base()
        XCTAssertEqual(goal(d, stage: 2)["type"] as? String, "meditation", "Die dritte Stufe des Paares muss Meditation zaehlen")
        XCTAssertEqual(goal(d, stage: 2)["minutes"] as? Int, 10, "Die dritte Stufe des Paares muss 10 Minuten verlangen")
        return d
    }

    // MARK: - Zustand der Karte

    /// Wartet auf "Erledigt" der Karte. Kam die Sitzung erst nach dem ersten Laden an, holt ein Hintergrund-Zyklus
    /// das Neuladen nach (Vordergrund laedt neu).
    private func waitForDone(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        if inCard(d, doneStateId).waitForExistence(timeout: 10) { return }
        backgroundAndReturn()
        openTab(2)
        waitForCard(d, file: file, line: line)
        XCTAssertTrue(inCard(d, doneStateId).waitForExistence(timeout: 15),
                      "\(doneStateId) fehlt: die Quelle hat den Tag nicht erfuellt", file: file, line: line)
    }

    /// Die Karte muss nach Sitzung UND Neuladen offen bleiben: erst Neuladen erzwingen, dann Abwesenheit pruefen.
    private func assertStaysOpen(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        waitForCard(d, file: file, line: line)
        backgroundAndReturn()
        openTab(2)
        waitForCard(d, file: file, line: line)
        XCTAssertFalse(inCard(d, doneStateId).waitForExistence(timeout: 8),
                       "\(doneStateId) darf nicht erscheinen: die Quelle erfuellt das Ziel nicht", file: file, line: line)
    }

    private func assertNoManualEntryOnCard(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(inCard(d, completeButtonId).exists, "Knopf \(completeButtonId) darf an einer Ziel-Karte nicht stehen", file: file, line: line)
        XCTAssertEqual(card(d).textFields.count + card(d).textViews.count, 0, "Ziel-Karte hat ein Eingabefeld", file: file, line: line)
        let scales = card(d).descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", checkinScalePrefix))
        XCTAssertEqual(scales.count, 0, "Ziel-Karte hat eine Skala (\(checkinScalePrefix)*)", file: file, line: line)
    }

    // MARK: - AC-1 (Lieferprobe, erster roter Test)

    /// Verhalten: "Meditation einueben" (in der dritten Stufe 10 Minuten Meditation taeglich) laeuft ohne Zutun:
    /// "Heute" zeigt die Karte mit Ziel-Zeile (Wert `meditation:10`) und der Unterzeile "fuellt sich von selbst",
    /// ohne Knopf zum Eintragen.
    func testMeditationEinuebenFuelltSichVonSelbst() throws {
        let d = try meditationThirdStage()
        start(d)
        waitForCard(d)
        XCTAssertTrue(inCard(d, autoLabelId(d)).waitForExistence(timeout: 10), "\(autoLabelId(d)) fehlt (Unterzeile)")
        let goalLine = inCard(d, goalLineId(d))
        XCTAssertTrue(goalLine.waitForExistence(timeout: 10), "\(goalLineId(d)) fehlt (Ziel-Zeile)")
        XCTAssertEqual(goalLine.value as? String, "meditation:10", "Ziel-Zeile nennt nicht die gelieferten 10 Minuten Meditation")
        assertNoManualEntryOnCard(d)
    }

    // MARK: - AC-2

    /// Verhalten: Eine Meditationssitzung von 10 Minuten (echt in Health geschrieben) erfuellt den Tag ohne Zutun.
    func testMeditationSitzungErfuelltTag() throws {
        let d = try meditationThirdStage()
        start(d, seed: KetteSeed(kind: "meditation", minutes: "10"))
        waitForCard(d)
        waitForDone(d)
        assertNoManualEntryOnCard(d)
    }

    /// Verhalten: 4 + 5 Minuten (zusammen 9) erfuellen das Ziel von 10 nicht; 4 + 6 (zusammen 10) schon.
    /// Unabhaengigkeit vom Vortest: jeder Lauf mit Sitzung loescht vorher die eigenen Sitzungen.
    func testNeunMinutenErfuellenNichtUndZusammenZehnSchon() throws {
        let first = try meditationThirdStage()
        start(first, seed: KetteSeed(kind: "meditation", minutes: "4,5"))
        assertStaysOpen(first)
        app.terminate()

        let second = try meditationThirdStage()
        start(second, seed: KetteSeed(kind: "meditation", minutes: "4,6"))   // nimmt die erste Lieferung vorher zurueck
        waitForCard(second)
        waitForDone(second)
    }

    // MARK: - AC-3

    /// Verhalten: "Bewegung am Tag" (20 Minuten Workout): ein Workout von 20 Minuten erfuellt den Tag,
    /// eine Meditation von 20 Minuten nicht (nur Workout-Minuten zaehlen).
    func testBewegungAmTagNurWorkoutZaehlt() throws {
        let a = try ChainDelivery(bewegung, startDaysAgo: 0).base()
        XCTAssertEqual(goal(a, stage: 0)["type"] as? String, "workout", "Das Paar muss Workout zaehlen")
        XCTAssertEqual(goal(a, stage: 0)["minutes"] as? Int, 20, "Das Paar muss 20 Minuten verlangen")
        start(a, seed: KetteSeed(kind: "workout", minutes: "20"))
        waitForCard(a)
        waitForDone(a)
        app.terminate()

        let b = try ChainDelivery(bewegung, startDaysAgo: 0).base()
        start(b, seed: KetteSeed(kind: "meditation", minutes: "20")) // der Lauf entfernt das Workout des ersten Laufs
        assertStaysOpen(b)
    }

    // MARK: - AC-4

    /// Verhalten (#229 AC-33): Quelle Tracker NoAlc: Der NoAlc-Eintrag im Tracker-Reiter fuellt die Karte, auf der Karte wird
    /// nichts eingetragen. NoAlc-Stichtag 18 Uhr: die App-Uhr steht fest (`uitest-now`), je Zweig ein eigener Test.
    /// Ab 18:00 zaehlt der Eintrag fuer den "heutigen" Kalendertag der App-Uhr, die Karte ist erledigt. Davor zaehlt er
    /// fuer den Vortag; die heutige Karte bleibt offen (Karte existiert, kein Erledigt).
    private func pruefeTrackerQuelleFuelltKarteAusNoAlcEintrag(abend: Bool) throws {
        festeUhr = abend ? FesteUhr.gestern2000 : FesteUhr.gestern1000
        let d = try ChainDelivery(noalc, startDaysAgo: 0).base()
        XCTAssertEqual(goal(d, stage: 0)["trackerId"] as? String, "builtin.noalc", "Das Paar muss auf builtin.noalc zeigen")
        start(d)
        waitForCard(d)
        XCTAssertTrue(inCard(d, autoLabelId(d)).waitForExistence(timeout: 10), "\(autoLabelId(d)) fehlt (Tracker-Quelle fuellt sich selbst)")
        XCTAssertFalse(inCard(d, doneStateId).exists, "Vor dem NoAlc-Eintrag darf nichts erledigt sein")

        // NoAlc-Eintrag ueber den vorhandenen Weg (Stufen-Knopf mit Kennung), danach Neuladen ueber Reiterwechsel
        tapNoAlcSteady()
        waitForCard(d)

        if abend {
            waitForDone(d)
        } else {
            XCTAssertFalse(inCard(d, doneStateId).waitForExistence(timeout: 8),
                           "Vor 18 Uhr zaehlt der NoAlc-Eintrag fuer gestern; die heutige Karte bleibt offen")
        }
        assertNoManualEntryOnCard(d)
    }

    /// Verhalten (#229 AC-33): App-Uhr gestern 10:00 (vor 18 Uhr): die Karte bleibt offen.
    func testTrackerQuelleVorAchtzehnUhrKarteBleibtOffen() throws {
        try pruefeTrackerQuelleFuelltKarteAusNoAlcEintrag(abend: false)
    }

    /// Verhalten (#229 AC-33): App-Uhr gestern 20:00 (ab 18 Uhr): die Karte ist erledigt.
    func testTrackerQuelleAbAchtzehnUhrKarteErledigt() throws {
        try pruefeTrackerQuelleFuelltKarteAusNoAlcEintrag(abend: true)
    }

    // MARK: - AC-7

    /// Verhalten: Die Karte hat keine Oberflaeche, um Quelle oder Ziel zu waehlen oder etwas einzutragen:
    /// Menue mit genau einem Eintrag (beenden), kein Textfeld, keine Skala, kein Abschliessen-Knopf.
    func testKarteHatKeineQuellenwahl() throws {
        let d = try meditationThirdStage()
        start(d)
        waitForCard(d)
        XCTAssertTrue(inCard(d, goalLineId(d)).waitForExistence(timeout: 10),
                      "\(goalLineId(d)) fehlt: ohne Ziel-Zeile ist die Pruefung der Karte wertlos")
        assertNoManualEntryOnCard(d)

        openChallengeMenu(d)
        XCTAssertEqual(openMenuEntryCount(containing: challengeMenuEndId(d)), 1,
                       "Menue darf genau einen Eintrag haben (keine Wahl von Quelle oder Ziel)")
        app.dismissQuestionBubble()
    }

    // MARK: - AC-8

    /// Verhalten: Beenden entfernt die Karte (sie steht auch nicht in der Gewohnheitsleiste), die gespeicherte Sitzung
    /// bleibt: dieselbe Lieferung erneut (ohne neue Sitzung) zeigt den heutigen Tag sofort erledigt.
    func testBeendenLaesstSitzungenStehen() throws {
        let pair = try ChainDelivery(meditation, startDaysAgo: thirdStageDaysAgo)
        let d = try meditationThirdStage()
        start(d, seed: KetteSeed(kind: "meditation", minutes: "10"))
        waitForCard(d)
        waitForDone(d) // Vorbedingung: Sitzung ist gespeichert und gelesen

        endChallengeViaMenu(d)
        assertNotInHabitStrip(d)

        // Erneut einspeisen, KEINE Sitzung: die alte liegt weiter in Health. Das Paar traegt eine feste Kennung; damit
        // dieselbe Fassung noch einmal wirkt, nimmt die Ruecknahme des Paares den beendeten Rahmen vorher weg.
        // Kein Zuruecksetzen des Speichers, Health wird nicht angefasst.
        app.terminate()
        launch(delivery: try pair.withdraw(), seed: nil, reset: false)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste fehlt nach der Ruecknahme")
        app.terminate()

        let again = try pair.base()
        launch(delivery: again, seed: nil, reset: false)
        openTab(2)
        waitForCard(again)
        waitForDone(again)
    }
}
