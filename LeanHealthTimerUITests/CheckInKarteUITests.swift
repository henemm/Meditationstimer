//
//  CheckInKarteUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #173 (Epic #160 G13): Check-in als Tageskarte im Abschnitt "Heute" (AC-10 bis AC-16).
//  Spec: DOCS/specs/features/feature-173-checkin.md
//  Aufruf: ./Scripts/run-uitests.sh CheckInKarteUITests/<Methode>
//
//  Der Check-in entsteht ueber den echten Weg: Tracker-Reiter -> "Tracker hinzufuegen" -> Vorlage "Check-in".
//  Kein Seeding. Tab-Knoepfe haben keine Kennung: positionsbasiert (2 = Tracker, 3 = Kalender).
//  Nur testCheckInAndChallengeQuestionCardsCoexist nutzt zusaetzlich die Challenge-Einspeisung
//  (`uitest-claude-apply`) und nimmt sie im tearDown zurueck.
//

import XCTest

final class CheckInKarteUITests: XCTestCase {
    var app: XCUIApplication!
    private var challengeIds: [String] = []
    private let defaultQuestion = "Wie geht es dir heute?"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        for id in challengeIds {
            if app.state != .notRunning { app.terminate() }
            launch(delivery: withdrawalJSON(itemId: id))
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
        }
        challengeIds = []
        super.tearDown()
    }

    // MARK: - Start und Navigation

    private func launch(delivery: String?) {
        app.launchArguments = ["enable-testing", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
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

    private func el(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    /// Legt ueber die Vorlage einen Check-in an (echter Weg).
    private func addCheckInFromPreset() {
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

        let preset = el("addTrackerPreset_Check-in")
        swipes = 0
        while !preset.exists && swipes < 4 {
            app.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(preset.waitForExistence(timeout: 5), "Vorlage Check-in fehlt")
        preset.tap()
    }

    /// Start mit frischem Speicher und einem angelegten Check-in; wartet auf die Karte.
    @discardableResult
    private func startWithCheckIn() -> XCUIElement {
        launch(delivery: nil)
        openTrackerTab()
        addCheckInFromPreset()
        return waitForCheckInCard()
    }

    private func checkInCards() -> XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'challengeCard_checkin-'"))
    }

    @discardableResult
    private func waitForCheckInCard() -> XCUIElement {
        let card = checkInCards().firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 20), "Check-in-Karte fehlt")
        return card
    }

    private func inCard(_ id: String) -> XCUIElement {
        checkInCards().firstMatch.descendants(matching: .any)[id].firstMatch
    }

    private func scale(_ n: Int) -> XCUIElement { inCard("checkinScale_\(n)") }

    private func tapScale(_ n: Int) {
        let b = scale(n)
        XCTAssertTrue(b.waitForExistence(timeout: 10), "checkinScale_\(n) fehlt")
        b.tap()
    }

    private func typeNote(_ text: String) {
        let field = inCard("challengeInlineNote")
        XCTAssertTrue(field.waitForExistence(timeout: 10), "Notizfeld fehlt")
        field.tap()
        field.typeText(text)
    }

    private func complete() {
        let button = inCard("challengeCompleteButton")
        XCTAssertTrue(button.waitForExistence(timeout: 10), "Abschliessen fehlt")
        if !button.isHittable { app.swipeUp() }
        button.tap()
    }

    private func waitForDisappearance(_ element: XCUIElement, timeout: TimeInterval) -> Bool {
        let exp = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [exp], timeout: timeout) == .completed
    }

    private func isSelected(_ element: XCUIElement) -> Bool { element.isSelected }

    // MARK: - AC-10

    /// Verhalten: Nach dem Anlegen ueber die Vorlage steht oben in "Heute" die Check-in-Karte mit Frage, Zahlen 1-5,
    /// Notizfeld und Abschliessen, in dieser Reihenfolge; die Frage steht nur einmal im Reiter.
    func testPresetCreatesCheckInCardAboveList() throws {
        let card = startWithCheckIn()
        XCTAssertTrue(el("challengeTodaySection").waitForExistence(timeout: 10), "Ueberschrift Heute fehlt")

        let day = inCard("challengeDayLabel")
        XCTAssertTrue(day.exists, "Kopfzeile ohne täglich")
        XCTAssertEqual(day.label, "täglich")
        let question = inCard("challengeQuestionText")
        XCTAssertTrue(question.exists, "Frage fehlt")
        XCTAssertEqual(question.label, defaultQuestion)
        for n in 1...5 { XCTAssertTrue(scale(n).exists, "checkinScale_\(n) fehlt") }
        let note = inCard("challengeInlineNote")
        let button = inCard("challengeCompleteButton")
        XCTAssertTrue(note.exists, "Notizfeld fehlt")
        XCTAssertTrue(button.exists, "Abschliessen fehlt")
        XCTAssertEqual(button.label, "Abschließen")
        XCTAssertTrue(inCard("checkinMenu").exists, "••• fehlt")

        XCTAssertLessThan(question.frame.maxY, scale(1).frame.minY + 1, "Frage steht nicht ueber der Zahlenreihe")
        XCTAssertLessThan(scale(1).frame.maxY, note.frame.minY + 1, "Zahlenreihe steht nicht ueber dem Notizfeld")
        XCTAssertLessThan(note.frame.maxY, button.frame.minY + 1, "Notizfeld steht nicht ueber Abschliessen")

        let count = app.staticTexts.matching(NSPredicate(format: "label == %@", defaultQuestion)).count
        XCTAssertEqual(count, 1, "Die Frage darf nur einmal im Reiter stehen (nicht zusaetzlich in der Liste)")
        XCTAssertTrue(card.exists)
    }

    // MARK: - AC-11

    /// Verhalten: Ohne gewaehlte Zahl ist Abschliessen aus; Tippen auf 4 waehlt nur die 4 aus und schaltet den Knopf frei.
    func testCompleteDisabledWithoutScale() throws {
        startWithCheckIn()
        let button = inCard("challengeCompleteButton")
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        XCTAssertFalse(button.isEnabled, "Ohne Zahl muss Abschliessen deaktiviert sein")

        tapScale(4)
        XCTAssertTrue(isSelected(scale(4)), "4 muss ausgewählt sein")
        for n in [1, 2, 3, 5] { XCTAssertFalse(isSelected(scale(n)), "\(n) darf nicht ausgewählt sein") }
        XCTAssertTrue(button.isEnabled, "Mit Zahl muss Abschliessen aktiv sein")
        XCTAssertFalse(inCard("challengeDoneState").exists, "Tippen auf eine Zahl speichert nicht")
    }

    /// Verhalten: 4 waehlen, Notiz schreiben, Abschliessen: Karte zeigt "✓ 4 von 5" und die Notiz; Eingabe ist weg, kein Blatt.
    func testAnswerWithScaleAndNoteShowsDoneState() throws {
        startWithCheckIn()
        tapScale(4)
        typeNote("Der Kopf war klar.")
        complete()

        let done = inCard("challengeDoneState")
        XCTAssertTrue(done.waitForExistence(timeout: 10), "Erledigt fehlt")
        XCTAssertEqual(done.label, "✓ 4 von 5")
        let doneNote = inCard("challengeDoneNote")
        XCTAssertTrue(doneNote.waitForExistence(timeout: 5), "Notiz fehlt")
        XCTAssertEqual(doneNote.label, "„Der Kopf war klar.“")
        XCTAssertFalse(scale(4).exists, "Zahlenreihe muss weg sein")
        XCTAssertFalse(inCard("challengeInlineNote").exists, "Notizfeld muss weg sein")
        XCTAssertFalse(inCard("challengeCompleteButton").exists, "Abschliessen muss weg sein")
        XCTAssertFalse(app.sheets.firstMatch.exists, "Es darf kein Blatt erscheinen")
        XCTAssertEqual(inCard("challengeQuestionText").label, defaultQuestion, "Frage bleibt")
    }

    // MARK: - AC-12

    /// Verhalten: Antwort ohne Notiz zeigt nur "✓ 4 von 5", keine Notizzeile.
    func testAnswerWithoutNoteShowsDoneOnly() throws {
        startWithCheckIn()
        tapScale(4)
        complete()

        let done = inCard("challengeDoneState")
        XCTAssertTrue(done.waitForExistence(timeout: 10), "Erledigt fehlt")
        XCTAssertEqual(done.label, "✓ 4 von 5")
        XCTAssertFalse(inCard("challengeDoneNote").exists, "Ohne Eingabe darf keine Notiz stehen")
    }

    /// Verhalten: Tippen auf "✓ 4 von 5" oeffnet die Eingabe mit vorgewaehlter 4; 2 + Abschliessen ersetzt die Antwort.
    func testReanswerReplacesAnswerOnCard() throws {
        startWithCheckIn()
        tapScale(4)
        complete()
        let done = inCard("challengeDoneState")
        XCTAssertTrue(done.waitForExistence(timeout: 10), "Erledigt fehlt")

        done.tap()
        XCTAssertTrue(scale(4).waitForExistence(timeout: 10), "Zahlenreihe muss wieder da sein")
        XCTAssertTrue(isSelected(scale(4)), "Bisherige Zahl 4 muss vorgewählt sein")
        XCTAssertTrue(inCard("challengeInlineNote").exists, "Notizfeld muss da sein")

        tapScale(2)
        complete()
        let again = inCard("challengeDoneState")
        XCTAssertTrue(again.waitForExistence(timeout: 10), "Erledigt fehlt nach erneuter Antwort")
        XCTAssertEqual(again.label, "✓ 2 von 5")
        XCTAssertEqual(checkInCards().count, 1)
    }

    // MARK: - AC-13

    private func openEditorViaMenu() {
        let menu = inCard("checkinMenu")
        XCTAssertTrue(menu.waitForExistence(timeout: 10), "••• fehlt")
        menu.tap()
        XCTAssertTrue(el("trackerEditor.nameField").waitForExistence(timeout: 10), "Bearbeiten-Blatt öffnet nicht")
    }

    private func closeEditor() {
        let done = app.buttons.matching(NSPredicate(format: "label == 'Fertig' OR label == 'Done'")).firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 10), "Fertig fehlt im Bearbeiten-Blatt")
        done.tap()
        XCTAssertTrue(waitForDisappearance(el("trackerEditor.nameField"), timeout: 10), "Blatt schliesst nicht")
    }

    /// Verhalten: ••• oeffnet das Bearbeiten-Blatt mit Fragefeld; Stufen, Joker und "Im Kalender anzeigen" fehlen.
    func testMenuOpensEditorWithQuestionFieldAndNoLevels() throws {
        startWithCheckIn()
        openEditorViaMenu()

        XCTAssertTrue(app.staticTexts["Frage"].firstMatch.exists || app.navigationBars.staticTexts["Frage"].exists
                      || el("trackerEditor.nameField").label.contains("Frage")
                      || (el("trackerEditor.nameField").placeholderValue ?? "").contains("Frage"),
                      "Titel/Platzhalter Frage fehlt")
        let levels = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Stufen' OR label CONTAINS[c] 'Levels'"))
        XCTAssertEqual(levels.count, 0, "Stufen-Bereich darf nicht erscheinen")
        let joker = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Joker'"))
        XCTAssertEqual(joker.count, 0, "Joker-Bereich darf nicht erscheinen")
        XCTAssertFalse(el("showInCalendarToggle").exists, "Im Kalender anzeigen darf fehlen")
    }

    /// Verhalten: Nach Aendern der Frage und Schliessen zeigt die Karte die neue Frage, die Zahlen 1-5 bleiben.
    func testEditedQuestionAppearsOnCard() throws {
        startWithCheckIn()
        openEditorViaMenu()

        let field = el("trackerEditor.nameField")
        field.tap()
        let old = (field.value as? String) ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: max(old.count, defaultQuestion.count) + 2))
        field.typeText("Wie erholt bist du aufgewacht?")
        closeEditor()

        let question = inCard("challengeQuestionText")
        XCTAssertTrue(question.waitForExistence(timeout: 10), "Frage fehlt")
        XCTAssertEqual(question.label, "Wie erholt bist du aufgewacht?")
        for n in 1...5 { XCTAssertTrue(scale(n).exists, "checkinScale_\(n) fehlt nach dem Bearbeiten") }
    }

    // MARK: - AC-14

    /// Verhalten: Bearbeiten-Blatt oeffnen und schliessen laesst die Antwort heil: Karte "✓ 4 von 5", Tagesblatt "4 von 5".
    func testEditorRoundTripKeepsAnswerAndLevels() throws {
        startWithCheckIn()
        tapScale(4)
        complete()
        XCTAssertTrue(inCard("challengeDoneState").waitForExistence(timeout: 10), "Erledigt fehlt")

        openEditorViaMenu()
        closeEditor()

        XCTAssertEqual(inCard("challengeDoneState").label, "✓ 4 von 5", "Antwort nach dem Bearbeiten verändert")
        openCalendarToday()
        let value = firstElement(prefix: "dayDetail.habitValue.")
        XCTAssertTrue(value.waitForExistence(timeout: 10), "Wert im Tagesblatt fehlt")
        XCTAssertEqual(value.label, "4 von 5")
    }

    // MARK: - AC-15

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

    private func firstElement(prefix: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
    }

    /// Verhalten: Im Kalender-Tagesblatt steht der Check-in mit Frage, "4 von 5" und der Notiz in Anfuehrungszeichen.
    func testDayDetailShowsNOfFiveAndNote() throws {
        startWithCheckIn()
        tapScale(4)
        typeNote("Lange geschlafen.")
        complete()
        XCTAssertTrue(inCard("challengeDoneState").waitForExistence(timeout: 10), "Erledigt fehlt")

        openCalendarToday()
        let row = firstElement(prefix: "dayDetail.habitRow.")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Zeile fehlt im Tagesblatt")
        let uuid = row.identifier.replacingOccurrences(of: "dayDetail.habitRow.", with: "")
        XCTAssertTrue(row.label.contains(defaultQuestion) || el("dayDetail.habitRow.\(uuid)").label.contains(defaultQuestion)
                      || app.staticTexts[defaultQuestion].exists, "Frage als Name fehlt")
        XCTAssertEqual(el("dayDetail.habitValue.\(uuid)").label, "4 von 5")
        let note = el("dayDetail.habitNote.\(uuid)")
        XCTAssertTrue(note.waitForExistence(timeout: 5), "Notiz fehlt")
        XCTAssertEqual(note.label, "„Lange geschlafen.“")
    }

    // MARK: - AC-16

    private func json(_ object: [String: Any]) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: object), as: UTF8.self)
    }

    private func dayString() -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    private func withdrawalJSON(itemId: String) -> String {
        json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-12-01T11:15:00Z", "why": "UI-Test Ruecknahme",
              "items": [["kind": "withdrawal", "itemId": itemId]]])
    }

    private func questionChallengeJSON(id: String, title: String) -> String {
        let impulses: [[String: Any]] = (1...7).map { n in
            var i: [String: Any] = ["text": "Impulstext \(n)", "moment": n == 1 ? "day" : "evening"]
            if n == 1 { i["kind"] = "question"; i["text"] = "Was hat dich heute ruhig gemacht?" }
            return i
        }
        let item: [String: Any] = ["kind": "challenge", "itemId": id, "revision": 1, "title": title, "symbol": "🌿",
                                   "startDate": dayString(),
                                   "stages": [["days": 7, "content": ["type": "impulses", "impulses": impulses]]]]
        return json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
                     "createdAt": "2026-12-01T10:15:00Z", "why": "UI-Test Challenge", "items": [item]])
    }

    /// Verhalten: Challenge-Frage-Karte und Check-in-Karte stehen untereinander (Challenge zuerst) unter einer
    /// Ueberschrift "Heute"; ihre Notizfelder und Antworten beeinflussen sich nicht.
    func testCheckInAndChallengeQuestionCardsCoexist() throws {
        let suffix = String(UUID().uuidString.prefix(6)).lowercased()
        let id = "claude.uitest-checkin-\(suffix)"
        challengeIds.append(id)
        launch(delivery: questionChallengeJSON(id: id, title: "UITest Check-in \(suffix)"))
        openTrackerTab()
        let challengeCard = el("challengeCard_\(id)")
        XCTAssertTrue(challengeCard.waitForExistence(timeout: 20), "Challenge-Karte fehlt")
        addCheckInFromPreset()
        let checkInCard = waitForCheckInCard()

        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "challengeTodaySection").count, 1,
                       "Heute darf nur einmal stehen")
        XCTAssertLessThanOrEqual(challengeCard.frame.maxY, checkInCard.frame.minY + 1,
                                 "Challenge-Karte muss ueber der Check-in-Karte stehen")

        // Notizfeld der Challenge-Karte beschreiben; Check-in-Feld bleibt unberuehrt
        let challengeField = challengeCard.descendants(matching: .any)["challengeInlineNote"].firstMatch
        XCTAssertTrue(challengeField.waitForExistence(timeout: 10), "Notizfeld der Challenge fehlt")
        challengeField.tap()
        challengeField.typeText("Nur Challenge")
        let checkInValue = (inCard("challengeInlineNote").value as? String) ?? ""
        XCTAssertFalse(checkInValue.contains("Nur Challenge"), "Check-in-Notizfeld darf den Text nicht übernehmen")

        // Check-in beantworten; Challenge-Karte bleibt offen
        tapScale(5)
        complete()
        XCTAssertTrue(inCard("challengeDoneState").waitForExistence(timeout: 10), "Check-in nicht erledigt")
        XCTAssertEqual(inCard("challengeDoneState").label, "✓ 5 von 5")
        XCTAssertFalse(challengeCard.descendants(matching: .any)["challengeDoneState"].firstMatch.exists,
                       "Challenge darf durch den Check-in nicht erledigt sein")
        XCTAssertTrue(challengeCard.descendants(matching: .any)["challengeCompleteButton"].firstMatch.exists,
                      "Challenge-Karte muss offen bleiben")
    }
}
