//
//  ChallengeQuelleUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #213 (S8/11): Die Karte "Heute" fuellt sich von selbst aus Meditation, Workout oder Tracker.
//  Spec: DOCS/specs/features/feature-213-karte-quelle.md (AC-1 bis AC-4, AC-7, AC-8).
//  Aufruf: ./Scripts/run-uitests.sh ChallengeQuelleUITests/<Methode>   (oder ChallengeQuelleUITests/)
//
//  Lieferprobe: Die Lieferungen stammen aus den Beispieldateien in `Contracts/deliveries/valid/`
//  (challenge-goal-meditation-einueben.json, challenge-goal-bewegung-am-tag.json, challenge-goal-noalc.json);
//  `startDate` wird auf heute umgeschrieben, `itemId` und `deliveryId` tragen je Lauf ein Suffix. Eingespeist per
//  `uitest-claude-apply`. Geprueft wird ueber Kennungen und Zustaende (CI laeuft englisch), nie ueber Fliesstext.
//  Tab-Knoepfe haben keine Kennung: positionsbasiert (2 = Tracker, 3 = Kalender).
//
//  Sitzungen (Health-Persistenz): Der Simulator behaelt geschriebene Sitzungen ueber Tests und Starts hinweg, und
//  XCUITest kann sie nicht loeschen. Ohne Gegenmassnahme waere "9 Minuten erfuellen nicht" nach dem 10-Minuten-Test
//  falsch (Summe des Kalendertags). Deshalb setzen alle Laeufe mit `uitest-seed-session` zusaetzlich
//  `UITEST_SEED_RESET=1`: die App loescht vor dem Schreiben ihre eigenen heutigen Achtsamkeits- und
//  Workout-Sitzungen (nur die eigenen Proben; HKHealthStore darf das). Dadurch ist jeder Seed-Lauf unabhaengig vom
//  Vortest. Diese Variable steht NICHT in der Spec (Entscheidung 9) und ist eine noetige Ergaenzung. Laeufe OHNE
//  `uitest-seed-session` (z. B. AC-1, AC-7, der zweite Start in AC-8) fassen Health nicht an.
//

import XCTest

final class ChallengeQuelleUITests: XCTestCase {
    var app: XCUIApplication!
    private var itemIds: [String] = []
    /// Health wurde in diesem Test schon frisch zurueckgesetzt und erlaubt (zweiter Start im selben Test: kein Blatt mehr).
    private var healthGrantedInThisTest = false

    // Kennungen (Spec: Test Plan; Bestand: ChallengeHeuteKarteUITests, ChallengeStufenUITests)
    private let cardPrefix = "challengeCard_"                 // Bestand
    private let menuPrefix = "challengeMenu_"                 // Bestand
    private let autoLabelPrefix = "challengeAutoLabel_"       // NEU (S8, Spec Test Plan)
    private let goalLinePrefix = "challengeGoalLine_"         // NEU (S8, Spec Test Plan)
    private let doneStateId = "challengeDoneState"            // Bestand ("Erledigt")
    private let completeButtonId = "challengeCompleteButton"  // Bestand (Abschliessen)
    private let checkinScalePrefix = "checkinScale_"          // Bestand (S6 Skala), darf nie auf der Ziel-Karte stehen
    private let noAlcSteadyButtonId = "generic_💧"             // Bestand (LeanHealthTimerUITests.testNoAlcLevelButtonsHaveIdentifiers)

