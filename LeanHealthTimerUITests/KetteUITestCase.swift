//
//  KetteUITestCase.swift
//  LeanHealthTimerUITests
//
//  TDD RED #233 (S12 Schnitt 1, Epic #160): gemeinsame Helfer der drei Ketten-Klassen
//  (KetteKarteUITests, KetteStufenplanUITests, KetteZielStufeUITests). Reines Test-Geruest, keine Tests.
//  Spec: DOCS/specs/features/feature-233-wirkung-gewohnheiten.md.
//
//  Alle Lieferungen kommen ueber `ChainDelivery` aus den Paar-Dateien unter Contracts/deliveries/vertrag/ und werden per
//  `uitest-claude-apply` eingespeist. Geprueft wird nur ueber Kennungen, `accessibilityValue` und Existenz (CI laeuft englisch).
//  Jeder Test hat eigenen Speicher (`uitest-disk-store` + `uitest-reset-store`); Neustart- und Zweitlauf-Faelle starten den
//  zweiten Lauf ohne `uitest-reset-store`. Tab-Knoepfe haben keine Kennung: positionsbasiert (2 = Tracker, 3 = Kalender).
//

import XCTest

/// Sitzung fuer `uitest-seed-session`.
struct KetteSeed {
    let kind: String     // meditation | workout
    let minutes: String  // "2" oder kommagetrennt "4,5"
    /// Tage zurueck je Einheit (`UITEST_SEED_DAYS_AGO`), kommagetrennt und parallel zu `minutes`; `nil` = alle heute.
    var daysAgo: String? = nil

    /// #233 (F003, AC-G-51): `minutes` und `daysAgo` sind parallele Listen (gleich viele Eintraege; ohne `daysAgo` immer
    /// parallel). Ungleich lange Listen weist der Helfer ab (Geruesttest `KetteGeruestUITests/testSeedListenSindParallel`).
    var listsAreParallel: Bool {
        guard let daysAgo else { return true }
        let days = daysAgo.split(separator: ",", omittingEmptySubsequences: false)
        let mins = minutes.split(separator: ",", omittingEmptySubsequences: false)
        return days.count == mins.count && days.allSatisfy { Int($0.trimmingCharacters(in: .whitespaces)) != nil }
    }
}

/// #229 AC-33: feste Zeitpunkte der App-Uhr fuer die Zweig-Tests. Alle liegen in der Vergangenheit und mindestens 2 Stunden
/// von der 18-Uhr-Grenze des NoAlc-Tags entfernt (10:00 und 20:00 Ortszeit). Die einzige Stelle mit der echten Uhr ist
/// `jetzt()`, nur zur Herleitung dieser Konstanten; kein Test verzweigt danach.
enum FesteUhr {
    private static func jetzt() -> Date { Date() }

    private static func zeit(_ tag: Date, stunde: Int) -> Date {
        Calendar.current.date(bySettingHour: stunde, minute: 0, second: 0, of: tag)!
    }

    /// Gestern um `stunde` Uhr Ortszeit.
    static func gestern(stunde: Int) -> Date {
        let cal = Calendar.current
        return zeit(cal.date(byAdding: .day, value: -1, to: cal.startOfDay(for: jetzt()))!, stunde: stunde)
    }

    /// Erster Tag der Vorwoche (Wochenbeginn nach `firstWeekday` des Geraets), 00:00 Ortszeit.
    private static func vorwochenBeginn() -> Date {
        let cal = Calendar.current
        let beginn = cal.dateInterval(of: .weekOfYear, for: jetzt())!.start
        return cal.date(byAdding: .day, value: -7, to: beginn)!
    }

    /// Wochenmitte der Vorwoche (Tag mit Index 2 der Woche, also nie der Wochenbeginn) um `stunde` Uhr.
    static func wochenmitteVorwoche(stunde: Int) -> Date {
        zeit(Calendar.current.date(byAdding: .day, value: 2, to: vorwochenBeginn())!, stunde: stunde)
    }

    /// Wochenbeginn-Tag der Vorwoche (Index 0) um `stunde` Uhr.
    static func wochenbeginnVorwoche(stunde: Int) -> Date { zeit(vorwochenBeginn(), stunde: stunde) }

