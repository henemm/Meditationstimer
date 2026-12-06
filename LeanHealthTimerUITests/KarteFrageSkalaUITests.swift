//
//  KarteFrageSkalaUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #173 (S6, Epic #160): Karte "Frage und Skala 1-5 mit Notiz" unter "Heute" (AC-1 bis AC-5, AC-8).
//  Spec: DOCS/specs/features/feature-173-checkin.md, ersetzt CheckInKarteUITests.
//  Aufruf: ./Scripts/run-uitests.sh KarteFrageSkalaUITests/<Methode>
//
//  Anlegen NUR per Lieferung: Startargument `uitest-claude-apply`, `UITEST_CLAUDE_DELIVERY` = Beispieldatei aus
//  Contracts/deliveries/valid/ (deliveryId und itemId je Lauf neu, beim Abendrueckblick startDate = heute).
//  Kein Vorlagen-Weg, kein Bearbeiten. Tab-Knoepfe haben keine Kennung: positionsbasiert (2 = Tracker, 3 = Kalender).
//  Challenge-Rahmen liegen in UserDefaults und werden im tearDown per Ruecknahme geloest.
//

import XCTest

final class KarteFrageSkalaUITests: XCTestCase {
    var app: XCUIApplication!
    private var challengeIds: [String] = []
    private let schlafFrage = "Wie erholt bist du aufgewacht?"
    private let dankFrage = "Wofür bist du heute dankbar?"
    private let ersteAbendFrage = "Was hat dich heute zum Lächeln gebracht?"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        for id in challengeIds {
            if app.state != .notRunning { app.terminate() }
            launch(delivery: withdrawalJSON(itemId: id), diskStore: false, reset: false)
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
        }
        challengeIds = []
        super.tearDown()
    }

    // MARK: - Lieferungen aus den Beispieldateien

    private func json(_ object: Any) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: object), as: UTF8.self)
    }

    private func today() -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    /// Beispieldatei aus valid/ als Lieferung; deliveryId und itemId tragen je Lauf ein Suffix.
    private func sample(_ file: String, filePath: StaticString = #filePath) -> (json: String, itemId: String) {
        let url = URL(fileURLWithPath: "\(filePath)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/valid/\(file)").standardized
        let data = try! Data(contentsOf: url)
        var root = try! JSONSerialization.jsonObject(with: data) as! [String: Any]
        var delivery = root["delivery"] as! [String: Any]
        delivery["deliveryId"] = UUID().uuidString.lowercased()
        var items = delivery["items"] as! [[String: Any]]
        let suffix = String(UUID().uuidString.prefix(6)).lowercased()
        let itemId = "\(items[0]["itemId"] as! String)-\(suffix)"
        items[0]["itemId"] = itemId
        if items[0]["kind"] as? String == "challenge" {
            items[0]["startDate"] = today()
            challengeIds.append(itemId)
        }
        delivery["items"] = items
        root["delivery"] = delivery
        return (json(delivery), itemId)
    }

    private func withdrawalJSON(itemId: String) -> String {
        json(["format": "hhhaven.delivery/2", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-12-06T11:15:00Z", "why": "UI-Test Ruecknahme",
              "items": [["kind": "withdrawal", "itemId": itemId]]])
    }

    // MARK: - Start und Navigation

    private func launch(delivery: String?, diskStore: Bool = false, reset: Bool = false) {
        app.launchArguments = ["enable-testing", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        if diskStore { app.launchArguments.append("uitest-disk-store") }
        if reset { app.launchArguments.append("uitest-reset-store") }
        app.launchEnvironment = [:]
        if let delivery {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery
        }
        app.launch()
    }

    private func tab(_ index: Int) -> XCUIElement {
        XCTAssertEqual(app.tabBars.buttons.count, 4, "Erwartet 4 Tabs")
        return app.tabBars.buttons.element(boundBy: index)
    }

    private func openTrackerTab() {
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste fehlt")
        app.dismissHealthSheetIfAny()
        tab(2).tap()
    }

    /// Startet mit der Beispieldatei und wartet auf die Karte.
    @discardableResult
    private func start(_ file: String, diskStore: Bool = false, reset: Bool = false) -> String {
        let s = sample(file)
        launch(delivery: s.json, diskStore: diskStore, reset: reset)
        openTrackerTab()
        let c = card()
        XCTAssertTrue(c.waitForExistence(timeout: 20), "Karte challengeCard_… fehlt (Lieferung angenommen?)")
        return s.itemId
    }

    private func el(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func cards(prefix: String) -> XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix))
    }

    /// Karte eines Karten-Trackers (Kennung `challengeCard_card-<itemId>`).
    private func card() -> XCUIElement { cards(prefix: "challengeCard_card-").firstMatch }

    private func inCard(_ id: String) -> XCUIElement { card().descendants(matching: .any)[id].firstMatch }

    private func scale(_ n: Int) -> XCUIElement { inCard("checkinScale_\(n)") }

    private func tapScale(_ n: Int) {
        let b = scale(n)
        XCTAssertTrue(b.waitForExistence(timeout: 10), "checkinScale_\(n) fehlt")
        b.tap()
    }

    private func typeNote(_ text: String, in query: () -> XCUIElement) {
        let field = query()
        XCTAssertTrue(field.waitForExistence(timeout: 10), "Notizfeld fehlt")
        field.tap()
        field.typeText(text)
    }

    private func complete(in query: () -> XCUIElement) {
        let button = query()
        XCTAssertTrue(button.waitForExistence(timeout: 10), "Abschliessen fehlt")
        if !button.isHittable { app.swipeUp() }
        button.tap()
    }

    private func waitUntilGone(_ element: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    private func dayCellID(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = Calendar.current.timeZone
        f.dateFormat = "yyyy-MM-dd"
        return "calendar.day.\(f.string(from: date))"
    }

    private func openCalendarToday() {
        tab(3).tap()
        app.dismissHealthSheetIfAny()
        let cell = el(dayCellID(Date()))
        XCTAssertTrue(cell.waitForExistence(timeout: 15), "Tageszelle fehlt")
        cell.tap()
    }

    private func habitValues(_ label: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'dayDetail.habitValue.' AND label == %@", label)).firstMatch
    }

    // MARK: - AC-1 Lieferprobe

    /// Verhalten (AC-1): Der gelieferte Schlaf-Check steht ohne weiteres Zutun als Karte unter "Heute": Frage, "täglich",
    /// Zahlen 1 bis 5, Notizfeld, Abschliessen; die Frage steht nur einmal im Reiter (nicht zusaetzlich in der Liste).
    func testSchlafCheckErscheintAlsKarteUnterHeute() throws {
        start("tracker-schlaf-check.json")
        XCTAssertTrue(el("challengeTodaySection").waitForExistence(timeout: 10), "Ueberschrift Heute fehlt")

        let question = inCard("challengeQuestionText")
        XCTAssertTrue(question.waitForExistence(timeout: 10), "Frage fehlt")
        XCTAssertEqual(question.label, schlafFrage)
        XCTAssertEqual(inCard("challengeDayLabel").label, "täglich")
        for n in 1...5 { XCTAssertTrue(scale(n).exists, "checkinScale_\(n) fehlt") }
        let note = inCard("challengeInlineNote")
        let button = inCard("challengeCompleteButton")
        XCTAssertTrue(note.exists, "Notizfeld fehlt")
        XCTAssertTrue(button.exists, "Abschliessen fehlt")
        XCTAssertLessThan(question.frame.maxY, scale(1).frame.minY + 1, "Frage steht nicht ueber der Zahlenreihe")
        XCTAssertLessThan(scale(1).frame.maxY, note.frame.minY + 1, "Zahlenreihe steht nicht ueber dem Notizfeld")
        XCTAssertLessThan(note.frame.maxY, button.frame.minY + 1, "Notizfeld steht nicht ueber Abschliessen")

        let count = app.staticTexts.matching(NSPredicate(format: "label == %@", schlafFrage)).count
        XCTAssertEqual(count, 1, "Die Frage darf nur einmal im Reiter stehen (nicht zusaetzlich in der Liste)")
    }

    // MARK: - AC-2 Antwort

    /// Verhalten (AC-2): 4 ohne Notiz abschliessen zeigt "✓ 4 von 5" ohne Notiz; die Antwort am selben Tag mit Notiz
    /// ergaenzen zeigt die Notiz, die 4 bleibt.
    func testAntwortVierOhneNotizUndNotizSpaeter() throws {
        start("tracker-schlaf-check.json")
        tapScale(4)
        complete { self.inCard("challengeCompleteButton") }

        let done = inCard("challengeDoneState")
        XCTAssertTrue(done.waitForExistence(timeout: 10), "Erledigt fehlt")
        XCTAssertEqual(done.label, "✓ 4 von 5")
        XCTAssertFalse(inCard("challengeDoneNote").exists, "Ohne Eingabe darf keine Notiz stehen")
        XCTAssertFalse(scale(4).exists, "Zahlenreihe muss nach dem Abschliessen weg sein")
        XCTAssertFalse(inCard("challengeInlineNote").exists, "Notizfeld muss weg sein")

        done.tap()
        XCTAssertTrue(scale(4).waitForExistence(timeout: 10), "Zahlenreihe muss wieder da sein")
        XCTAssertTrue(scale(4).isSelected, "Bisherige Zahl 4 muss vorgewaehlt sein")
        typeNote("Der Kopf war klar.") { self.inCard("challengeInlineNote") }
        complete { self.inCard("challengeCompleteButton") }

        XCTAssertEqual(inCard("challengeDoneState").label, "✓ 4 von 5")
        let doneNote = inCard("challengeDoneNote")
        XCTAssertTrue(doneNote.waitForExistence(timeout: 5), "Notiz fehlt")
        XCTAssertEqual(doneNote.label, "„Der Kopf war klar.“")
        XCTAssertEqual(cards(prefix: "challengeCard_card-").count, 1)
    }

    /// Verhalten (AC-2): Die Antwort (4 und Notiz) ueberlebt einen Neustart mit demselben Speicher, ohne neue Lieferung.
    func testAntwortUeberstehtNeustart() throws {
        start("tracker-schlaf-check.json", diskStore: true, reset: true)
        tapScale(4)
        typeNote("Lange geschlafen.") { self.inCard("challengeInlineNote") }
        complete { self.inCard("challengeCompleteButton") }
        XCTAssertTrue(inCard("challengeDoneState").waitForExistence(timeout: 10), "Erledigt fehlt")
        app.terminate()

        launch(delivery: nil, diskStore: true, reset: false)
        openTrackerTab()
        XCTAssertTrue(card().waitForExistence(timeout: 20), "Karte muss nach dem Neustart da sein")
        let done = inCard("challengeDoneState")
        XCTAssertTrue(done.waitForExistence(timeout: 10), "Erledigt fehlt nach Neustart")
        XCTAssertEqual(done.label, "✓ 4 von 5")
        XCTAssertEqual(inCard("challengeDoneNote").label, "„Lange geschlafen.“")
    }

    /// Verhalten (AC-2, Nutzenbeweis): Ohne gewaehlte Zahl ist Abschliessen aus; Tippen auf 4 waehlt nur aus
    /// und speichert nichts, erst Abschliessen speichert.
    func testCompleteDisabledWithoutScale() throws {
        start("tracker-schlaf-check.json")
        let button = inCard("challengeCompleteButton")
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        XCTAssertFalse(button.isEnabled, "Ohne Zahl muss Abschliessen deaktiviert sein")

        tapScale(4)
        XCTAssertTrue(button.isEnabled, "Mit Zahl muss Abschliessen aktiv sein")
        XCTAssertFalse(inCard("challengeDoneState").exists, "Tippen auf eine Zahl speichert nicht")
    }

    /// Verhalten (AC-2, Nutzenbeweis): Es ist immer nur eine Zahl gewaehlt; Tippen auf 2 loest die 4 ab.
    func testSelectedScaleHasOnlyOneSelected() throws {
        start("tracker-schlaf-check.json")
        tapScale(4)
        XCTAssertTrue(scale(4).isSelected, "4 muss ausgewaehlt sein")
        for n in [1, 2, 3, 5] { XCTAssertFalse(scale(n).isSelected, "\(n) darf nicht ausgewaehlt sein") }
        tapScale(2)
        XCTAssertTrue(scale(2).isSelected, "2 muss ausgewaehlt sein")
        XCTAssertFalse(scale(4).isSelected, "4 darf nach Wechsel auf 2 nicht mehr ausgewaehlt sein")
    }

    // MARK: - AC-3 Frage-Tage

    /// Verhalten (AC-3): Der gelieferte Abendrueckblick zeigt unter "Heute" die Frage des Tages (die erste der 14)
    /// mit Notizfeld; mit Notiz abschliessen zeigt die Notiz auf der Karte.
    func testAbendrueckblickZeigtFrageDesTages() throws {
        let s = sample("challenge-abendrueckblick.json")
        launch(delivery: s.json)
        openTrackerTab()
        let c = el("challengeCard_\(s.itemId)")
        XCTAssertTrue(c.waitForExistence(timeout: 20), "Karte des Abendrueckblicks fehlt")

        let question = c.descendants(matching: .any)["challengeQuestionText"].firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 10), "Frage fehlt")
        XCTAssertEqual(question.label, ersteAbendFrage)
        let field = c.descendants(matching: .any)["challengeInlineNote"].firstMatch
        XCTAssertTrue(field.exists, "Notizfeld fehlt")
        field.tap()
        field.typeText("Der Kaffee am Morgen.")
        complete { c.descendants(matching: .any)["challengeCompleteButton"].firstMatch }

        let note = c.descendants(matching: .any)["challengeDoneNote"].firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 10), "Notiz fehlt nach dem Abschliessen")
        XCTAssertEqual(note.label, "„Der Kaffee am Morgen.“")
    }

    // MARK: - AC-4 dritter Inhalt

    /// Verhalten (AC-4): Dankbarkeit mit Notiz: Karte mit Frage und Notizfeld, keine Zahlenreihe; Notiz abschliessen zeigt sie.
    func testDankbarkeitMitNotizSchliesstAb() throws {
        start("tracker-dankbarkeit.json")
        XCTAssertEqual(inCard("challengeQuestionText").label, dankFrage)
        XCTAssertTrue(inCard("challengeInlineNote").exists, "Notizfeld fehlt")
        XCTAssertFalse(scale(1).exists, "Bei Antwort Notiz darf es keine Zahlenreihe geben")

        typeNote("Für die Ruhe am Abend.") { self.inCard("challengeInlineNote") }
        complete { self.inCard("challengeCompleteButton") }

        let note = inCard("challengeDoneNote")
        XCTAssertTrue(note.waitForExistence(timeout: 10), "Notiz fehlt nach dem Abschliessen")
        XCTAssertEqual(note.label, "„Für die Ruhe am Abend.“")
    }

    // MARK: - AC-5 Wortlaut

    /// Verhalten (AC-5): Genau der freigegebene Wortlaut: "täglich", Knoepfe "1" bis "5", Platzhalter "Notiz …",
    /// "Abschließen", nach der Antwort "✓ 4 von 5".
    func testWortlautKarteSkala() throws {
        start("tracker-schlaf-check.json")
        XCTAssertEqual(inCard("challengeDayLabel").label, "täglich")
        for n in 1...5 { XCTAssertEqual(scale(n).label, "\(n)", "Beschriftung von checkinScale_\(n)") }
        XCTAssertEqual(inCard("challengeInlineNote").placeholderValue, "Notiz …")
        XCTAssertEqual(inCard("challengeCompleteButton").label, "Abschließen")
        tapScale(4)
        complete { self.inCard("challengeCompleteButton") }
        XCTAssertEqual(inCard("challengeDoneState").label, "✓ 4 von 5")
    }

    /// Verhalten (AC-5): Das Kalender-Tagesblatt zeigt heute den Schlaf-Check mit "4 von 5" und der Notiz in Anfuehrungszeichen.
    func testTagesblattZeigtNVonFuenfUndNotiz() throws {
        start("tracker-schlaf-check.json")
        tapScale(4)
        typeNote("Lange geschlafen.") { self.inCard("challengeInlineNote") }
        complete { self.inCard("challengeCompleteButton") }
        XCTAssertTrue(inCard("challengeDoneState").waitForExistence(timeout: 10), "Erledigt fehlt")

        openCalendarToday()
        let value = habitValues("4 von 5")
        XCTAssertTrue(value.waitForExistence(timeout: 10), "Wert '4 von 5' fehlt im Tagesblatt")
        let uuid = value.identifier.replacingOccurrences(of: "dayDetail.habitValue.", with: "")
        XCTAssertTrue(el("dayDetail.habitRow.\(uuid)").exists, "Zeile der Karte fehlt")
        XCTAssertTrue(app.staticTexts["Schlaf-Check"].exists, "Trackername als Zeilenname fehlt")
        let note = el("dayDetail.habitNote.\(uuid)")
        XCTAssertTrue(note.waitForExistence(timeout: 5), "Notiz fehlt")
        XCTAssertEqual(note.label, "„Lange geschlafen.“")
    }

    // MARK: - AC-8 Loeschen, keine Vorlage

    /// Oeffnet das Menue der Karte und waehlt "Löschen"; danach steht die Rueckfrage "Tracker löschen?" da.
    @discardableResult
    private func openDeleteQuestion() -> CGRect? {
        let menu = cards(prefix: "challengeMenu_card-").firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 10), "Menue challengeMenu_card-… fehlt an der Karte")
        menu.tap()
        let entry = app.buttons["Löschen"].firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 10), "Menueeintrag 'Löschen' fehlt")
        let frame = entry.frame
        entry.tap()
        XCTAssertTrue(app.staticTexts["Tracker löschen?"].waitForExistence(timeout: 10), "Rueckfrage 'Tracker löschen?' fehlt")
        return frame
    }

    /// Verhalten (AC-8, K7): Keine Vorlage "Check-in" in "Tracker hinzufuegen", kein "•••"-Knopf `checkinMenu`
    /// auf der Karte, und das Menue der Karte oeffnet kein Bearbeiten-Blatt.
    func testKeineVorlageCheckInUndKeinBearbeitenBlatt() throws {
        start("tracker-schlaf-check.json")
        XCTAssertFalse(el("checkinMenu").exists, "Es darf keinen •••-Knopf checkinMenu geben")
        let menu = cards(prefix: "challengeMenu_card-").firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 10), "Menue der Karte fehlt")
        menu.tap()
        XCTAssertTrue(app.buttons["Löschen"].firstMatch.waitForExistence(timeout: 10), "Menue zeigt kein 'Löschen'")
        XCTAssertFalse(el("trackerEditor.nameField").exists, "Das Menue darf kein Bearbeiten-Blatt oeffnen")
        app.dismissQuestionBubble()
        XCTAssertTrue(waitUntilGone(app.buttons["Löschen"].firstMatch), "Menue schliesst nicht")

        let addButton = app.buttons.matching(
            NSPredicate(format: "identifier == 'addTrackerButton' OR label == 'Add Tracker' OR label == 'Tracker hinzufügen'")
        ).firstMatch
        var swipes = 0
        while !addButton.exists && swipes < 4 {
            app.scrollViews.firstMatch.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(addButton.waitForExistence(timeout: 5), "addTrackerButton nicht gefunden")
        addButton.tap()
        XCTAssertTrue(app.staticTexts["Doomscrolling"].waitForExistence(timeout: 10), "Blatt Tracker hinzufügen fehlt")
        let checkIn = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Check-in'"))
        for _ in 0..<4 {
            XCTAssertEqual(checkIn.count, 0, "Es darf keine Vorlage Check-in geben")
            app.swipeUp()
        }
        XCTAssertEqual(checkIn.count, 0, "Es darf keine Vorlage Check-in geben")
    }

    /// Verhalten (AC-8): Menue "…" -> "Löschen" -> Rueckfrage -> "Löschen" entfernt Karte und Ueberschrift "Heute".
    func testKarteLoeschenEntferntKarteAusHeute() throws {
        start("tracker-schlaf-check.json")
        let frame = openDeleteQuestion()
        let confirm = app.questionButton("Löschen", excluding: frame)
        XCTAssertNotNil(confirm, "Roter Knopf 'Löschen' fehlt in der Rueckfrage")
        confirm?.tap()

        XCTAssertTrue(waitUntilGone(card()), "Karte muss nach dem Loeschen weg sein")
        XCTAssertTrue(waitUntilGone(el("challengeTodaySection")), "Ohne Karte keine Ueberschrift Heute")
    }

    /// Verhalten (AC-8, Nutzenbeweis): "Löschen" in der Rueckfrage abbrechen laesst die Karte stehen.
    func testKarteLoeschenAbbrechenBehaeltKarte() throws {
        start("tracker-schlaf-check.json")
        openDeleteQuestion()
        app.dismissQuestionBubble()
        XCTAssertTrue(waitUntilGone(app.staticTexts["Tracker löschen?"]), "Rueckfrage bleibt nach dem Abbruch")
        XCTAssertTrue(card().exists, "Karte muss nach Abbruch stehen bleiben")
        XCTAssertTrue(el("challengeTodaySection").exists)
    }

    /// Verhalten (AC-8): Challenge-Karten behalten ihr Menue: "Challenge beenden", kein "Löschen".
    func testChallengeKarteMenueBleibtUnveraendert() throws {
        let s = sample("challenge-abendrueckblick.json")
        launch(delivery: s.json)
        openTrackerTab()
        XCTAssertTrue(el("challengeCard_\(s.itemId)").waitForExistence(timeout: 20), "Challenge-Karte fehlt")
        let menu = el("challengeMenu_\(s.itemId)")
        XCTAssertTrue(menu.waitForExistence(timeout: 10), "Menue der Challenge-Karte fehlt")
        menu.tap()
        XCTAssertTrue(app.buttons["Challenge beenden"].firstMatch.waitForExistence(timeout: 10), "'Challenge beenden' fehlt")
        XCTAssertFalse(app.buttons["Löschen"].firstMatch.exists, "Challenge-Karte darf kein 'Löschen' haben")
    }

    /// Verhalten (AC-8): Nach Antwort und Loeschen der Karte steht der Schlaf-Check nicht mehr im Tagesblatt.
    func testGeloeschteKarteHatKeineAntwortImTagesblatt() throws {
        start("tracker-schlaf-check.json")
        tapScale(4)
        complete { self.inCard("challengeCompleteButton") }
        XCTAssertTrue(inCard("challengeDoneState").waitForExistence(timeout: 10), "Erledigt fehlt")

        let frame = openDeleteQuestion()
        app.questionButton("Löschen", excluding: frame)?.tap()
        XCTAssertTrue(waitUntilGone(card()), "Karte muss nach dem Loeschen weg sein")

        openCalendarToday()
        // Ohne Eintraege oeffnet der Kalender kein Tagesblatt (CalendarView: nur Tage mit Aktivitaet); offen oder nicht,
        // die Antwort darf nirgends mehr stehen.
        _ = app.staticTexts["Zusammenfassung"].firstMatch.waitForExistence(timeout: 5)
        XCTAssertFalse(habitValues("4 von 5").exists, "Antwort '4 von 5' darf nicht mehr im Tagesblatt stehen")
        XCTAssertFalse(app.staticTexts["Schlaf-Check"].exists, "Zeile Schlaf-Check darf nicht mehr im Tagesblatt stehen")
    }
}
