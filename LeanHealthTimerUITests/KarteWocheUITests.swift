//
//  KarteWocheUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #177 (S9/11, Epic #160): Karte "einige Male pro Woche" unter "Heute".
//  Spec: DOCS/specs/features/feature-177-karte-woche.md (AC-1, AC-2, AC-5, AC-8, AC-10, AC-11, AC-12, AC-14).
//  Aufruf: ./Scripts/run-uitests.sh KarteWocheUITests/<Methode>   (oder KarteWocheUITests/)
//
//  Alle Lieferungen kommen ueber `ChainDelivery` aus den Paar-Dateien unter Contracts/deliveries/vertrag/
//  (s9-kraft-dreimal-die-woche.json, zusatz-s9-wochenrueckblick-sonntag.json, zusatz-s9-dehnen-zweimal-die-woche.json),
//  eingespeist per `uitest-claude-apply` / `UITEST_CLAUDE_DELIVERY`. Kein Test baut eine Lieferung von Hand.
//  Jeder Teilfall hat eigenen Speicher (`uitest-disk-store` + `uitest-reset-store`); Neustart- und Zweitlauf-Faelle
//  starten den zweiten Lauf ohne `uitest-reset-store`.
//
//  Geprueft wird nur ueber Kennungen, `accessibilityValue` und Existenz (CI laeuft englisch):
//    challengeCard_card-<itemId>, challengeWeekLine_card-<itemId> (Wert "<done>/<times>"),
//    challengeWeekDots_card-<itemId> (Wert: sieben Zeichen aus x, o, -), challengeDayLabel,
//    challengeMenu_card-<itemId>, checkinScale_*, challengeInlineNote, challengeCompleteButton.
//  #229 Schnitt 0 (AC-15): Menueeintrag und Rueckfrage beim Loeschen haben Kennungen
//    (challengeMenuDelete_card-<itemId>, challengeDeleteConfirm_card-<itemId>); die Klasse erzwingt keine Sprache mehr.
//  Tab-Knoepfe haben keine Kennung: positionsbasiert (2 = Tracker, 3 = Kalender).
//

import XCTest

final class KarteWocheUITests: XCTestCase {
    var app: XCUIApplication!
    /// Health wurde in diesem Test schon frisch zurueckgesetzt und erlaubt (wie ChallengeQuelleUITests).
    private var healthGrantedInThisTest = false
    /// #229 AC-33, Runde 7 (AC-6): fester Zeitpunkt der App-Uhr (`uitest-now`) fuer jeden Test dieser Klasse, nie die echte Uhr.
    /// Standard ist die Wochenmitte der Vorwoche um 20:00 (Tagesindex 2, drei herstellbare Tage); Faelle, die einen anderen
    /// Zeitpunkt brauchen, setzen ihn selbst. `todayIndex()` rechnet nur von hier.
    private var festeUhr: Date = FesteUhr.wochenmitte2000
    /// Tagesindex der Standard-Uhr (Wochenmitte = dritter Tag der Woche, unabhaengig vom Wochenbeginn des Geraets).
    private let heute = 2