    static let gestern1000 = gestern(stunde: 10)
    static let gestern2000 = gestern(stunde: 20)
    static let wochenmitte1000 = wochenmitteVorwoche(stunde: 10)
    static let wochenmitte2000 = wochenmitteVorwoche(stunde: 20)
    static let wochenbeginn1000 = wochenbeginnVorwoche(stunde: 10)

    /// Ein fester Tag mitten im Monat (der 15.), unabhaengig vom echten Kalendertag.
    static let tagImMonat = 15

    /// Der `tagImMonat` des Vormonats (immer vergangen) um 10:00 Ortszeit (#229 Runde 8, AC-8).
    static let monatsmitte1000: Date = {
        let cal = Calendar.current
        let monatsBeginn = cal.dateInterval(of: .month, for: jetzt())!.start
        let vormonat = cal.date(byAdding: .month, value: -1, to: monatsBeginn)!
        return zeit(cal.date(byAdding: .day, value: tagImMonat - 1, to: vormonat)!, stunde: 10)
    }()

    /// Hängt `uitest-now` und `UITEST_NOW` (ISO 8601 mit Zeitzone) an den Start; ohne Zeitpunkt bleibt alles wie es war.
    static func anwenden(auf app: XCUIApplication, zeitpunkt: Date?) {
        guard let zeitpunkt else { return }
        let format = ISO8601DateFormatter()
        format.timeZone = TimeZone.current
        format.formatOptions = [.withInternetDateTime]
        app.launchArguments.append("uitest-now")
        app.launchEnvironment["UITEST_NOW"] = format.string(from: zeitpunkt)
    }
}

class KetteUITestCase: XCTestCase {
    var app: XCUIApplication!
    /// #229 AC-33: fester Zeitpunkt der App-Uhr fuer diesen Test (`nil` = echte Uhr). Wer ihn setzt, setzt ihn VOR dem Bauen
    /// der Lieferungen; Startdatum der Lieferung und `dayString(offset:)` rechnen dann von diesem Zeitpunkt.
    var festeUhr: Date? { didSet { ChainDelivery.referenzZeit = festeUhr } }
    /// Health wurde in diesem Test schon frisch zurueckgesetzt und erlaubt (Muster wie ChallengeQuelleUITests).
    var healthGrantedInThisTest = false
    /// Ruecknahmen (`Item.withdrawalJSON`) der in diesem Test gelieferten Challenges, je itemId (fuer den Abbau).
    private var deliveredChallenges: [String: String] = [:]

    /// Leert den Wegwerf-Speicher und nimmt dabei jede bisher gelieferte Challenge zurueck; `always`: auch ohne Challenge ein Leer-Start.
    private func withdrawDelivered(always: Bool) {
        let items: [ChainDelivery.Item?] = deliveredChallenges.sorted { $0.key < $1.key }
            .map { ChainDelivery.Item(json: $0.value, itemId: $0.key) }
        deliveredChallenges = [:]
        guard always || !items.isEmpty else { return }
        if app.state != .notRunning { app.terminate() }
        for item in items.isEmpty ? [nil] : items {
            launch(delivery: item, seed: nil, reset: true)
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
        }
    }

    /// #233 (AC-G-39): Aufbau raeumt alle Paar-Kennungen auf (eine Ruecknahme aus den Paaren, frischer Speicher), damit ein
    /// abgebrochener Lauf den naechsten nicht rot faerbt. `uitest-reset-store` leert auch die UserDefaults mit den Lieferungen (#229
    /// Runde 4); die Ruecknahme belegt den Weg ueber eine Lieferung und plant dabei gelieferte Erinnerungen ab.
    func withdrawAllPairs() {
        let json = ChainDelivery.withdrawalOfAllPairsJSON()
        guard !json.isEmpty else { return XCTFail("Ruecknahme aller Paare laesst sich nicht bauen") }
        launch(delivery: ChainDelivery.Item(json: json, itemId: "-"), seed: nil, reset: true)
        _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
        app.terminate()
    }