    private let sampleMeditation = "challenge-goal-meditation-einueben.json" // itemId in der Datei: claude.meditation-einueben-s8a1b2
    private let sampleWorkout = "challenge-goal-bewegung-am-tag.json"        // itemId in der Datei: claude.bewegung-am-tag-s8c3d4
    private let sampleNoAlc = "challenge-goal-noalc.json"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        for id in itemIds {
            if app.state != .notRunning { app.terminate() }
            launch(delivery: withdrawalJSON(itemId: id), seed: nil, reset: false)
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
        }
        itemIds = []
        // Seed-Tests haben Health erlaubt; Bestandstests erwarten den Ausgangszustand (frisch, nicht erlaubt).
        if healthGrantedInThisTest {
            if app.state != .notRunning { app.terminate() }
            app.resetAuthorizationStatus(for: .health)
            healthGrantedInThisTest = false
        }
        super.tearDown()
    }

    // MARK: - Lieferung aus der Beispieldatei

    private struct Delivery {
        let itemId: String
        let title: String
        let json: String
    }

    private struct Seed {
        let kind: String     // meditation | workout
        let minutes: String  // "10" oder kommagetrennt "4,5"
    }

    private func json(_ object: [String: Any]) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: object), as: UTF8.self)
    }

    private func dayString(offset: Int) -> String {
        let cal = Calendar.current
        let d = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: Date()))!
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    private func sampleURL(_ name: String, file: StaticString = #filePath) -> URL {
        URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/valid/\(name)").standardized
    }

    /// Lieferung der Beispieldatei, Start `daysAgo` Tage vor heute (0 = heute), je Aufruf eindeutige Kennung.
    private func makeDelivery(sample: String, daysAgo: Int = 0) throws -> Delivery {
        let data = try Data(contentsOf: sampleURL(sample))
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any], "\(sample): nicht lesbar")
        var delivery = try XCTUnwrap(root["delivery"] as? [String: Any], "Feld delivery fehlt")
        var items = try XCTUnwrap(delivery["items"] as? [[String: Any]])
        var item = items[0]
        let suffix = String(UUID().uuidString.prefix(6)).lowercased()
        let itemId = "claude.uitest-quelle-\(suffix)"
        item["itemId"] = itemId
        item["startDate"] = dayString(offset: -daysAgo)
        items[0] = item
        delivery["items"] = items
        delivery["deliveryId"] = UUID().uuidString.lowercased()
        itemIds.append(itemId)
        return Delivery(itemId: itemId, title: item["title"] as? String ?? "", json: json(delivery))
    }

    private func withdrawalJSON(itemId: String) -> String {
        json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-12-06T19:00:00Z", "why": "UI-Test Ruecknahme",
              "items": [["kind": "withdrawal", "itemId": itemId]]])
    }

    // MARK: - Start und Navigation

    private func launch(delivery: String?, seed: Seed?, reset: Bool) {
        app.launchArguments = ["enable-testing", "uitest-disk-store", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launchEnvironment = [:]
        if reset { app.launchArguments.append("uitest-reset-store") }
        if let delivery {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery
        }
        if let seed {
            app.launchArguments.append("uitest-seed-session")
            app.launchEnvironment["UITEST_SEED_KIND"] = seed.kind
            app.launchEnvironment["UITEST_SEED_MINUTES"] = seed.minutes
            app.launchEnvironment["UITEST_SEED_RESET"] = "1" // siehe Kopfkommentar
        }
        app.launch()
    }

    /// Health-Blatt: mit Seed (oder NoAlc-Eintrag) wird alles erlaubt, sonst abgelehnt (wie die Bestandstests).
    private func handleHealth(allow: Bool, required: Bool = false) {
        if allow {
            let allowed = app.allowAllHealthSheets(timeout: 30) // alle Blaetter nacheinander (Ein-Typ-Blatt, dann gross)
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

    private func start(_ d: Delivery, seed: Seed? = nil, reset: Bool = true) {
        // Frueher abgelehnte Freigabe uebersteht Starts (HealthKit Code=4): vor dem ersten Seed-Start zuruecksetzen.
        let fresh = seed != nil && !healthGrantedInThisTest
        if fresh {
            if app.state != .notRunning { app.terminate() }
            app.resetAuthorizationStatus(for: .health)
            healthGrantedInThisTest = true
            // Zwei Blaetter gleichzeitig (Start-Blatt "Minuten der Achtsamkeit" und Seed-Anfrage) zeigt der Simulator
            // nicht beide an (das zweite bleibt unsichtbar haengen, Beleg: Konsole, healthd "Enqueuing" ohne Abschluss).
            // Deshalb erst ein Start ohne Seed, der nur das Start-Blatt erlaubt; der Seed-Start fragt dann allein.
            app.launchArguments = ["enable-testing", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
            app.launchEnvironment = [:]
            app.launch()
            XCTAssertTrue(app.allowAllHealthSheets(timeout: 30, quiet: 3), "Start-Blatt (Minuten der Achtsamkeit) nicht erlaubt")
            app.terminate()
        }
        launch(delivery: d.json, seed: seed, reset: reset)
        openTab(2, allowHealth: seed != nil, requireSheet: fresh)
    }

    /// Hintergrund und zurueck: loest das Neuladen der Quellen aus (Spec Entscheidung 7: Vordergrund).
    private func backgroundAndReturn() {
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 20), "Tab-Leiste nach Rueckkehr fehlt")
    }

    private func el(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func card(_ d: Delivery) -> XCUIElement { el("\(cardPrefix)\(d.itemId)") }

    private func inCard(_ d: Delivery, _ id: String) -> XCUIElement {
        card(d).descendants(matching: .any)[id].firstMatch
    }

    @discardableResult
    private func waitForCard(_ d: Delivery) -> XCUIElement {
        let c = card(d)
        XCTAssertTrue(c.waitForExistence(timeout: 20), "Karte \(cardPrefix)\(d.itemId) fehlt (Lieferung angenommen? heute KIND_NOT_SUPPORTED)")
        return c
    }

    private func waitUntilGone(_ element: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    /// Wartet auf "Erledigt" der Karte. Kam der Seed erst nach dem ersten Laden an, holt ein Hintergrund-Zyklus
    /// das Neuladen nach (Vordergrund laedt neu).
    private func waitForDone(_ d: Delivery, file: StaticString = #filePath, line: UInt = #line) {
        if inCard(d, doneStateId).waitForExistence(timeout: 10) { return }
        backgroundAndReturn()
        openTab(2)
        waitForCard(d)
        XCTAssertTrue(inCard(d, doneStateId).waitForExistence(timeout: 15),
                      "\(doneStateId) fehlt: die Quelle hat den Tag nicht erfuellt", file: file, line: line)
    }

    /// Die Karte muss nach Seed UND Neuladen offen bleiben: erst Neuladen erzwingen, dann Abwesenheit pruefen.
    private func assertStaysOpen(_ d: Delivery, file: StaticString = #filePath, line: UInt = #line) {
        waitForCard(d)
        backgroundAndReturn()
        openTab(2)
        waitForCard(d)
        XCTAssertFalse(inCard(d, doneStateId).waitForExistence(timeout: 8),
                       "\(doneStateId) darf nicht erscheinen: die Quelle erfuellt das Ziel nicht", file: file, line: line)
    }

    private func assertNoManualEntryOnCard(_ d: Delivery, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(inCard(d, completeButtonId).exists, "Knopf \(completeButtonId) darf an einer Ziel-Karte nicht stehen", file: file, line: line)
        XCTAssertEqual(card(d).textFields.count + card(d).textViews.count, 0, "Ziel-Karte hat ein Eingabefeld", file: file, line: line)
        let scales = card(d).descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", checkinScalePrefix))
        XCTAssertEqual(scales.count, 0, "Ziel-Karte hat eine Skala (\(checkinScalePrefix)*)", file: file, line: line)
    }

    // MARK: - AC-1 (Lieferprobe, erster roter Test)

    /// Verhalten: "Meditation einueben" (10 Minuten Meditation taeglich, nie zuvor in der App) laeuft ohne Zutun:
    /// "Heute" zeigt die Karte mit Ziel-Zeile (10) und "fuellt sich von selbst", ohne Knopf zum Eintragen.
    func testMeditationEinuebenFuelltSichVonSelbst() throws {
        let d = try makeDelivery(sample: sampleMeditation)
        start(d)
        waitForCard(d)
        XCTAssertTrue(inCard(d, "\(autoLabelPrefix)\(d.itemId)").waitForExistence(timeout: 10),
                      "\(autoLabelPrefix)\(d.itemId) fehlt (Unterzeile 'fuellt sich von selbst')")
        let goal = inCard(d, "\(goalLinePrefix)\(d.itemId)")
        XCTAssertTrue(goal.waitForExistence(timeout: 10), "\(goalLinePrefix)\(d.itemId) fehlt (Ziel-Zeile)")
        XCTAssertTrue(goal.label.contains("10"), "Ziel-Zeile nennt nicht die 10 Minuten: \(goal.label)")
        assertNoManualEntryOnCard(d)
    }

    // MARK: - AC-2

    /// Verhalten: Eine Meditationssitzung von 10 Minuten (echt in Health geschrieben) erfuellt den Tag ohne Zutun.
    /// Hinweis Tagespunkt: im Bestand gibt es keine Kennung/accessibilityValue fuer die Tagespunkte der Karte
    /// (siehe Bericht); geprueft wird der Erledigt-Zustand `challengeDoneState`.
    func testMeditationSitzungErfuelltTag() throws {
        let d = try makeDelivery(sample: sampleMeditation)
        start(d, seed: Seed(kind: "meditation", minutes: "10"))
        waitForCard(d)
        waitForDone(d)
        assertNoManualEntryOnCard(d)
    }

    /// Verhalten: 4 + 5 Minuten (zusammen 9) erfuellen das Ziel von 10 nicht; 4 + 6 (zusammen 10) schon.
    /// Unabhaengigkeit vom Vortest: jeder Lauf setzt `UITEST_SEED_RESET=1` (alte eigene Sitzungen des Tages weg).
    func testNeunMinutenErfuellenNichtUndZusammenZehnSchon() throws {
        let first = try makeDelivery(sample: sampleMeditation)
        start(first, seed: Seed(kind: "meditation", minutes: "4,5"))
        assertStaysOpen(first)
        app.terminate()

        let second = try makeDelivery(sample: sampleMeditation)
        start(second, seed: Seed(kind: "meditation", minutes: "4,6"))
        waitForCard(second)
        waitForDone(second)
    }

    // MARK: - AC-3

    /// Verhalten: "Bewegung am Tag" (20 Minuten Workout): ein Workout von 20 Minuten erfuellt den Tag,
    /// eine Meditation von 20 Minuten nicht (nur Workout-Minuten zaehlen).
    func testBewegungAmTagNurWorkoutZaehlt() throws {
        let a = try makeDelivery(sample: sampleWorkout)
        start(a, seed: Seed(kind: "workout", minutes: "20"))
        waitForCard(a)
        waitForDone(a)
        app.terminate()

        let b = try makeDelivery(sample: sampleWorkout)
        start(b, seed: Seed(kind: "meditation", minutes: "20")) // Reset entfernt das Workout des ersten Laufs
        assertStaysOpen(b)
    }

    // MARK: - AC-4

    /// Verhalten: "Mehr trinken" (Quelle Tracker NoAlc): Der NoAlc-Eintrag im Tracker-Reiter fuellt die Karte,
    /// auf der Karte wird nichts eingetragen.
    /// Erwarteter Tag (NoAlc-Stichtag 18 Uhr, Spec Entscheidung 5): ab 18:00 Ortszeit zaehlt der Eintrag fuer den
    /// heutigen Kalendertag, die heutige Karte ist erledigt. Vor 18:00 zaehlt er fuer GESTERN; die heutige Karte
    /// bleibt offen (Karte existiert, kein Erledigt). Der Test prueft den Zweig, der zur Uhrzeit des Laufs passt.
    func testTrackerQuelleFuelltKarteAusNoAlcEintrag() throws {
        let d = try makeDelivery(sample: sampleNoAlc)
        start(d, seed: nil)
        waitForCard(d)
        XCTAssertTrue(inCard(d, "\(autoLabelPrefix)\(d.itemId)").waitForExistence(timeout: 10),
                      "\(autoLabelPrefix)\(d.itemId) fehlt (Tracker-Quelle fuellt sich selbst)")
        XCTAssertFalse(inCard(d, doneStateId).exists, "Vor dem NoAlc-Eintrag darf nichts erledigt sein")

        // NoAlc-Eintrag ueber den vorhandenen Weg: Stufen-Knopf "Steady" (Kennung generic_💧) im Tracker-Reiter
        let steady = app.buttons[noAlcSteadyButtonId].firstMatch
        var swipes = 0
        while !(steady.exists && steady.isHittable), swipes < 5 {
            app.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(steady.waitForExistence(timeout: 10) && steady.isHittable, "NoAlc-Knopf \(noAlcSteadyButtonId) nicht erreichbar")
        steady.tap()
        handleHealth(allow: true) // Schreiben nach Health kann das Blatt zeigen

        // Neuladen ueber Reiterwechsel (Spec Entscheidung 7: beim Oeffnen des Reiters)
        openTab(3)
        openTab(2)
        waitForCard(d)

        let hour = Calendar.current.component(.hour, from: Date())
        if hour >= 18 {
            waitForDone(d)
        } else {
            XCTAssertFalse(inCard(d, doneStateId).waitForExistence(timeout: 8),
                           "Vor 18 Uhr zaehlt der NoAlc-Eintrag fuer gestern; die heutige Karte bleibt offen")
        }
        assertNoManualEntryOnCard(d)
    }

    // MARK: - AC-7

    /// Verhalten: Die Karte hat keine Oberflaeche, um Quelle oder Ziel zu waehlen oder etwas einzutragen:
    /// Menue mit genau einem Eintrag (Beenden), kein Textfeld, keine Skala, kein Abschliessen-Knopf.
    func testKarteHatKeineQuellenwahl() throws {
        let d = try makeDelivery(sample: sampleMeditation)
        start(d)
        waitForCard(d)
        XCTAssertTrue(inCard(d, "\(goalLinePrefix)\(d.itemId)").waitForExistence(timeout: 10),
                      "\(goalLinePrefix)\(d.itemId) fehlt: ohne Ziel-Zeile ist die Pruefung der Karte wertlos")
        assertNoManualEntryOnCard(d)

        let menu = el("\(menuPrefix)\(d.itemId)")
        XCTAssertTrue(menu.waitForExistence(timeout: 10), "\(menuPrefix)\(d.itemId) fehlt an der Karte")
        menu.tap()
        let entry = app.buttons["Challenge beenden"].firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 10), "Eintrag 'Challenge beenden' fehlt")
        // iOS 27: geoeffnetes Menue als Menu oder als CollectionView mit Cells (wie ChallengeBeendenUITests)
        let asCollection = app.collectionViews.containing(NSPredicate(format: "label == 'Challenge beenden'")).firstMatch
        let asMenu = app.menus.firstMatch
        XCTAssertTrue(asMenu.waitForExistence(timeout: 3) || asCollection.waitForExistence(timeout: 5),
                      "Geoeffnetes Menue weder als menu noch als Liste im Baum")
        let opened = asMenu.exists ? asMenu : asCollection
        let entries = asMenu.exists ? max(opened.buttons.count, opened.menuItems.count) : opened.cells.count
        XCTAssertEqual(entries, 1, "Menue darf genau einen Eintrag haben (keine Wahl von Quelle oder Ziel)")
        app.dismissQuestionBubble()
    }

    // MARK: - AC-8

    /// Verhalten: Beenden entfernt die Karte (auch aus der Gewohnheitsleiste), die gespeicherte Sitzung bleibt:
    /// dieselbe Lieferung erneut (ohne neue Sitzung, ohne Seed) zeigt den heutigen Tag sofort erledigt.
    func testBeendenLaesstSitzungenStehen() throws {
        let d = try makeDelivery(sample: sampleMeditation)
        start(d, seed: Seed(kind: "meditation", minutes: "10"))
        waitForCard(d)
        waitForDone(d) // Vorbedingung: Sitzung ist gespeichert und gelesen

        let menu = el("\(menuPrefix)\(d.itemId)")
        XCTAssertTrue(menu.waitForExistence(timeout: 10), "\(menuPrefix)\(d.itemId) fehlt an der Karte")
        menu.tap()
        let entry = app.buttons["Challenge beenden"].firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 10), "Eintrag 'Challenge beenden' fehlt")
        entry.tap()
        let confirm = app.questionButton("Beenden")
        XCTAssertNotNil(confirm, "Roter Knopf 'Beenden' fehlt in der Rueckfrage")
        confirm?.tap()
        XCTAssertTrue(waitUntilGone(card(d)), "Karte muss nach dem Beenden weg sein")

        openTab(3)
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'calendar.day.'"))
            .firstMatch.waitForExistence(timeout: 15), "Kalender nicht geladen")
        let stripCards = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier == 'calendar.habit.card' AND label CONTAINS %@", d.title))
        XCTAssertEqual(stripCards.count, 0, "Challenge darf nicht in der Gewohnheitsleiste stehen")

        // Erneut einspeisen, KEIN Seed: die alte Sitzung liegt weiter in Health (neue Kennung, gleicher Inhalt;
        // Health wird nicht angefasst, das Speicherfeld der Tracker wird nicht zurueckgesetzt)
        app.terminate()
        let again = try makeDelivery(sample: sampleMeditation)
        launch(delivery: again.json, seed: nil, reset: false)
        openTab(2)
        waitForCard(again)
        waitForDone(again)
    }
}