    private let cardPrefix = "challengeCard_card-"
    private let weekLinePrefix = "challengeWeekLine_card-"
    private let weekDotsPrefix = "challengeWeekDots_card-"
    private let menuPrefix = "challengeMenu_card-"
    private let dayLabelId = "challengeDayLabel"
    private let completeButtonId = "challengeCompleteButton"
    private let inlineNoteId = "challengeInlineNote"
    private let doneStateId = "challengeDoneState"
    private let menuDeletePrefix = "challengeMenuDelete_card-"
    private let deleteConfirmPrefix = "challengeDeleteConfirm_card-"
    private let checkinScalePrefix = "checkinScale_"
    private let noAlcSteadyButtonId = "generic_💧"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        festeUhr = FesteUhr.wochenmitte2000
    }

    override func tearDown() {
        // Wegwerf-Speicher leeren, damit keine Karte in spaetere Tests (anderer Klassen mit uitest-disk-store) ragt.
        if app.state != .notRunning { app.terminate() }
        launch(delivery: nil, seed: nil, reset: true)
        _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
        app.terminate()
        if healthGrantedInThisTest {
            app.resetAuthorizationStatus(for: .health)
            healthGrantedInThisTest = false
        }
        super.tearDown()
    }

    // MARK: - Start und Navigation

    private struct Seed {
        let kind: String     // meditation | workout
        let minutes: String  // "15"
        var daysAgo: String? = nil  // #229 AC-14: je Eintrag Tage zurueck, parallel zu minutes ("0,1,2")
    }

    /// Seed mit je einer Workout-Sitzung von 15 Minuten an den letzten `k` Tagen (heute, gestern, ...).
    private func workoutSeed(days k: Int) -> Seed {
        Seed(kind: "workout", minutes: Array(repeating: "15", count: k).joined(separator: ","),
             daysAgo: (0..<k).map(String.init).joined(separator: ","))
    }

    private func launch(delivery: String?, seed: Seed?, reset: Bool, extraArguments: [String] = [], delay: Int? = nil) {
        app.launchArguments = ["enable-testing", "uitest-disk-store"] + extraArguments
        app.launchEnvironment = [:]
        if let delay { app.launchEnvironment["UITEST_CLAUDE_DELAY"] = String(delay) }
        if reset { app.launchArguments.append("uitest-reset-store") }
        if let delivery {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery
        }
        if let seed {
            app.launchArguments.append("uitest-seed-session")
            app.launchEnvironment["UITEST_SEED_KIND"] = seed.kind
            app.launchEnvironment["UITEST_SEED_MINUTES"] = seed.minutes
            if let daysAgo = seed.daysAgo { app.launchEnvironment["UITEST_SEED_DAYS_AGO"] = daysAgo }
            app.launchEnvironment["UITEST_SEED_RESET"] = "1" // alte eigene Sitzungen von heute vorher loeschen
        }
        FesteUhr.anwenden(auf: app, zeitpunkt: festeUhr)
        app.launch()
    }

    private func handleHealth(allow: Bool, required: Bool = false) {
        if allow {
            let allowed = app.allowAllHealthSheets(timeout: 30)
            if required { XCTAssertTrue(allowed, "Health-Blatt nicht erlaubt (Freigabe frisch zurueckgesetzt, Blatt erwartet)") }
        } else {
            app.dismissHealthSheetIfAny()
        }
    }

    private func openTab(_ index: Int, allowHealth: Bool = false, requireSheet: Bool = false) {
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste fehlt")
        handleHealth(allow: allowHealth, required: requireSheet)
        XCTAssertEqual(app.tabBars.buttons.count, 4, "Erwartet 4 Tabs")
        app.tabBars.buttons.element(boundBy: index).tap()
    }

    /// Startet die App (optional mit Lieferung und Sitzung) und oeffnet den Tracker-Reiter ("Heute").
    /// Mit Seed wird die Health-Freigabe vor dem ersten Seed-Start einmal frisch zurueckgesetzt (Muster wie in
    /// ChallengeQuelleUITests: erst ein Start ohne Seed fuer das Start-Blatt, dann der Seed-Start).
    private func start(_ delivery: ChainDelivery.Item?, seed: Seed? = nil, reset: Bool = true,
                       extraArguments: [String] = [], delay: Int? = nil) {
        let fresh = seed != nil && !healthGrantedInThisTest
        if fresh {
            if app.state != .notRunning { app.terminate() }
            app.resetAuthorizationStatus(for: .health)
            healthGrantedInThisTest = true
            app.launchArguments = ["enable-testing"]
            app.launchEnvironment = [:]
            app.launch()
            XCTAssertTrue(app.allowAllHealthSheets(timeout: 30, quiet: 3), "Start-Blatt (Minuten der Achtsamkeit) nicht erlaubt")
            app.terminate()
        }
        launch(delivery: delivery?.json, seed: seed, reset: reset, extraArguments: extraArguments, delay: delay)
        openTab(2, allowHealth: seed != nil, requireSheet: fresh)
    }

    /// Hintergrund und zurueck: loest das Neuladen der Quellen aus (Vordergrund laedt neu, Spec Entscheidung 8).
    private func backgroundAndReturn() {
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 20), "Tab-Leiste nach Rueckkehr fehlt")
    }

    // MARK: - Elemente

    private func el(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func card(_ d: ChainDelivery.Item) -> XCUIElement { el(cardPrefix + d.itemId) }
    private func weekLine(_ d: ChainDelivery.Item) -> XCUIElement { el(weekLinePrefix + d.itemId) }
    private func weekDots(_ d: ChainDelivery.Item) -> XCUIElement { el(weekDotsPrefix + d.itemId) }

    private func inCard(_ d: ChainDelivery.Item, _ id: String) -> XCUIElement {
        card(d).descendants(matching: .any)[id].firstMatch
    }

    private func scaleButton(_ d: ChainDelivery.Item, _ n: Int) -> XCUIElement { inCard(d, "\(checkinScalePrefix)\(n)") }

    private func anyScale(_ d: ChainDelivery.Item) -> XCUIElementQuery {
        card(d).descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", checkinScalePrefix))
    }

    private func allCards() -> XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", cardPrefix))
    }

    @discardableResult
    private func waitForCard(_ d: ChainDelivery.Item) -> XCUIElement {
        let c = card(d)
        XCTAssertTrue(c.waitForExistence(timeout: 20), "Karte \(cardPrefix)\(d.itemId) fehlt (Lieferung angenommen? heute APP_CANNOT_READ)")
        return c
    }

    private func waitUntilGone(_ element: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    // MARK: - Wochenstand lesen

    private func weekValue(_ d: ChainDelivery.Item) -> String? {
        let line = weekLine(d)
        guard line.exists else { return nil }
        return line.value as? String
    }

    private func waitForWeekValue(_ d: ChainDelivery.Item, _ expected: String, timeout: TimeInterval) -> Bool {
        let line = weekLine(d)
        guard line.waitForExistence(timeout: timeout) else { return false }
        let match = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", expected), object: line)
        return XCTWaiter().wait(for: [match], timeout: timeout) == .completed
    }

    /// Erwartet den Wochenstand. Health laedt asynchron: erst kurz warten, dann ein Hintergrund-Zyklus (Neuladen), dann nochmal.
    private func expectWeek(_ d: ChainDelivery.Item, _ expected: String, file: StaticString = #filePath, line: UInt = #line) {
        waitForCard(d)
        if !waitForWeekValue(d, expected, timeout: 10) {
            backgroundAndReturn()
            openTab(2)
            waitForCard(d)
            _ = waitForWeekValue(d, expected, timeout: 15)
        }
        XCTAssertTrue(weekLine(d).exists, "\(weekLinePrefix)\(d.itemId) fehlt (Wochenzeile)", file: file, line: line)
        XCTAssertEqual(weekValue(d), expected, "Wochenstand \(weekLinePrefix)\(d.itemId)", file: file, line: line)
    }

    /// Erwartet, dass der Stand nach erzwungenem Neuladen unveraendert `expected` ist (Abwesenheit pruefen: erst Neuladen, dann lesen).
    private func expectWeekStays(_ d: ChainDelivery.Item, _ expected: String, file: StaticString = #filePath, line: UInt = #line) {
        waitForCard(d)
        backgroundAndReturn()
        openTab(2)
        waitForCard(d)
        XCTAssertTrue(waitForWeekValue(d, expected, timeout: 15),
                      "Wochenstand \(weekLinePrefix)\(d.itemId) ist nicht \(expected) (ist: \(weekValue(d) ?? "nil"))", file: file, line: line)
        // Nachfassen: kein spaeter Health-Treffer darf den Stand noch verschieben
        _ = weekLine(d).waitForExistence(timeout: 3)
        XCTAssertEqual(weekValue(d), expected, "Wochenstand hat sich nachtraeglich geaendert", file: file, line: line)
    }

    // MARK: - Tagespunkte

    /// Index des heutigen Tages in der Kalenderreihenfolge des Geraets (Wochenbeginn nach firstWeekday).
    /// Rechnet nur vom festen Zeitpunkt der App-Uhr (#229 AC-33, Runde 7 AC-6), nie von der echten Uhr.
    private func todayIndex() -> Int {
        let cal = Calendar.current
        return (cal.component(.weekday, from: festeUhr) - cal.firstWeekday + 7) % 7
    }

    private func dotsValue(_ d: ChainDelivery.Item) -> String {
        let dots = weekDots(d)
        XCTAssertTrue(dots.waitForExistence(timeout: 10), "\(weekDotsPrefix)\(d.itemId) fehlt (sieben Tagespunkte)")
        return dots.value as? String ?? ""
    }

    /// Sieben Zeichen: `x` erfuellt, `o` heute offen, `-` grau. `done` = Indizes der erfuellten Tage.
    private func expectedDots(done: Set<Int>) -> String {
        let today = todayIndex()
        return String((0..<7).map { i -> Character in
            if done.contains(i) { return "x" }
            return i == today ? "o" : "-"
        })
    }

    private func assertDots(_ d: ChainDelivery.Item, done: Set<Int>, file: StaticString = #filePath, line: UInt = #line) {
        let value = dotsValue(d)
        XCTAssertEqual(value.count, 7, "Tagespunkte: sieben Zeichen erwartet, war '\(value)'", file: file, line: line)
        XCTAssertTrue(value.allSatisfy { "xo-".contains($0) }, "Tagespunkte enthalten ein fremdes Zeichen: '\(value)'", file: file, line: line)
        XCTAssertEqual(value, expectedDots(done: done), "Tagespunkte (Kalenderreihenfolge, heute = Index \(todayIndex()))", file: file, line: line)
    }

    // MARK: - Eingabe

    private func assertNoInput(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(inCard(d, completeButtonId).exists, "Knopf \(completeButtonId) darf nicht stehen", file: file, line: line)
        XCTAssertFalse(inCard(d, inlineNoteId).exists, "Notizfeld \(inlineNoteId) darf nicht stehen", file: file, line: line)
        XCTAssertEqual(anyScale(d).count, 0, "Skala (\(checkinScalePrefix)*) darf nicht stehen", file: file, line: line)
    }

    /// Skalawert waehlen und "Abschliessen" tippen (vorhandener Weg wie KarteFrageSkalaUITests).
    private func enterScale(_ d: ChainDelivery.Item, _ n: Int) {
        let button = scaleButton(d, n)
        XCTAssertTrue(button.waitForExistence(timeout: 10), "\(checkinScalePrefix)\(n) fehlt")
        button.tap()
        let complete = inCard(d, completeButtonId)
        XCTAssertTrue(complete.waitForExistence(timeout: 10), "\(completeButtonId) fehlt")
        if !complete.isHittable { app.swipeUp() }
        complete.tap()
        // Der Eintrag ist gespeichert, sobald die Karte den Erledigt-Zustand oder keine Skala mehr zeigt.
        _ = inCard(d, doneStateId).waitForExistence(timeout: 10)
    }

    private func enterNote(_ d: ChainDelivery.Item, _ text: String) {
        let field = inCard(d, inlineNoteId)
        XCTAssertTrue(field.waitForExistence(timeout: 10), "\(inlineNoteId) fehlt")
        field.tap()
        field.typeText(text)
        let complete = inCard(d, completeButtonId)
        XCTAssertTrue(complete.waitForExistence(timeout: 10), "\(completeButtonId) fehlt")
        if !complete.isHittable { app.swipeUp() }
        complete.tap()
    }

    // MARK: - NoAlc (Quelle Tracker), Muster aus ChallengeQuelleUITests

    private func tapNoAlcSteady() {
        let steady = app.buttons[noAlcSteadyButtonId].firstMatch
        var swipes = 0
        while !(steady.exists && steady.isHittable), swipes < 5 {
            app.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(steady.waitForExistence(timeout: 10) && steady.isHittable, "NoAlc-Knopf \(noAlcSteadyButtonId) nicht erreichbar")
        steady.tap()
        handleHealth(allow: true) // Schreiben nach Health kann das Blatt zeigen
        // Neuladen ueber Reiterwechsel (beim Oeffnen des Reiters)
        openTab(3)
        openTab(2)
    }

    // MARK: - AC-1 Lieferprobe (ERSTER Test)

    /// Verhalten (AC-1): "Kraft dreimal die Woche" (nie zuvor in der App, nur aus der Paar-Datei) laeuft ohne Zutun:
    /// "Heute" zeigt die Karte mit Wochenstand 0/3 und sieben Tagespunkten (genau einer offen, keiner erfuellt),
    /// ohne Tageswort "taeglich" und ohne Eingabe.
    func testKraftDreimalDieWocheZeigtNullVonDrei() throws {
        let kraft = try ChainDelivery(ChainDelivery.kraft).base()
        start(kraft)
        waitForCard(kraft)
        let line = weekLine(kraft)
        XCTAssertTrue(line.waitForExistence(timeout: 15), "\(weekLinePrefix)\(kraft.itemId) fehlt (Wochenzeile)")
        XCTAssertEqual(weekValue(kraft), "0/3", "Wochenstand")
        let dots = dotsValue(kraft)
        XCTAssertEqual(dots.count, 7, "Sieben Tagespunkte erwartet, war '\(dots)'")
        XCTAssertEqual(dots.filter { $0 == "o" }.count, 1, "Genau ein Punkt (heute) offen: '\(dots)'")
        XCTAssertEqual(dots.filter { $0 == "x" }.count, 0, "Kein Tag erfuellt: '\(dots)'")
        XCTAssertFalse(inCard(kraft, dayLabelId).exists, "Wochenkarte hat kein \(dayLabelId) (taeglich)")
        assertNoInput(kraft)
    }

    // MARK: - AC-2 Wochenstand aus echter Sitzung

    /// Verhalten (AC-2): Ein Workout von 15 Minuten (echte Sitzung ueber uitest-seed-session) erfuellt den heutigen Tag:
    /// Wochenstand 1/3, der heutige Punkt ist erfuellt.
    func testWorkoutVonFuenfzehnMinutenErgibtEinsVonDrei() throws {
        let kraft = try ChainDelivery(ChainDelivery.kraft).base()
        start(kraft, seed: Seed(kind: "workout", minutes: "15"))
        expectWeek(kraft, "1/3")
        assertDots(kraft, done: [heute])
        assertNoInput(kraft)
    }

    /// Verhalten (AC-2): Ein Workout von 14 Minuten aendert den Stand nicht (0/3, heute weiter offen).
    func testWorkoutVonVierzehnMinutenAendertNichts() throws {
        let kraft = try ChainDelivery(ChainDelivery.kraft).base()
        start(kraft, seed: Seed(kind: "workout", minutes: "14"))
        expectWeekStays(kraft, "0/3")
        assertDots(kraft, done: [])
    }

    /// Verhalten (AC-2): Eine Meditation von 20 Minuten aendert die Workout-Karte nicht (nur die gelieferte Art zaehlt).
    func testMeditationVonZwanzigMinutenAendertWorkoutKarteNicht() throws {
        let kraft = try ChainDelivery(ChainDelivery.kraft).base()
        start(kraft, seed: Seed(kind: "meditation", minutes: "20"))
        expectWeekStays(kraft, "0/3")
        assertDots(kraft, done: [])
    }

    // MARK: - AC-5 Raster: zwei weitere Lieferungen ohne Codeaenderung

    /// Verhalten (AC-5): "Wochenrueckblick am Sonntag" (0/1, mit Notizfeld) und "Dehnen zweimal die Woche"
    /// (0/2, mit Skala) laufen nacheinander ohne Codeaenderung; beide Karten stehen danach unter "Heute".
    func testWochenrueckblickUndDehnenZeigenWochenstand() throws {
        let rueckblick = try ChainDelivery(ChainDelivery.rueckblick).base()
        let dehnen = try ChainDelivery(ChainDelivery.dehnen).base()

        start(rueckblick)
        waitForCard(rueckblick)
        XCTAssertTrue(weekLine(rueckblick).waitForExistence(timeout: 15), "\(weekLinePrefix)\(rueckblick.itemId) fehlt")
        XCTAssertEqual(weekValue(rueckblick), "0/1", "Wochenstand Wochenrueckblick")
        XCTAssertTrue(inCard(rueckblick, inlineNoteId).waitForExistence(timeout: 10), "Notizfeld des Wochenrueckblicks fehlt")
        app.terminate()

        start(dehnen, reset: false)
        waitForCard(dehnen)
        XCTAssertTrue(weekLine(dehnen).waitForExistence(timeout: 15), "\(weekLinePrefix)\(dehnen.itemId) fehlt")
        XCTAssertEqual(weekValue(dehnen), "0/2", "Wochenstand Dehnen")
        XCTAssertTrue(scaleButton(dehnen, 3).waitForExistence(timeout: 10), "Skala des Dehnens fehlt")
        XCTAssertTrue(weekLine(rueckblick).exists, "Der Wochenrueckblick steht neben dem Dehnen weiter unter Heute")
        XCTAssertEqual(weekValue(rueckblick), "0/1", "Wochenstand Wochenrueckblick nach der zweiten Lieferung")
    }

    /// Verhalten (AC-5): Notiz eintragen und abschliessen erfuellt das Soll (1/1); danach ist die Karte ruhig:
    /// kein Notizfeld, kein Abschliessen-Knopf, keine Skala.
    func testWochenrueckblickErfuelltSollUndKarteWirdRuhig() throws {
        let rueckblick = try ChainDelivery(ChainDelivery.rueckblick).base()
        start(rueckblick)
        waitForCard(rueckblick)
        XCTAssertEqual(weekValue(rueckblick) ?? "nil", "0/1", "Ausgangsstand")
        enterNote(rueckblick, "Die Ruhe am Morgen.")

        XCTAssertTrue(waitForWeekValue(rueckblick, "1/1", timeout: 15),
                      "Wochenstand nicht 1/1 nach der Notiz (ist: \(weekValue(rueckblick) ?? "nil"))")
        XCTAssertTrue(waitUntilGone(inCard(rueckblick, inlineNoteId)), "Notizfeld muss bei erreichtem Soll weg sein")
        XCTAssertTrue(waitUntilGone(inCard(rueckblick, completeButtonId)), "Abschliessen muss bei erreichtem Soll weg sein")
        XCTAssertEqual(anyScale(rueckblick).count, 0, "Keine Skala bei erreichtem Soll")
        assertDots(rueckblick, done: [heute])
    }

    // MARK: - AC-8 Kein Editor, Loeschen

    /// Oeffnet das Menue der Karte (Kennung challengeMenu_card-<itemId>).
    private func openMenu(_ d: ChainDelivery.Item) {
        let menu = el(menuPrefix + d.itemId)
        XCTAssertTrue(menu.waitForExistence(timeout: 10), "\(menuPrefix)\(d.itemId) fehlt an der Karte")
        menu.tap()
    }

    /// Knopf der Loesch-Rueckfrage ueber die Kennung `challengeDeleteConfirm_card-<itemId>`. Steht sie nicht am Knopf
    /// (Apple-Sprechblase ab iOS 26), aber am Titel der Rueckfrage, ist der Knopf der rote Knopf im Popover/Sheet/Alert
    /// (nicht der Menueeintrag `excluding`). Kein deutscher Text.
    private func confirmButton(_ d: ChainDelivery.Item, excluding menuFrame: CGRect, timeout: TimeInterval = 10) -> XCUIElement? {
        let marker = el(deleteConfirmPrefix + d.itemId)
        guard marker.waitForExistence(timeout: timeout) else { return nil }
        if marker.elementType == .button { return marker }
        for container in [app.popovers, app.sheets, app.alerts] {
            let buttons = container.buttons.allElementsBoundByIndex.filter { $0.exists && $0.frame != menuFrame }
            if let b = buttons.first(where: { $0.identifier == marker.identifier }) ?? buttons.first { return b }
        }
        return nil
    }

    /// Verhalten (AC-8): Die Karte hat keine Oberflaeche zum Einstellen von Rhythmus oder Ziel: das Menue enthaelt genau
    /// einen Eintrag (Kennung challengeMenuDelete_card-<itemId>), kein Eingabefeld, kein Auswahlfeld, kein Bearbeiten-Blatt.
    func testKarteHatKeinenRhythmusEditor() throws {
        let kraft = try ChainDelivery(ChainDelivery.kraft).base()
        start(kraft)
        waitForCard(kraft)
        XCTAssertTrue(weekLine(kraft).waitForExistence(timeout: 15), "\(weekLinePrefix)\(kraft.itemId) fehlt: ohne Wochenkarte ist die Pruefung wertlos")
        assertNoInput(kraft)
        XCTAssertEqual(card(kraft).textFields.count + card(kraft).textViews.count, 0, "Karte hat ein Eingabefeld")
        XCTAssertEqual(card(kraft).sliders.count + card(kraft).steppers.count + card(kraft).pickers.count
                       + card(kraft).segmentedControls.count, 0, "Karte hat ein Auswahlfeld fuer Rhythmus oder Ziel")

        openMenu(kraft)
        let entry = el(menuDeletePrefix + kraft.itemId)
        XCTAssertTrue(entry.waitForExistence(timeout: 10), "\(menuDeletePrefix)\(kraft.itemId) fehlt im Menue")
        // iOS 27: geoeffnetes Menue als Menu oder als CollectionView mit Cells (wie ChallengeQuelleUITests)
        let asCollection = app.collectionViews.containing(NSPredicate(format: "identifier == %@", menuDeletePrefix + kraft.itemId)).firstMatch
        let asMenu = app.menus.firstMatch
        XCTAssertTrue(asMenu.waitForExistence(timeout: 3) || asCollection.waitForExistence(timeout: 5),
                      "Geoeffnetes Menue weder als menu noch als Liste im Baum")
        let opened = asMenu.exists ? asMenu : asCollection
        let entries = asMenu.exists ? max(opened.buttons.count, opened.menuItems.count) : opened.cells.count
        XCTAssertEqual(entries, 1, "Menue darf genau einen Eintrag haben (kein Einstellen von Rhythmus oder Ziel)")
        XCTAssertFalse(el("trackerEditor.nameField").exists, "Das Menue darf kein Bearbeiten-Blatt oeffnen")
        app.dismissQuestionBubble()
    }

    /// Verhalten (AC-8): Menue -> Loeschen -> Rueckfrage bestaetigen: die Karte ist aus "Heute" verschwunden.
    func testKarteLaesstSichLoeschenUndVerschwindet() throws {
        let kraft = try ChainDelivery(ChainDelivery.kraft).base()
        start(kraft)
        waitForCard(kraft)
        openMenu(kraft)
        let entry = el(menuDeletePrefix + kraft.itemId)
        XCTAssertTrue(entry.waitForExistence(timeout: 10), "\(menuDeletePrefix)\(kraft.itemId) fehlt im Menue")
        let frame = entry.frame
        entry.tap()
        let confirm = confirmButton(kraft, excluding: frame)
        XCTAssertNotNil(confirm, "\(deleteConfirmPrefix)\(kraft.itemId) fehlt in der Rueckfrage (Knopf nicht ueber Kennung oder Titel-Kennung gefunden)")
        confirm?.tap()
        XCTAssertTrue(waitUntilGone(card(kraft)), "Karte muss nach dem Loeschen weg sein")
        XCTAssertEqual(allCards().count, 0, "Es darf keine Karte mehr unter Heute stehen")
    }

    // MARK: - AC-10 Wirkung je Angabe (zwei Lieferungen, nur eine Angabe verschieden)

    /// Verhalten (AC-10, rhythm.times 2 gegen 3): Dasselbe Workout von 15 Minuten ergibt bei 3-mal "1/3", bei 2-mal "1/2".
    /// Zwei Laeufe mit frischem Speicher: Kraft `delivery` (3) gegen die Variante `mal-zwei` (Runde 7: change.path rhythm.times,
    /// Wert 2; fehlt bis zur gruenen Phase im Paar `s9-kraft-dreimal-die-woche.json`).
    func testZweiGegenDreiMalZeigtVonZweiGegenVonDrei() throws {
        let pair = try ChainDelivery(ChainDelivery.kraft)
        let drei = try pair.base()
        start(drei, seed: Seed(kind: "workout", minutes: "15"))
        expectWeek(drei, "1/3")
        app.terminate()

        let zwei = try pair.variant("mal-zwei")
        start(zwei, seed: Seed(kind: "workout", minutes: "15"), reset: true)
        expectWeek(zwei, "1/2")
        assertDots(zwei, done: [heute])
    }

    /// Verhalten (AC-10, Rhythmus ja/nein): Dehnen mit Rhythmus zeigt Wochenzeile und Punkte und kein "taeglich";
    /// dieselbe Gewohnheit ohne Rhythmus (Variante ohne-rhythmus) zeigt "taeglich" und keine Wochenzeile.
    func testWochenzeileGegenTaeglich() throws {
        let pair = try ChainDelivery(ChainDelivery.dehnen)
        let woche = try pair.base()
        start(woche)
        waitForCard(woche)
        XCTAssertTrue(weekLine(woche).waitForExistence(timeout: 15), "Wochenzeile fehlt bei Rhythmus")
        XCTAssertTrue(weekDots(woche).exists, "Tagespunkte fehlen bei Rhythmus")
        XCTAssertFalse(inCard(woche, dayLabelId).exists, "Bei Rhythmus darf \(dayLabelId) nicht stehen")
        app.terminate()

        let taeglich = try pair.variant("ohne-rhythmus")
        start(taeglich, reset: true)
        waitForCard(taeglich)
        XCTAssertTrue(inCard(taeglich, dayLabelId).waitForExistence(timeout: 15), "Ohne Rhythmus muss \(dayLabelId) (taeglich) stehen")
        XCTAssertFalse(weekLine(taeglich).exists, "Ohne Rhythmus darf keine Wochenzeile stehen")
        XCTAssertFalse(weekDots(taeglich).exists, "Ohne Rhythmus duerfen keine Tagespunkte stehen")
    }

    /// Verhalten (AC-10, Quelle Workout gegen Meditation): Ein Workout von 15 Minuten fuellt die Workout-Karte (1/3),
    /// die Karte mit Quelle Meditation bleibt dabei 0/3; erst eine Meditation von 15 Minuten fuellt sie (1/3).
    func testQuelleWorkoutGegenMeditation() throws {
        let pair = try ChainDelivery(ChainDelivery.kraft)
        let workout = try pair.base()
        start(workout, seed: Seed(kind: "workout", minutes: "15"))
        expectWeek(workout, "1/3")
        app.terminate()

        let meditation = try pair.variant("quelle-meditation")
        start(meditation, seed: Seed(kind: "workout", minutes: "15"), reset: true)
        expectWeekStays(meditation, "0/3")
        app.terminate()

        let meditationFrisch = try pair.variant("quelle-meditation")
        start(meditationFrisch, seed: Seed(kind: "meditation", minutes: "15"), reset: true)
        expectWeek(meditationFrisch, "1/3")
    }

    /// Gemeinsamer Ablauf (AC-10, Quelle Tracker, #229 AC-33): Mit Quelle Workout bleibt die Karte nach einem NoAlc-Eintrag
    /// 0/3; mit Quelle Tracker (builtin.noalc) fuellt der Eintrag die Karte nach dem Ergebnis `erwartet`. Die App-Uhr
    /// steht fest (`festeUhr`); `erwartet` = Tagespunkt-Index der Karte oder `nil` fuer "bleibt 0/3".
    private func pruefeQuelleTracker(erwartetPunkt: Int?) throws {
        let pair = try ChainDelivery(ChainDelivery.kraft)
        let workout = try pair.base()
        start(workout)
        waitForCard(workout)
        tapNoAlcSteady()
        expectWeekStays(workout, "0/3")
        assertDots(workout, done: [])
        app.terminate()

        let tracker = try pair.variant("quelle-tracker")
        start(tracker, reset: true)
        waitForCard(tracker)
        XCTAssertEqual(weekValue(tracker) ?? "0/3", "0/3", "Vor dem NoAlc-Eintrag darf nichts zaehlen")
        tapNoAlcSteady()
        waitForCard(tracker)

        if let punkt = erwartetPunkt {
            expectWeek(tracker, "1/3")
            assertDots(tracker, done: [punkt])
        } else {
            expectWeekStays(tracker, "0/3") // Eintrag zaehlt fuer gestern = Vorwoche
            assertDots(tracker, done: [])
        }
    }

    /// Verhalten (Runde 7, tracker.answer.goal.trackerId): Die Quelle der Karte ist genau der gelieferte Tracker. Mit `builtin.noalc`
    /// (Variante `quelle-tracker`) fuellt ein NoAlc-Eintrag die Karte (1/3, Punkt heute); mit einem anderen Tracker (Variante
    /// `quelle-tracker-claude`: `base` quelle-tracker, change.path answer.goal.trackerId, `claude.<id>` eines in derselben Lieferung
    /// mitgelieferten Trackers, Runde 7, fehlt bis zur gruenen Phase) bleibt dieselbe Karte nach demselben Eintrag bei 0/3.
    func testQuelleTrackerAndererTrackerZaehltNoAlcNicht() throws {
        let pair = try ChainDelivery(ChainDelivery.kraft)
        let noalc = try pair.variant("quelle-tracker")
        start(noalc)
        waitForCard(noalc)
        tapNoAlcSteady()
        expectWeek(noalc, "1/3")
        assertDots(noalc, done: [heute])
        app.terminate()

        let andere = try pair.variant("quelle-tracker-claude")
        start(andere, reset: true)
        waitForCard(andere)
        tapNoAlcSteady()
        expectWeekStays(andere, "0/3")
        assertDots(andere, done: [])
    }

    /// Verhalten (#229 AC-33): App-Uhr Wochenmitte 10:00 (vor 18 Uhr): der NoAlc-Tag zaehlt fuer gestern, 1/3 mit Punkt gestern.
    func testQuelleTrackerWochenmitteVorAchtzehnUhrZaehltGestern() throws {
        festeUhr = FesteUhr.wochenmitte1000
        XCTAssertGreaterThan(todayIndex(), 0, "Wochenmitte darf nicht der Wochenbeginn sein")
        try pruefeQuelleTracker(erwartetPunkt: 1)
    }

    /// Verhalten (#229 AC-33): App-Uhr Wochenmitte 20:00 (ab 18 Uhr): der NoAlc-Tag zaehlt fuer heute, 1/3 mit Punkt heute.
    func testQuelleTrackerWochenmitteAbAchtzehnUhrZaehltHeute() throws {
        festeUhr = FesteUhr.wochenmitte2000
        try pruefeQuelleTracker(erwartetPunkt: heute)
    }

    /// Verhalten (#229 AC-33): App-Uhr Wochenbeginn-Tag 10:00: der NoAlc-Tag zaehlt fuer gestern = Vorwoche, Stand 0/3.
    func testQuelleTrackerAmWochenbeginnVorAchtzehnUhrZaehltVorwoche() throws {
        festeUhr = FesteUhr.wochenbeginn1000
        XCTAssertEqual(todayIndex(), 0, "Wochenbeginn-Tag muss Index 0 sein")
        try pruefeQuelleTracker(erwartetPunkt: nil)
    }

    /// Verhalten (AC-10, goal.minutes 15 gegen 20): Eine Sitzung von 15 Minuten erfuellt bei Soll 15 den Tag (1/3), bei Soll 20 nicht (0/3).
    func testMinutenFuenfzehnGegenZwanzig() throws {
        let pair = try ChainDelivery(ChainDelivery.kraft)
        let fuenfzehn = try pair.base()
        start(fuenfzehn, seed: Seed(kind: "workout", minutes: "15"))
        expectWeek(fuenfzehn, "1/3")
        app.terminate()

        let zwanzig = try pair.variant("minuten-20")
        start(zwanzig, seed: Seed(kind: "workout", minutes: "15"), reset: true)
        expectWeekStays(zwanzig, "0/3")
        assertDots(zwanzig, done: [])
    }

    /// Eintrag Skalawert `value` bei Dehnen mit der Regel der Variante (nil = `delivery` mit `entered`); Wochenstand danach.
    private func dehnenWeek(variant: String?, scaleValue: Int, expected: String) throws {
        let pair = try ChainDelivery(ChainDelivery.dehnen)
        let d = try variant.map { try pair.variant($0) } ?? pair.base()
        start(d)
        waitForCard(d)
        XCTAssertEqual(weekValue(d) ?? "nil", "0/2", "Ausgangsstand \(variant ?? "entered")")
        enterScale(d, scaleValue)
        if expected == "0/2" {
            expectWeekStays(d, expected)
            assertDots(d, done: [])
        } else {
            expectWeek(d, expected)
            assertDots(d, done: [heute])
        }
        app.terminate()
    }

    /// Verhalten (AC-10, fulfilled.rule): Derselbe Skala-Eintrag 3 zaehlt bei `entered` (1/2), nicht bei `atLeast` 4 (0/2)
    /// und nicht bei `atMost` 2 (0/2).
    func testErfuelltRegelBeiEintragDrei() throws {
        try dehnenWeek(variant: nil, scaleValue: 3, expected: "1/2")
        try dehnenWeek(variant: "erfuellt-atleast-4", scaleValue: 3, expected: "0/2")
        try dehnenWeek(variant: "erfuellt-atmost-2", scaleValue: 3, expected: "0/2")
    }

    /// Verhalten (AC-10, fulfilled.rule): Derselbe Skala-Eintrag 2 zaehlt bei `entered` (1/2) und bei `atMost` 2 (1/2),
    /// nicht bei `atLeast` 4 (0/2).
    func testErfuelltRegelBeiEintragZwei() throws {
        try dehnenWeek(variant: nil, scaleValue: 2, expected: "1/2")
        try dehnenWeek(variant: "erfuellt-atleast-4", scaleValue: 2, expected: "0/2")
        try dehnenWeek(variant: "erfuellt-atmost-2", scaleValue: 2, expected: "1/2")
    }

    // MARK: - #229 Schnitt 0: Wochenstand ueber mehrere Tage (AC-14), Lieferung im offenen Reiter (AC-16)

    /// Verhalten (S0-11, AC-14, Runde 7 AC-6): Je eine Workout-Sitzung von 15 Minuten an drei verschiedenen Tagen derselben Woche
    /// (echte Health-Eintraege ueber `uitest-seed-session` mit Tagesangabe) ergibt auf der festen App-Uhr (Wochenmitte, Index 2)
    /// immer "3/3"; die drei Punkte 0, 1, 2 sind erfuellt und die Eingabe ist weg. Kein Rueckfall auf weniger Tage.
    func testWocheErreichtNachDreiTagenAufEchtemWeg() throws {
        let kraft = try ChainDelivery(ChainDelivery.kraft).base()
        start(kraft, seed: workoutSeed(days: 3))
        expectWeek(kraft, "3/3")
        assertDots(kraft, done: [0, 1, 2])
        assertNoInput(kraft)
    }

    /// Verhalten (S0-11, AC-14, Runde 7 AC-6): "zweimal" (`update.delivery`) ist nach zwei Tagen (heute und gestern, Index 2 und 1)
    /// auf der festen App-Uhr immer mit "2/2" erreicht.
    func testZweiMalErreichtNachZweiTagenAufEchtemWeg() throws {
        let zwei = try ChainDelivery(ChainDelivery.kraft).update()
        start(zwei, seed: workoutSeed(days: 2))
        expectWeek(zwei, "2/2")
        assertDots(zwei, done: [1, 2])
        assertNoInput(zwei)
    }

    // MARK: - Tageswechsel (Runde 7, AC-7)

    /// Wochenmitte der Vorwoche um `stunde`:`minute` Uhr Ortszeit (derselbe Kalendertag wie `FesteUhr.wochenmitte2000`).
    private func wochenmitte(stunde: Int, minute: Int) -> Date {
        Calendar.current.date(bySettingHour: stunde, minute: minute, second: 0, of: FesteUhr.wochenmitte2000)!
    }

    /// Verhalten (AC-7): Kurz nach Mitternacht (App-Uhr 00:05) beginnt die Seed-Einheit von 15 Minuten um 23:49 am Vortag.
    /// Die App ordnet Einheiten dem Tag ihres Beginns zu: der Punkt des Vortags (Index 1) ist erfuellt, heute (Index 2) bleibt
    /// offen. Wochenstand 1/3.
    func testEinheitVorMitternachtZaehltFuerDenVortag() throws {
        festeUhr = wochenmitte(stunde: 0, minute: 5)
        XCTAssertEqual(todayIndex(), heute, "00:05 liegt am selben Kalendertag der Wochenmitte")
        let kraft = try ChainDelivery(ChainDelivery.kraft).base()
        start(kraft, seed: Seed(kind: "workout", minutes: "15"))
        expectWeek(kraft, "1/3")
        assertDots(kraft, done: [1])
        XCTAssertEqual(dotsValue(kraft), "-xo----", "Vortag erfuellt, heute offen, Rest grau")
    }

    /// Gegenprobe (AC-7): App-Uhr 00:30, dieselbe Einheit beginnt um 00:14 am selben Tag: heute (Index 2) ist erfuellt, der
    /// Vortag bleibt grau. Wochenstand 1/3.
    func testEinheitNachMitternachtZaehltFuerHeute() throws {
        festeUhr = wochenmitte(stunde: 0, minute: 30)
        XCTAssertEqual(todayIndex(), heute, "00:30 liegt am selben Kalendertag der Wochenmitte")
        let kraft = try ChainDelivery(ChainDelivery.kraft).base()
        start(kraft, seed: Seed(kind: "workout", minutes: "15"))
        expectWeek(kraft, "1/3")
        assertDots(kraft, done: [heute])
        XCTAssertEqual(dotsValue(kraft), "--x----", "Heute erfuellt, Vortag grau")
    }

    /// Verhalten (S0-13, AC-16): Eine Wochenkarte mit Selbstfuellung, die geliefert wird, waehrend "Heute" offen ist,
    /// zaehlt ihre Quelle sofort: Lauf 1 schreibt nur die Einheit von heute, Lauf 2 liefert 12 Sekunden nach dem Start
    /// (6 Sekunden reichten nicht: Start, Tab-Leiste und Health-Blatt dauern laenger, die Karte stand schon vor der Pruefung)
    /// (`UITEST_CLAUDE_DELAY`) bei offenem Reiter; vor der Lieferung steht keine Karte, danach "1/3" ohne
    /// Hintergrund und Rueckkehr.
    func testLieferungImOffenenReiterZaehltQuelleSofort() throws {
        let kraft = try ChainDelivery(ChainDelivery.kraft).base()
        start(nil, seed: Seed(kind: "workout", minutes: "15"))
        XCTAssertEqual(allCards().count, 0, "Lauf 1 hat nur die Sitzung, keine Karte")
        app.terminate()

        launch(delivery: kraft.json, seed: nil, reset: false, delay: 12)
        // Ohne handleHealth: das Warten auf ein Health-Blatt wuerde die Wartezeit bis zur Lieferung aufbrauchen.
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste fehlt")
        app.tabBars.buttons.element(boundBy: 2).tap()
        XCTAssertEqual(allCards().count, 0, "Vor der Lieferung darf keine Karte stehen")
        waitForCard(kraft)
        XCTAssertTrue(waitForWeekValue(kraft, "1/3", timeout: 15),
                      "Quelle zaehlt nicht sofort nach der Lieferung (ist: \(weekValue(kraft) ?? "nil")), ohne Hintergrund und Rueckkehr")
    }

    // MARK: - AC-11 Kette

    /// Verhalten (AC-11): Jede Datei, aus der diese UI-Tests ihre Lieferungen nehmen, liegt unter
    /// Contracts/deliveries/vertrag/ und traegt ein `delivery` (Kraft zusaetzlich variants, update, withdraw;
    /// Dehnen variants). Die Lieferungen dieser Tests kommen nur aus diesen Paaren.
    func testLieferungenKommenAusDenPaaren() throws {
        for name in ChainDelivery.allFiles {
            let path = ChainDelivery.directory().appendingPathComponent(name).path
            XCTAssertTrue(FileManager.default.fileExists(atPath: path), "Paar-Datei \(name) fehlt unter vertrag/")
            let pair = try ChainDelivery(name)
            let base = try pair.base()
            XCTAssertFalse(base.itemId.isEmpty, "\(name): delivery.items[0].itemId leer")
        }
        let kraft = try ChainDelivery(ChainDelivery.kraft)
        for variant in ["quelle-meditation", "minuten-20", "quelle-tracker"] {
            XCTAssertFalse(try kraft.variant(variant).itemId.isEmpty, "Kraft: Variante \(variant)")
        }
        XCTAssertEqual(try kraft.update().itemId, try kraft.base().itemId, "update.delivery gilt derselben itemId")
        XCTAssertEqual(try kraft.withdraw().itemId, try kraft.base().itemId, "withdraw.delivery gilt derselben itemId")
        let dehnen = try ChainDelivery(ChainDelivery.dehnen)
        for variant in ["ohne-rhythmus", "erfuellt-atleast-4", "erfuellt-atmost-2"] {
            XCTAssertFalse(try dehnen.variant(variant).itemId.isEmpty, "Dehnen: Variante \(variant)")
        }
    }

    // MARK: - AC-12 Echter Weg und Neustart

    /// Verhalten (AC-12): Der Wochenstand aus einer echten Sitzung (uitest-seed-session) uebersteht einen Neustart:
    /// Lauf 1 Kraft + Workout 15 = 1/3; Lauf 2 ohne Reset, ohne Lieferung, ohne Seed: weiterhin 1/3, heutiger Punkt erfuellt.
    func testWochenstandUeberstehtNeustart() throws {
        let kraft = try ChainDelivery(ChainDelivery.kraft).base()
        start(kraft, seed: Seed(kind: "workout", minutes: "15"))
        expectWeek(kraft, "1/3")
        app.terminate()

        launch(delivery: nil, seed: nil, reset: false)
        openTab(2) // Health bleibt erlaubt; ein Blatt wird abgelehnt/uebergangen
        waitForCard(kraft)
        expectWeek(kraft, "1/3")
        assertDots(kraft, done: [heute])
    }

    /// Verhalten (AC-12): Ein Skala-Eintrag ueber die echte Oberflaeche ("Abschliessen") ergibt 1/2 und uebersteht
    /// einen Neustart ohne Reset: weiterhin 1/2, die Karte zeigt "heute erledigt".
    func testSkalaEintragUeberstehtNeustart() throws {
        let dehnen = try ChainDelivery(ChainDelivery.dehnen).base()
        start(dehnen)
        waitForCard(dehnen)
        enterScale(dehnen, 3)
        expectWeek(dehnen, "1/2")
        app.terminate()

        launch(delivery: nil, seed: nil, reset: false)
        openTab(2)
        waitForCard(dehnen)
        expectWeek(dehnen, "1/2")
        XCTAssertTrue(inCard(dehnen, doneStateId).waitForExistence(timeout: 10), "Karte muss nach dem Neustart 'heute erledigt' zeigen")
    }

    // MARK: - AC-14 Aendern und Zuruecknehmen

    /// Verhalten (AC-14): `update.delivery` (3-mal auf 2-mal) in denselben Speicher: die Karte zeigt "von 2" (0/2),
    /// und es steht genau eine Karte da (nicht zwei).
    func testAktualisierungDreiAufZweiMalZeigtVonZwei() throws {
        let pair = try ChainDelivery(ChainDelivery.kraft)
        let drei = try pair.base()
        start(drei)
        expectWeek(drei, "0/3")
        app.terminate()

        let zwei = try pair.update()
        start(zwei, reset: false)
        expectWeek(zwei, "0/2")
        XCTAssertEqual(allCards().count, 1, "Nach der Aktualisierung darf genau eine Karte unter Heute stehen")
        XCTAssertTrue(card(zwei).exists, "Karte \(cardPrefix)\(zwei.itemId) fehlt nach der Aktualisierung")
    }

    /// Verhalten (AC-14): `withdraw.delivery` in denselben Speicher: die Karte verschwindet aus "Heute".
    func testRuecknahmeEntferntKarteAusHeute() throws {
        let pair = try ChainDelivery(ChainDelivery.kraft)
        let kraft = try pair.base()
        start(kraft)
        waitForCard(kraft)
        app.terminate()

        let withdraw = try pair.withdraw()
        launch(delivery: withdraw.json, seed: nil, reset: false)
        openTab(2)
        XCTAssertTrue(waitUntilGone(card(kraft), timeout: 20), "Karte \(cardPrefix)\(kraft.itemId) muss nach der Ruecknahme weg sein")
        XCTAssertEqual(allCards().count, 0, "Nach der Ruecknahme darf keine Karte unter Heute stehen")
    }
}