    let cardPrefix = "challengeCard_"
    let dayLabelId = "challengeDayLabel"
    let doneStateId = "challengeDoneState"
    let completeButtonId = "challengeCompleteButton"
    let checkinScalePrefix = "checkinScale_"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        festeUhr = nil
        deliveredChallenges = [:]
        withdrawAllPairs()
    }

    override func tearDown() {
        // Wegwerf-Speicher leeren, damit keine Karte in spaetere Tests (anderer Klassen mit uitest-disk-store) ragt.
        // Challenge-Rahmen liegen nicht im Wegwerf-Speicher, sondern in den UserDefaults (Ablage `claudeChallenges`); seit #229
        // Runde 4 leert `uitest-reset-store` auch diese. Die Ruecknahme jeder in diesem Test gelieferten Challenge bleibt, weil
        // nicht jede spaetere Klasse mit `uitest-reset-store` startet (Muster wie ChallengeStufenUITests).
        withdrawDelivered(always: true)
        if healthGrantedInThisTest {
            app.resetAuthorizationStatus(for: .health)
            healthGrantedInThisTest = false
        }
        festeUhr = nil
        super.tearDown()
    }

    // MARK: - Datum

    /// Tag als `yyyy-MM-dd` in Ortszeit, `offset` Tage ab heute.
    static func dayString(offset: Int) -> String {
        let cal = Calendar.current
        let d = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: ChainDelivery.referenzZeit ?? Date()))!
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    // MARK: - Lieferung lesen

    /// Der erste Eintrag der eingespeisten Lieferung (`items[0]`), aus dem JSON-Text der Lieferung.
    func itemDict(_ d: ChainDelivery.Item) -> [String: Any] {
        guard let data = d.json.data(using: .utf8),
              let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let items = root["items"] as? [[String: Any]], let first = items.first else {
            XCTFail("Lieferung nicht lesbar: \(d.itemId)")
            return [:]
        }
        return first
    }

    /// Karten-Tracker (`tracker_create` mit `answer`) tragen `card-` vor der itemId, Challenges nicht.
    func cardId(_ d: ChainDelivery.Item) -> String {
        let kind = itemDict(d)["kind"] as? String
        return cardPrefix + (kind == "tracker" ? "card-" : "") + d.itemId
    }

    // MARK: - Start und Navigation

    func launch(delivery: ChainDelivery.Item?, seed: KetteSeed?, reset: Bool) {
        app.launchArguments = ["enable-testing", "uitest-disk-store"]
        app.launchEnvironment = [:]
        if reset { app.launchArguments.append("uitest-reset-store") }
        if let delivery {
            if itemDict(delivery)["kind"] as? String == "challenge" { deliveredChallenges[delivery.itemId] = delivery.withdrawalJSON }
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery.json
        }
        if let seed {
            app.launchArguments.append("uitest-seed-session")
            app.launchEnvironment["UITEST_SEED_KIND"] = seed.kind
            app.launchEnvironment["UITEST_SEED_MINUTES"] = seed.minutes
            if let days = seed.daysAgo { app.launchEnvironment["UITEST_SEED_DAYS_AGO"] = days }
            app.launchEnvironment["UITEST_SEED_RESET"] = "1" // alte eigene Sitzungen von heute vorher loeschen
        }
        FesteUhr.anwenden(auf: app, zeitpunkt: festeUhr)
        app.launch()
    }

    func handleHealth(allow: Bool, required: Bool = false) {
        if allow {
            let allowed = app.allowAllHealthSheets(timeout: 30)
            if required { XCTAssertTrue(allowed, "Health-Blatt nicht erlaubt (Freigabe frisch zurueckgesetzt, Blatt erwartet)") }
        } else {
            app.dismissHealthSheetIfAny()
        }
    }

    func openTab(_ index: Int, allowHealth: Bool = false, requireSheet: Bool = false) {
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste fehlt")
        handleHealth(allow: allowHealth, required: requireSheet)
        XCTAssertEqual(app.tabBars.buttons.count, 4, "Erwartet 4 Tabs")
        app.tabBars.buttons.element(boundBy: index).tap()
    }

    /// Startet die App (optional mit Lieferung und Sitzung) und oeffnet den Tracker-Reiter ("Heute"). Mit Seed wird die
    /// Health-Freigabe vor dem ersten Seed-Start einmal frisch zurueckgesetzt (zwei Blaetter gleichzeitig zeigt der
    /// Simulator nicht an: erst ein Start ohne Seed fuer das Start-Blatt, dann der Seed-Start).
    func start(_ delivery: ChainDelivery.Item?, seed: KetteSeed? = nil, reset: Bool = true) {
        if reset { withdrawDelivered(always: false) }   // zweite Lieferung derselben itemId im selben Test: erst zuruecknehmen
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
        launch(delivery: delivery, seed: seed, reset: reset)
        openTab(2, allowHealth: seed != nil, requireSheet: fresh)
    }

    /// Neustart ohne Lieferung und ohne Reset: derselbe Speicher.
    func restart() {
        app.terminate()
        launch(delivery: nil, seed: nil, reset: false)
        openTab(2)
    }

    /// Hintergrund und zurueck: loest das Neuladen der Quellen aus.
    func backgroundAndReturn() {
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 20), "Tab-Leiste nach Rueckkehr fehlt")
    }

    // MARK: - Elemente

    func el(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    func card(_ d: ChainDelivery.Item) -> XCUIElement { el(cardId(d)) }

    func inCard(_ d: ChainDelivery.Item, _ id: String) -> XCUIElement {
        card(d).descendants(matching: .any)[id].firstMatch
    }

    func allCards() -> XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", cardPrefix))
    }

    @discardableResult
    func waitForCard(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let c = card(d)
        XCTAssertTrue(c.waitForExistence(timeout: 20), "Karte \(cardId(d)) fehlt (Lieferung angenommen?)", file: file, line: line)
        return c
    }

    func waitUntilGone(_ element: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    /// Wert von `challengeDayLabel` (`accessibilityValue`, E-Kennungswerte der Spec), nie der deutsche Text.
    func dayLabelValue(_ d: ChainDelivery.Item) -> String {
        let label = inCard(d, dayLabelId)
        XCTAssertTrue(label.waitForExistence(timeout: 10), "\(dayLabelId) fehlt in \(cardId(d))")
        return label.value as? String ?? ""
    }

    /// Wartet, bis `challengeDayLabel` den Wert `expected` traegt (Anzeige laedt asynchron), und prueft ihn dann.
    func assertDayLabel(_ d: ChainDelivery.Item, _ expected: String, file: StaticString = #filePath, line: UInt = #line) {
        waitForCard(d, file: file, line: line)
        let label = inCard(d, dayLabelId)
        _ = label.waitForExistence(timeout: 10)
        let match = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", expected), object: label)
        _ = XCTWaiter().wait(for: [match], timeout: 5)
        XCTAssertEqual(label.value as? String, expected, "Wert von \(dayLabelId)", file: file, line: line)
    }

    // MARK: - Zweite rote Phase #233: Wege ueber die echte Oberflaeche (nur Kennungen)

    let sheetTitleId = "challengeSheetTitle"
    let sheetQuestionId = "challengeSheetQuestion"
    let sheetConfirmId = "challengeSheetConfirm"
    let noAlcSteadyButtonId = "generic_💧"

    /// Tippt "Abschliessen" an der Karte und wartet auf das Blatt (`challengeSheetTitle`).
    func openCompleteSheet(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        let button = inCard(d, completeButtonId)
        XCTAssertTrue(button.waitForExistence(timeout: 10), "\(completeButtonId) fehlt in \(cardId(d))", file: file, line: line)
        let tap = {
            if !button.isHittable { self.app.swipeUp() }
            button.tap()
        }
        if app.healthSheetCoversApp {   // verspaetetes Start-Blatt, vor dem ersten Tipp
            app.dismissHealthSheetIfAny()
            guard !app.healthSheetCoversApp else {
                return XCTFail("Health-Blatt verdeckt die Karte und laesst sich nicht ablehnen", file: file, line: line)
            }
        }
        tap()
        XCTAssertTrue(reachedAfterTap(el(sheetTitleId), retap: tap), "Blatt oeffnet nicht (\(sheetTitleId) fehlt)", file: file, line: line)
    }

    /// #229 (AC-34, F010/F014): Wartet nach einem Tipp hoechstens 10 s auf `target` oder auf das System-Blatt "Health-Zugriff",
    /// das den Tipp geschluckt haben kann. Kommt das Blatt, wird es abgelehnt und genau EINMAL neu getippt (nur, wenn das Blatt
    /// danach weg ist und das Ziel fehlt). Ohne Blatt oder solange es stehen bleibt, gibt es keinen zweiten Tipp: Bleibt das
    /// Ziel bis zur Frist aus, ist das ein Fehler.
    func reachedAfterTap(_ target: XCUIElement, retap: () -> Void) -> Bool {
        let deadline = Date().addingTimeInterval(10)
        var sheetSeen = false
        while Date() < deadline {
            if target.waitForExistence(timeout: 0.5) { return true }
            if app.healthSheetCoversApp {
                if target.waitForExistence(timeout: 1) { return true }
                sheetSeen = true
                app.dismissHealthSheetIfAny()
                if target.waitForExistence(timeout: 1) { return true }
            }
            guard sheetSeen, !app.healthSheetCoversApp else { continue }
            retap()
            return target.waitForExistence(timeout: 10)
        }
        return false
    }

    /// #229 (F013, AC-18): Tippt `cell` erst, wenn sie antippbar ist und ihre Lage sich zwischen zwei Abfragen nicht mehr
    /// aendert (der Kalender rollt nach dem Laden noch einmal). Hoechstens 15 s; die Zeit zum Ablehnen eines Health-Blatts
    /// zaehlt nicht mit, hoechstens zweimal und nur, wenn das Blatt danach weg ist (sonst liefe die Frist nie ab).
    /// Kommt die Zelle nicht zur Ruhe, scheitert der Test mit eigener Meldung.
    func tapWhenStill(_ cell: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        var deadline = Date().addingTimeInterval(15)
        var extensions = 0
        var last: CGRect?
        while Date() < deadline {
            if app.healthSheetCoversApp {
                let begin = Date()
                app.dismissHealthSheetIfAny()
                if extensions < 2, !app.healthSheetCoversApp {
                    deadline.addTimeInterval(Date().timeIntervalSince(begin))
                    extensions += 1
                }
                last = nil
                continue
            }
            guard cell.waitForExistence(timeout: 0.5), cell.isHittable else { last = nil; continue }
            let frame = cell.frame
            if frame == last { return cell.tap() }
            last = frame
            _ = XCTWaiter().wait(for: [XCTestExpectation(description: "Abstand der Abfragen")], timeout: 0.3)
        }
        XCTAssertTrue(cell.exists, "Tageszelle von heute fehlt im Kalender", file: file, line: line)
        XCTFail("Tageszelle von heute kommt nicht zur Ruhe oder ist nicht antippbar", file: file, line: line)
    }

    /// Schliesst den heutigen Tag ueber das Blatt ab (ohne Notiz) und wartet auf den Erledigt-Zustand der Karte.
    func completeDayViaSheet(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        openCompleteSheet(d, file: file, line: line)
        let confirm = el(sheetConfirmId)
        XCTAssertTrue(confirm.waitForExistence(timeout: 10), "\(sheetConfirmId) fehlt im Blatt", file: file, line: line)
        confirm.tap()
        XCTAssertTrue(waitUntilGone(el(sheetTitleId), timeout: 10), "Blatt schliesst nicht", file: file, line: line)
        XCTAssertTrue(inCard(d, doneStateId).waitForExistence(timeout: 10),
                      "\(doneStateId) fehlt nach dem Abschliessen in \(cardId(d))", file: file, line: line)
    }

    /// Waehlt den Skalawert `n` an der Karte und tippt "Abschliessen" (Weg wie in KarteWocheUITests); wartet auf "Erledigt".
    func enterScale(_ d: ChainDelivery.Item, _ n: Int, file: StaticString = #filePath, line: UInt = #line) {
        let scale = inCard(d, "\(checkinScalePrefix)\(n)")
        XCTAssertTrue(scale.waitForExistence(timeout: 10), "\(checkinScalePrefix)\(n) fehlt in \(cardId(d))", file: file, line: line)
        scale.tap()
        let complete = inCard(d, completeButtonId)
        XCTAssertTrue(complete.waitForExistence(timeout: 10), "\(completeButtonId) fehlt in \(cardId(d))", file: file, line: line)
        if !complete.isHittable { app.swipeUp() }
        complete.tap()
        XCTAssertTrue(inCard(d, doneStateId).waitForExistence(timeout: 10),
                      "\(doneStateId) fehlt nach der Antwort \(n) in \(cardId(d))", file: file, line: line)
    }

    /// NoAlc-Eintrag ueber den vorhandenen Weg (Stufen-Knopf mit der Kennung `generic_💧` im Tracker-Reiter), danach
    /// Neuladen ueber Reiterwechsel. Aus KarteWocheUITests gehoben (#233, AC-G-31).
    func tapNoAlcSteady(file: StaticString = #filePath, line: UInt = #line) {
        let steady = app.buttons[noAlcSteadyButtonId].firstMatch
        var swipes = 0
        while !(steady.exists && steady.isHittable), swipes < 5 {
            app.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(steady.waitForExistence(timeout: 10) && steady.isHittable,
                      "NoAlc-Knopf \(noAlcSteadyButtonId) nicht erreichbar", file: file, line: line)
        steady.tap()
        handleHealth(allow: true) // Schreiben nach Health kann das Blatt zeigen
        openTab(3)
        openTab(2)
    }

    /// Oeffnet im Kalender-Reiter das Tagesblatt von heute (Zelle `calendar.day.<yyyy-MM-dd>`).
    func openCalendarToday(file: StaticString = #filePath, line: UInt = #line) {
        openTab(3)
        let cell = el("calendar.day.\(KetteUITestCase.dayString(offset: 0))")
        tapWhenStill(cell, file: file, line: line)
        XCTAssertTrue(reachedAfterTap(el("dayDetail.habitsSection"), retap: { self.tapWhenStill(cell, file: file, line: line) }),
                      "Tagesblatt zeigt den Abschnitt der Gewohnheiten nicht (dayDetail.habitsSection)", file: file, line: line)
    }

    /// Nach der Ruecknahme bleibt nichts geplant: keine Karte, keine Kopfzeile, kein Impuls, keine Ziel-Zeile unter Heute.
    func assertNothingPlanned(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(waitUntilGone(card(d), timeout: 20), "Karte \(cardId(d)) muss nach der Ruecknahme weg sein", file: file, line: line)
        XCTAssertEqual(allCards().count, 0, "Nach der Ruecknahme darf keine Karte unter Heute stehen", file: file, line: line)
        for id in [dayLabelId, "challengeImpulseText", "challengeQuestionText", "challengeMoment", doneStateId, completeButtonId] {
            XCTAssertFalse(el(id).exists, "\(id) darf nach der Ruecknahme nicht mehr stehen", file: file, line: line)
        }
        let goalLines = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'challengeGoalLine_'"))
        XCTAssertEqual(goalLines.count, 0, "Ziel-Zeile darf nach der Ruecknahme nicht mehr stehen", file: file, line: line)
    }

    // MARK: - Zweite rote Phase #233: Menue, Beenden, Blatt-Notiz (AC-G-39, AC-G-46; nur Kennungen)

    let sheetNoteFieldId = "challengeSheetNote"
    let sheetCancelButtonId = "challengeSheetCancel"

    func challengeMenuId(_ d: ChainDelivery.Item) -> String { "challengeMenu_\(d.itemId)" }
    /// Menueeintrag "beenden" der Challenge-Karte (Kennung kommt in GREEN an den Eintrag).
    func challengeMenuEndId(_ d: ChainDelivery.Item) -> String { "challengeMenuEnd_\(d.itemId)" }
    /// Roter Knopf der Rueckfrage zum Beenden (Kennung kommt in GREEN an den Knopf).
    func challengeEndConfirmId(_ d: ChainDelivery.Item) -> String { "challengeEndConfirm_\(d.itemId)" }

    /// Gelieferter Titel der Challenge (`items[0].title`).
    func deliveredTitle(_ d: ChainDelivery.Item) -> String { itemDict(d)["title"] as? String ?? "" }

    /// Der Tracker-Reiter ist offen (Auswahlzustand des dritten Tab-Knopfs statt einer Ueberschrift).
    func assertTrackerTabSelected(file: StaticString = #filePath, line: UInt = #line) {
        let tab = app.tabBars.buttons.element(boundBy: 2)
        XCTAssertTrue(tab.waitForExistence(timeout: 20), "Tab-Leiste fehlt", file: file, line: line)
        XCTAssertTrue(tab.isSelected, "Tracker-Reiter ist nicht offen", file: file, line: line)
    }

    /// Oeffnet das Menue "…" der Karte und wartet auf den Eintrag `challengeMenuEnd_<itemId>`.
    func openChallengeMenu(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        let menu = el(challengeMenuId(d))
        XCTAssertTrue(menu.waitForExistence(timeout: 10), "\(challengeMenuId(d)) fehlt an der Karte", file: file, line: line)
        XCTAssertTrue(menu.isHittable, "\(challengeMenuId(d)) ist nicht antippbar", file: file, line: line)
        menu.tap()
        XCTAssertTrue(el(challengeMenuEndId(d)).waitForExistence(timeout: 10),
                      "Menueeintrag \(challengeMenuEndId(d)) fehlt", file: file, line: line)
    }

    /// Zahl der Eintraege des geoeffneten Menues, ohne Text: iOS 27 zeigt es als Menu oder als Liste mit Zellen;
    /// die Liste wird ueber die Kennung eines ihrer Eintraege gefunden.
    func openMenuEntryCount(containing id: String, file: StaticString = #filePath, line: UInt = #line) -> Int {
        let asMenu = app.menus.firstMatch
        let asCollection = app.collectionViews.containing(.any, identifier: id).firstMatch
        XCTAssertTrue(asMenu.waitForExistence(timeout: 3) || asCollection.waitForExistence(timeout: 5),
                      "Geoeffnetes Menue weder als menu noch als Liste mit \(id) im Baum", file: file, line: line)
        if asMenu.exists { return max(asMenu.buttons.count, asMenu.menuItems.count) }
        return asCollection.cells.count
    }

    /// Menue der Karte oeffnen und "beenden" waehlen; danach steht die Rueckfrage (`challengeEndConfirm_<itemId>`).
    func openChallengeEndQuestion(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        openChallengeMenu(d, file: file, line: line)
        el(challengeMenuEndId(d)).tap()
        XCTAssertTrue(el(challengeEndConfirmId(d)).waitForExistence(timeout: 10),
                      "Rueckfrage erscheint nicht (\(challengeEndConfirmId(d)) fehlt)", file: file, line: line)
    }

    /// Beendet die Challenge ueber Menue und Rueckfrage und wartet, bis die Karte weg ist.
    func endChallengeViaMenu(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        openChallengeEndQuestion(d, file: file, line: line)
        el(challengeEndConfirmId(d)).tap()
        XCTAssertTrue(waitUntilGone(card(d)), "Karte \(cardId(d)) muss nach dem Beenden weg sein", file: file, line: line)
    }

    /// Kalender-Reiter: Die Gewohnheitsleiste traegt keine Karte mit dem gelieferten Titel der Challenge.
    func assertNotInHabitStrip(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        let title = deliveredTitle(d)
        XCTAssertFalse(title.isEmpty, "Lieferung \(d.itemId) traegt keinen Titel", file: file, line: line)
        openTab(3)
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'calendar.day.'"))
            .firstMatch.waitForExistence(timeout: 15), "Kalender nicht geladen", file: file, line: line)
        let stripCards = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier == 'calendar.habit.card' AND label CONTAINS %@", title))
        XCTAssertEqual(stripCards.count, 0, "Challenge darf nicht in der Gewohnheitsleiste stehen", file: file, line: line)
    }

    /// Tippt `text` in das Notizfeld des offenen Blatts.
    func typeIntoSheetNote(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        let field = el(sheetNoteFieldId)
        XCTAssertTrue(field.waitForExistence(timeout: 10), "\(sheetNoteFieldId) fehlt im Blatt", file: file, line: line)
        field.tap()
        field.typeText(text)
    }

    /// Bestaetigt das offene Blatt und wartet, bis es zu ist.
    func confirmCompleteSheet(file: StaticString = #filePath, line: UInt = #line) {
        let confirm = el(sheetConfirmId)
        XCTAssertTrue(confirm.waitForExistence(timeout: 10), "\(sheetConfirmId) fehlt im Blatt", file: file, line: line)
        confirm.tap()
        XCTAssertTrue(waitUntilGone(el(sheetTitleId), timeout: 10), "Blatt schliesst nicht", file: file, line: line)
    }
}
