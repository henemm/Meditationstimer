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

    /// Wert von `challengeDots` (je Tag `x`, `o` oder `-`).
    private func dotsValue(_ d: ChainDelivery.Item) -> String {
        let dots = inCard(d, "challengeDots")
        XCTAssertTrue(dots.waitForExistence(timeout: 10), "challengeDots fehlt in \(cardId(d))")
        return dots.value as? String ?? ""
    }

    private func dot(_ value: String, _ index: Int) -> String {
        index < value.count ? String(value[value.index(value.startIndex, offsetBy: index)]) : ""
    }

    /// Wartet bis zu 15 s, dass der Tag `index` in `challengeDots` erfuellt ist; holt bei Bedarf ein Neuladen nach.
    private func waitForDot(_ d: ChainDelivery.Item, index: Int) -> String {
        let deadline = Date().addingTimeInterval(15)
        var reloaded = false
        while Date() < deadline {
            let value = dotsValue(d)
            if dot(value, index) == "x" { return value }
            if !reloaded, Date().addingTimeInterval(8) > deadline {
                backgroundAndReturn(); openTab(2); waitForCard(d); reloaded = true
            }
            Thread.sleep(forTimeInterval: 1)
        }
        return dotsValue(d)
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

    // MARK: - Zweite rote Phase #233 (AC-G-31, AC-G-32, AC-G-34, AC-G-53)
    //
    // Neue Paare: zusatz-s6-bestand-ja-nein (tracker_create, Ja/Nein) und zusatz-s8-tracker-claude (Ziel-Stufe auf diesen
    // Tracker, Variante `quelle-noalc`). Neuer Wert: `challengeGoalLine_<itemId>` traegt als `accessibilityValue`
    // `meditation:<Min>`, `workout:<Min>` oder `tracker:<Name>` (Spec, Tabelle "Kennungen fuer Tests").

    private let jaNein = "zusatz-s6-bestand-ja-nein.json"
    private let trackerClaude = "zusatz-s8-tracker-claude.json"

    /// Ziel der ersten Stufe (`stages[0].content.goal`).
    private func firstGoal(_ d: ChainDelivery.Item) -> [String: Any] {
        (stages(d).first?["content"] as? [String: Any])?["goal"] as? [String: Any] ?? [:]
    }

    /// Wert der Ziel-Zeile (`accessibilityValue`), nie ihre Beschriftung.
    private func goalValue(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) -> String {
        let goalLine = inCard(d, goalLineId(d))
        XCTAssertTrue(goalLine.waitForExistence(timeout: 10), "\(goalLineId(d)) fehlt", file: file, line: line)
        return goalLine.value as? String ?? ""
    }

    /// Liefert erst den Tracker (frischer Speicher), dann ohne Zuruecksetzen die Challenge, und wartet auf ihre Karte.
    private func startTrackerThenChallenge(_ tracker: ChainDelivery.Item, _ challenge: ChainDelivery.Item) {
        start(tracker, reset: true)
        if let mode = itemDict(tracker)["mode"] as? String { _ = el("trackerStatus_\(mode)").waitForExistence(timeout: 5) }
        app.terminate()
        launch(delivery: challenge, seed: nil, reset: false)
        openTab(2)
        waitForCard(challenge)
    }

    /// Verhalten (zweite Lieferprobe, AC-G-34, AC-G-53): Eine Ziel-Stufe auf eine von Claude gelieferte Gewohnheit laeuft
    /// ohne Zutun. Erst kommt der Tracker aus `zusatz-s6-bestand-ja-nein`, dann die Challenge aus `zusatz-s8-tracker-claude`:
    /// Die Karte steht unter "Heute", fuellt sich von selbst (kein Eintragen), und die Ziel-Zeile nennt den gelieferten
    /// Tracker (Wert `tracker:<Name>`). Die Variante `quelle-noalc` zeigt an derselben Stelle einen anderen Tracker.
    func testZielStufeAufClaudeTrackerZeigtTrackerName() throws {
        let tracker = try ChainDelivery(jaNein).base()
        let pair = try ChainDelivery(trackerClaude, startDaysAgo: 0)
        let challenge = try pair.base()
        let variante = try pair.variant("quelle-noalc")
        let name = try XCTUnwrap(itemDict(tracker)["name"] as? String, "Der gelieferte Tracker traegt keinen name")
        XCTAssertEqual(firstGoal(challenge)["type"] as? String, "tracker", "Die Stufe des Paares muss ein Tracker-Ziel sein")
        XCTAssertEqual(firstGoal(challenge)["trackerId"] as? String, tracker.itemId,
                       "Das Ziel des Paares muss die Kennung des Trackers aus \(jaNein) tragen")
        XCTAssertEqual(firstGoal(variante)["trackerId"] as? String, "builtin.noalc", "Die Variante quelle-noalc muss auf NoAlc zeigen")

        startTrackerThenChallenge(tracker, challenge)
        XCTAssertTrue(inCard(challenge, autoLabelId(challenge)).waitForExistence(timeout: 10), "\(autoLabelId(challenge)) fehlt")
        assertNoManualEntry(challenge)
        XCTAssertEqual(goalValue(challenge), "tracker:\(name)", "Ziel-Zeile nennt nicht den gelieferten Tracker")
        app.terminate()

        // Frische Lieferung des Trackers (eigene deliveryId), damit die App sie nicht als schon verarbeitet ueberspringt.
        startTrackerThenChallenge(try ChainDelivery(jaNein).base(), variante)
        let other = goalValue(variante)
        XCTAssertTrue(other.hasPrefix("tracker:") && other.count > "tracker:".count, "Variante: Ziel-Zeile nennt keinen Tracker ('\(other)')")
        XCTAssertNotEqual(other, "tracker:\(name)", "Variante quelle-noalc: Ziel-Zeile nennt weiter den Claude-Tracker")
    }

    /// Verhalten (AC-G-31, #229 AC-33): Eine Ziel-Stufe auf `builtin.noalc` fuellt sich aus dem NoAlc-Eintrag im Tracker-Reiter.
    /// NoAlc-Stichtag 18 Uhr (O17). Die App-Uhr steht fest (`uitest-now`), je Zweig ein eigener Test: davor zaehlt der
    /// Eintrag fuer gestern (Tag 1 der Karte, `startDaysAgo` 1, Index 0), die heutige Karte bleibt offen; ab 18:00 fuer
    /// heute (Index 1), die Karte ist erledigt. Belegt wird die Fuellung ueber `challengeDots` (je Tag `x` erfuellt,
    /// `o` heute offen, `-` sonst): vorher kein `x`, danach `x` am Tag, dem der Eintrag zaehlt. Die Ziel-Zeile nennt als
    /// Quelle einen Tracker (Wert `tracker:<Name>`). `jetzt` ist "gestern" im Sinne der echten Uhr; die App-Uhr steht dort.
    private func pruefeNoalcEintragFuelltZielStufe(abend: Bool) throws {
        festeUhr = abend ? FesteUhr.gestern2000 : FesteUhr.gestern1000
        let d = try ChainDelivery(noalc, startDaysAgo: 1).base()
        XCTAssertEqual(firstGoal(d)["trackerId"] as? String, "builtin.noalc", "Die Stufe der Datei muss auf builtin.noalc zeigen")
        start(d)
        waitForCard(d)
        XCTAssertTrue(inCard(d, goalLineId(d)).waitForExistence(timeout: 10), "\(goalLineId(d)) fehlt")
        XCTAssertFalse(inCard(d, doneStateId).exists, "Vor dem NoAlc-Eintrag darf nichts erledigt sein")
        let index = abend ? 1 : 0   // Tag der Karte, dem der Eintrag zaehlt: "heute" der App-Uhr (Tag 2) oder der Tag davor (Tag 1)
        let vorher = dotsValue(d)
        XCTAssertEqual(vorher.count, 30, "challengeDots muss je Tag der Karte ein Zeichen tragen ('\(vorher)')")
        XCTAssertEqual(dot(vorher, index), abend ? "o" : "-", "Vor dem NoAlc-Eintrag ist der Tag nicht erfuellt ('\(vorher)')")

        tapNoAlcSteady()
        waitForCard(d)
        if abend {
            waitForDone(d)
        } else {
            XCTAssertFalse(inCard(d, doneStateId).waitForExistence(timeout: 8),
                           "Vor 18 Uhr zaehlt der NoAlc-Eintrag fuer gestern; die heutige Karte bleibt offen")
        }
        let nachher = waitForDot(d, index: index)
        XCTAssertEqual(dot(nachher, index), "x",
                       "Der NoAlc-Eintrag fuellt den Tag \(index + 1) der Ziel-Stufe nicht ('\(vorher)' -> '\(nachher)')")
        print("F003-BELEG noalc abend=\(abend) tag=\(index + 1) challengeDots vorher=\(vorher) nachher=\(nachher)")
        assertNoManualEntry(d)
        let value = goalValue(d)
        XCTAssertTrue(value.hasPrefix("tracker:") && value.count > "tracker:".count, "Ziel-Zeile nennt keinen Tracker als Quelle ('\(value)')")
    }

    /// Verhalten (#229 AC-33): App-Uhr gestern 10:00 (vor 18 Uhr): der NoAlc-Eintrag zaehlt fuer den Vortag, die Karte bleibt offen.
    func testNoalcEintragVorAchtzehnUhrFuelltVortagKarteBleibtOffen() throws {
        try pruefeNoalcEintragFuelltZielStufe(abend: false)
    }

    /// Verhalten (#229 AC-33): App-Uhr gestern 20:00 (ab 18 Uhr): der NoAlc-Eintrag zaehlt fuer heute, die Karte ist erledigt.
    func testNoalcEintragAbAchtzehnUhrFuelltHeuteKarteErledigt() throws {
        try pruefeNoalcEintragFuelltZielStufe(abend: true)
    }

    /// Verhalten (AC-G-31, Gegenprobe): Die Variante `quelle-meditation` kehrt die Quelle um: Ein NoAlc-Eintrag fuellt die
    /// Karte nicht (zu jeder Uhrzeit), denn sie zaehlt Meditations-Minuten. Der Seed-Lauf (1 Minute, unter dem Ziel)
    /// entfernt vorher die eigenen Sitzungen der Woche, damit keine Meditation eines Vortests die Karte fuellt.
    /// Die Ziel-Zeile nennt die gelieferten Minuten (Wert `meditation:<Min>`).
    func testNoalcQuelleMeditationFuelltNichtAusNoalc() throws {
        let d = try ChainDelivery(noalc, startDaysAgo: 1).variant("quelle-meditation")
        XCTAssertEqual(firstGoal(d)["type"] as? String, "meditation", "Die Variante quelle-meditation muss Meditation als Quelle tragen")
        let minutes = try XCTUnwrap(firstGoalMinutes(d), "Variante quelle-meditation: Ziel ohne minutes")
        XCTAssertGreaterThan(minutes, 1, "Das Ziel der Variante muss ueber der Seed-Sitzung von 1 Minute liegen")

        start(d, seed: KetteSeed(kind: "meditation", minutes: "1"))
        waitForCard(d)
        XCTAssertTrue(inCard(d, goalLineId(d)).waitForExistence(timeout: 10), "\(goalLineId(d)) fehlt")
        tapNoAlcSteady()
        assertStaysOpen(d)
        XCTAssertEqual(goalValue(d), "meditation:\(minutes)", "Ziel-Zeile nennt nicht die gelieferte Quelle")
    }

    /// Verhalten (AC-G-32): Ein Workout von 20 Minuten fuellt "Bewegung am Tag" in der Grundfassung (Ziel 20 Minuten) und
    /// fuellt die Variante `minutes-andere` (Ziel 30 Minuten) nicht. Die Ziel-Zeile nennt je die gelieferten Minuten
    /// (Wert `workout:<Min>`).
    func testBewegungAmTagVarianteMinutesAndereFuelltNichtBei20Minuten() throws {
        let pair = try ChainDelivery(bewegung, startDaysAgo: 0)
        let basis = try pair.base()
        let variante = try pair.variant("minutes-andere")
        XCTAssertEqual(firstGoalMinutes(basis), 20, "Die Grundfassung muss 20 Minuten verlangen")
        let mehr = try XCTUnwrap(firstGoalMinutes(variante), "Variante minutes-andere: Ziel ohne minutes")
        XCTAssertGreaterThan(mehr, 20, "Die Variante minutes-andere muss mehr als 20 Minuten verlangen")

        start(basis, seed: KetteSeed(kind: "workout", minutes: "20"))
        waitForCard(basis)
        waitForDone(basis)
        let wertBasis = goalValue(basis)
        app.terminate()

        start(variante, seed: KetteSeed(kind: "workout", minutes: "20"), reset: true)
        assertStaysOpen(variante)
        let wertVariante = goalValue(variante)

        XCTAssertEqual(wertBasis, "workout:20", "Grundfassung: Ziel-Zeile nennt nicht die gelieferten Minuten")
        XCTAssertEqual(wertVariante, "workout:\(mehr)", "Variante: Ziel-Zeile nennt nicht die gelieferten Minuten")
    }
}
