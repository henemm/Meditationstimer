//
//  ChallengeHeuteKarteUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #155 (= #63 Runde 63-4): Karte "Heute" im Tracker-Reiter (AC-12 bis AC-20).
//  Spec: DOCS/specs/features/feature-155-heute-karte.md
//  Aufruf: ./Scripts/run-uitests.sh ChallengeHeuteKarteUITests/<Methode>
//
//  Die Lieferung kommt ueber den DEBUG-Testeinstieg (`uitest-claude-apply`, `UITEST_CLAUDE_DELIVERY`).
//  Das Startdatum wird aus dem heutigen Datum berechnet. itemIds tragen je Lauf ein Suffix und werden im
//  tearDown per Ruecknahme geloest, weil der Rahmen in UserDefaults liegt. Tab-Knoepfe haben keine Kennung:
//  positionsbasiert (2 = Tracker).
//

import XCTest

final class ChallengeHeuteKarteUITests: XCTestCase {
    var app: XCUIApplication!
    private var itemIds: [String] = []
    private let note = "Vor allem beim Warten auf den Bus."
    private let dayQuestion = "Was hat dich heute ruhig gemacht?"
    private let answer = "Der Spaziergang ohne Kopfhörer."

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        for id in itemIds {
            if app.state != .notRunning { app.terminate() }
            launch(delivery: withdrawalJSON(itemId: id))
            _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
            app.terminate()
        }
        itemIds = []
        super.tearDown()
    }

    // MARK: - Lieferungen

    private struct Challenge {
        let id: String
        let title: String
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

    private func makeChallenge(_ tag: String) -> Challenge {
        let suffix = String(UUID().uuidString.prefix(6)).lowercased()
        let c = Challenge(id: "claude.uitest-heute-\(tag)-\(suffix)", title: "UITest Heute \(tag) \(suffix)")
        itemIds.append(c.id)
        return c
    }

    /// startOffset: Tage ab heute (0 = Start heute, -7 = Start vor 7 Tagen, 3 = Start in drei Tagen).
    private func deliveryJSON(_ c: Challenge, startOffset: Int = 0, days: Int = 7, question: String? = nil,
                              description: String? = nil, kinds: [Int: String] = [:], extra: [Challenge] = [], extraOffsets: [Int] = []) -> String {
        func item(_ ch: Challenge, _ offset: Int) -> [String: Any] {
            let impulses: [[String: Any]] = (1...days).map { n in
                var i: [String: Any] = ["text": "Impulstext \(n) \(ch.id.suffix(6))", "moment": n == 1 ? "day" : "evening"]
                if let question { i["question"] = question }
                if ch.id == c.id, let kind = kinds[n] {
                    i["kind"] = kind
                    if kind == "question" { i["text"] = dayQuestion; i.removeValue(forKey: "question") }
                }
                return i
            }
            var it: [String: Any] = ["kind": "challenge", "itemId": ch.id, "revision": 1, "title": ch.title,
                                     "symbol": "🌿", "startDate": dayString(offset: offset),
                                     "stages": [["days": days, "content": ["type": "impulses", "impulses": impulses]]]]
            if let description { it["description"] = description }
            return it
        }
        var items = [item(c, startOffset)]
        for (i, e) in extra.enumerated() { items.append(item(e, extraOffsets[i])) }
        return json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
                     "createdAt": "2026-12-01T10:15:00Z", "why": "UI-Test Challenge", "items": items])
    }

    private func withdrawalJSON(itemId: String) -> String {
        json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
              "createdAt": "2026-12-01T11:15:00Z", "why": "UI-Test Ruecknahme",
              "items": [["kind": "withdrawal", "itemId": itemId]]])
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

    private func openTrackerTab() {
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste fehlt")
        app.dismissHealthSheetIfAny()
        XCTAssertEqual(app.tabBars.buttons.count, 4, "Erwartet 4 Tabs")
        app.tabBars.buttons.element(boundBy: 2).tap()
    }

    private func start(_ delivery: String?) {
        launch(delivery: delivery)
        openTrackerTab()
    }

    private func el(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func card(_ c: Challenge) -> XCUIElement { el("challengeCard_\(c.id)") }

    private func inCard(_ c: Challenge, _ id: String) -> XCUIElement {
        card(c).descendants(matching: .any)[id].firstMatch
    }

    @discardableResult
    private func waitForCard(_ c: Challenge, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let card = card(c)
        XCTAssertTrue(card.waitForExistence(timeout: 20), "Karte \(c.title) fehlt", file: file, line: line)
        return card
    }

    private func openSheet(_ c: Challenge, via id: String = "challengeCompleteButton") {
        let button = inCard(c, id)
        XCTAssertTrue(button.waitForExistence(timeout: 10), "\(id) fehlt")
        button.tap()
        XCTAssertTrue(el("challengeSheetTitle").waitForExistence(timeout: 10), "Blatt oeffnet nicht")
    }

    private func typeNote(_ text: String) {
        let field = el("challengeSheetNote")
        XCTAssertTrue(field.waitForExistence(timeout: 10), "Notizfeld fehlt")
        field.tap()
        field.typeText(text)
    }

    private func confirmSheet() {
        let confirm = el("challengeSheetConfirm")
        XCTAssertTrue(confirm.waitForExistence(timeout: 10), "Bestaetigen fehlt")
        confirm.tap()
        XCTAssertTrue(waitForDisappearance(el("challengeSheetTitle"), timeout: 10), "Blatt schliesst nicht")
    }

    private func waitForDisappearance(_ element: XCUIElement, timeout: TimeInterval) -> Bool {
        let exp = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [exp], timeout: timeout) == .completed
    }

    // MARK: - AC-12

    /// Verhalten: Eine Challenge mit Start heute erscheint oben im Tracker-Reiter mit Tag 1 von 7, Impuls, Moment und Knopf.
    func testCardShowsDayImpulseAndMoment() throws {
        let c = makeChallenge("a12")
        start(deliveryJSON(c))
        let card = waitForCard(c)
        XCTAssertTrue(el("challengeTodaySection").waitForExistence(timeout: 10), "Ueberschrift Heute fehlt")
        XCTAssertEqual(el("challengeTodaySection").label, "Heute")
        XCTAssertTrue(card.staticTexts[c.title].exists || card.label.contains(c.title), "Titel fehlt in der Karte")
        XCTAssertEqual(inCard(c, "challengeDayLabel").label, "Tag 1 von 7")
        XCTAssertTrue(inCard(c, "challengeImpulseText").label.contains("Impulstext 1"))
        XCTAssertTrue(inCard(c, "challengeMoment").label.contains("Tagsüber"))
        let button = inCard(c, "challengeCompleteButton")
        XCTAssertTrue(button.exists)
        XCTAssertEqual(button.label, "Abschließen")

        // Karte steht ueber der Ueberschrift "Tracker" (Frames, nicht nur exists)
        let headings = app.staticTexts.matching(NSPredicate(format: "label == 'Tracker'")).allElementsBoundByIndex
            .filter { $0.exists && !$0.frame.isEmpty }
        let heading = try XCTUnwrap(headings.max(by: { $0.frame.minY < $1.frame.minY }), "Ueberschrift Tracker fehlt")
        XCTAssertLessThanOrEqual(card.frame.maxY, heading.frame.minY + 1, "Karte steht nicht ueber der Ueberschrift Tracker")
    }

    // MARK: - AC-13

    /// Verhalten: Abschliessen mit Notiz zeigt Erledigt samt Notiz; der Knopf ist weg; kein Eintrag in der Tracker-Liste.
    func testCompleteWithNoteShowsDoneAndNote() throws {
        let c = makeChallenge("a13")
        start(deliveryJSON(c))
        waitForCard(c)
        openSheet(c)
        typeNote(note)
        confirmSheet()

        XCTAssertTrue(inCard(c, "challengeDoneState").waitForExistence(timeout: 10), "Erledigt fehlt")
        XCTAssertTrue(inCard(c, "challengeDoneState").label.contains("Erledigt"))
        XCTAssertTrue(inCard(c, "challengeDoneNote").label.contains(note), "Notiz fehlt: \(inCard(c, "challengeDoneNote").label)")
        XCTAssertFalse(inCard(c, "challengeCompleteButton").exists, "Knopf muss weg sein")

        let total = app.staticTexts.matching(NSPredicate(format: "label == %@", c.title)).count
        let inside = card(c).staticTexts.matching(NSPredicate(format: "label == %@", c.title)).count
        XCTAssertLessThanOrEqual(total - inside, 0, "Challenge-Titel steht ausserhalb der Karte (Tracker-Liste)")
    }

    // MARK: - AC-14

    /// Verhalten: Die Nachfrage der Challenge steht als Ueberschrift im Blatt, das Notizfeld traegt "Notiz (freiwillig)".
    func testSheetShowsQuestionAsHeading() throws {
        let c = makeChallenge("a14q")
        start(deliveryJSON(c, question: "Was ist dir aufgefallen?"))
        waitForCard(c)
        openSheet(c)
        let q = el("challengeSheetQuestion")
        XCTAssertTrue(q.waitForExistence(timeout: 10), "Nachfrage fehlt")
        XCTAssertEqual(q.label, "Was ist dir aufgefallen?")
        let field = el("challengeSheetNote")
        XCTAssertTrue(field.exists)
        let shown = (field.placeholderValue ?? "") + "|" + field.label + "|" + ((field.value as? String) ?? "")
        XCTAssertTrue(shown.contains("Notiz (freiwillig)"), "Platzhalter fehlt: \(shown)")
    }

    /// Verhalten: Ohne Nachfrage gibt es keine Ueberschrift im Blatt.
    func testSheetWithoutQuestionHasNoHeading() throws {
        let c = makeChallenge("a14n")
        start(deliveryJSON(c))
        waitForCard(c)
        openSheet(c)
        XCTAssertFalse(el("challengeSheetQuestion").exists, "Ohne question darf es keine Ueberschrift geben")
    }

    /// Verhalten: Abschliessen mit leerem Notizfeld schliesst den Tag ab, ohne Notiz.
    func testCompleteWithEmptyNoteWorks() throws {
        let c = makeChallenge("a14e")
        start(deliveryJSON(c))
        waitForCard(c)
        openSheet(c)
        confirmSheet()
        XCTAssertTrue(inCard(c, "challengeDoneState").waitForExistence(timeout: 10), "Erledigt fehlt")
        XCTAssertFalse(inCard(c, "challengeDoneNote").exists, "Ohne Eingabe darf keine Notiz stehen")
        XCTAssertFalse(inCard(c, "challengeCompleteButton").exists)
    }

    // MARK: - AC-15

    /// Verhalten: Tipp auf Erledigt oeffnet das Blatt mit der Notiz; nach Aendern zeigt die Karte die neue Notiz.
    func testTapDoneChangesNote() throws {
        let c = makeChallenge("a15")
        start(deliveryJSON(c))
        waitForCard(c)
        openSheet(c)
        typeNote(note)
        confirmSheet()
        XCTAssertTrue(inCard(c, "challengeDoneState").waitForExistence(timeout: 10))

        openSheet(c, via: "challengeDoneState")
        let field = el("challengeSheetNote")
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        let old = (field.value as? String) ?? ""
        XCTAssertTrue(old.contains(note), "Bisherige Notiz fehlt im Blatt: \(old)")
        field.tap()
        field.typeText(" Neu.")
        confirmSheet()

        let shown = inCard(c, "challengeDoneNote")
        XCTAssertTrue(shown.waitForExistence(timeout: 10))
        XCTAssertTrue(shown.label.contains("Neu."), "Neue Notiz fehlt: \(shown.label)")
        XCTAssertEqual(card(c).descendants(matching: .any).matching(identifier: "challengeDoneState").count, 1,
                       "Es darf nur einen Erledigt-Zustand geben")
    }

    // MARK: - AC-16

    /// Verhalten: Abbrechen schreibt nichts, die Karte bleibt offen.
    func testCancelSheetWritesNothing() throws {
        let c = makeChallenge("a16")
        start(deliveryJSON(c))
        waitForCard(c)
        openSheet(c)
        typeNote("wird verworfen")
        let cancel = el("challengeSheetCancel")
        XCTAssertTrue(cancel.waitForExistence(timeout: 10), "Abbrechen fehlt")
        cancel.tap()
        XCTAssertTrue(waitForDisappearance(el("challengeSheetTitle"), timeout: 10), "Blatt schliesst nicht")
        XCTAssertTrue(inCard(c, "challengeCompleteButton").waitForExistence(timeout: 10), "Knopf muss bleiben")
        XCTAssertFalse(inCard(c, "challengeDoneState").exists, "Es darf nichts erledigt sein")
    }

    // MARK: - AC-17

    /// Verhalten: Start in drei Tagen zeigt "N Tage", Startdatum und Beschreibung, aber keinen Knopf und keinen Impuls.
    func testFutureStartShowsStartsOnWithoutButton() throws {
        let c = makeChallenge("a17")
        start(deliveryJSON(c, startOffset: 3, description: "Eine ruhige Woche."))
        waitForCard(c)
        XCTAssertEqual(inCard(c, "challengeDayLabel").label, "7 Tage")

        let startDay = Calendar.current.date(byAdding: .day, value: 3, to: Calendar.current.startOfDay(for: Date()))!
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        f.dateFormat = "EEEE, d. MMMM"
        XCTAssertEqual(inCard(c, "challengeStartsOn").label, "Startet am \(f.string(from: startDay)).")
        XCTAssertEqual(inCard(c, "challengeDescription").label, "Eine ruhige Woche.")
        XCTAssertFalse(inCard(c, "challengeCompleteButton").exists)
        XCTAssertFalse(inCard(c, "challengeImpulseText").exists)
    }

    // MARK: - AC-18

    /// Verhalten: Ohne Challenge gibt es weder "Heute" noch eine Karte; die Ueberschrift Tracker bleibt.
    func testNoChallengeShowsNoTodaySection() throws {
        start(nil)
        XCTAssertTrue(app.staticTexts["Tracker"].firstMatch.waitForExistence(timeout: 20), "Ueberschrift Tracker fehlt")
        XCTAssertFalse(el("challengeTodaySection").exists, "Ohne Challenge keine Ueberschrift Heute")
        let cards = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'challengeCard_'"))
        XCTAssertEqual(cards.count, 0, "Ohne Challenge keine Karte")
    }

    // MARK: - AC-19

    /// Verhalten: Einen Tag nach dem letzten Tag steht der ruhige Abschluss, ohne Knopf und ohne "Tag X von N".
    func testQuietClosingOneDayAfterLastDay() throws {
        let c = makeChallenge("a19c")
        start(deliveryJSON(c, startOffset: -7))
        waitForCard(c)
        XCTAssertEqual(inCard(c, "challengeClosingText").label,
                       "Die 7 Tage sind vorbei. Deine Notizen findest du an den einzelnen Tagen im Kalender.")
        XCTAssertFalse(inCard(c, "challengeCompleteButton").exists)
        XCTAssertFalse(inCard(c, "challengeDayLabel").exists)
    }

    /// Verhalten: Zwei Tage nach dem Ende gibt es weder Karte noch Ueberschrift "Heute".
    func testNoCardTwoDaysAfterEnd() throws {
        let c = makeChallenge("a19h")
        start(deliveryJSON(c, startOffset: -8))
        XCTAssertTrue(app.staticTexts["Tracker"].firstMatch.waitForExistence(timeout: 20), "Tracker-Reiter nicht offen")
        XCTAssertFalse(card(c).exists, "Karte darf nicht mehr stehen")
        XCTAssertFalse(el("challengeTodaySection").exists, "Ueberschrift Heute darf nicht stehen")
    }

    // MARK: - AC-20

    /// Verhalten: Zwei laufende Challenges stehen untereinander unter einer Ueberschrift; Abschliessen der einen laesst die andere offen.
    func testTwoRunningChallengesStackedIndependent() throws {
        let a = makeChallenge("a20a")
        let b = makeChallenge("a20b")
        start(deliveryJSON(a, extra: [b], extraOffsets: [0]))
        let cardA = waitForCard(a)
        let cardB = waitForCard(b)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "challengeTodaySection").count, 1,
                       "Genau eine Ueberschrift Heute")
        XCTAssertLessThanOrEqual(cardA.frame.maxY, cardB.frame.minY + 1, "Karten stehen nicht untereinander")

        openSheet(a)
        confirmSheet()
        XCTAssertTrue(inCard(a, "challengeDoneState").waitForExistence(timeout: 10), "A nicht erledigt")
        XCTAssertTrue(inCard(b, "challengeCompleteButton").exists, "B muss offen bleiben")
        XCTAssertFalse(inCard(b, "challengeDoneState").exists)
    }

    // MARK: - #170 Frage-Tag auf der Karte

    private func assertQuestionCard(_ c: Challenge, dayText: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(inCard(c, "challengeDayLabel").label, dayText, file: file, line: line)
        let q = inCard(c, "challengeQuestionText")
        XCTAssertTrue(q.waitForExistence(timeout: 10), "Fragetext fehlt", file: file, line: line)
        XCTAssertTrue(q.label.contains(dayQuestion), "Fragetext falsch: \(q.label)", file: file, line: line)
        XCTAssertFalse(inCard(c, "challengeImpulseText").exists, "Impulstext darf an Frage-Tagen fehlen", file: file, line: line)
        let field = inCard(c, "challengeInlineNote")
        let button = inCard(c, "challengeCompleteButton")
        XCTAssertTrue(field.exists, "Notizfeld fehlt", file: file, line: line)
        XCTAssertTrue(button.exists, "Abschliessen fehlt", file: file, line: line)
        XCTAssertEqual(button.label, "Abschließen", file: file, line: line)
        let moment = inCard(c, "challengeMoment")
        XCTAssertLessThanOrEqual(moment.frame.maxY, q.frame.minY + 1, "Moment steht nicht ueber der Frage", file: file, line: line)
        XCTAssertLessThanOrEqual(q.frame.maxY, field.frame.minY + 1, "Frage steht nicht ueber dem Notizfeld", file: file, line: line)
        XCTAssertLessThanOrEqual(field.frame.maxY, button.frame.minY + 1, "Notizfeld steht nicht ueber dem Knopf", file: file, line: line)
    }

    private func typeInlineAndComplete(_ c: Challenge, text: String?) {
        let field = inCard(c, "challengeInlineNote")
        XCTAssertTrue(field.waitForExistence(timeout: 10), "Notizfeld fehlt")
        if let text {
            field.tap()
            field.typeText(text)
        }
        let button = inCard(c, "challengeCompleteButton")
        XCTAssertTrue(button.exists, "Abschliessen fehlt")
        if !button.isHittable { app.swipeUp() }
        button.tap()
    }

    /// Verhalten (AC-5): Frage-Tag zeigt "Frage · Tag 1 von 7", die Frage, Notizfeld und Abschliessen in dieser Reihenfolge.
    func testQuestionDayShowsHeaderQuestionNoteField() throws {
        let c = makeChallenge("q5")
        start(deliveryJSON(c, kinds: [1: "question"]))
        waitForCard(c)
        assertQuestionCard(c, dayText: "Frage · Tag 1 von 7")
    }

    /// Verhalten (AC-6): Antwort ins Feld tippen und Abschliessen zeigt Erledigt samt Antwort, ohne Blatt; Frage bleibt.
    func testQuestionDayCompleteWithNoteShowsDoneAndNoteWithoutSheet() throws {
        let c = makeChallenge("q6")
        start(deliveryJSON(c, kinds: [1: "question"]))
        waitForCard(c)
        typeInlineAndComplete(c, text: answer)

        XCTAssertTrue(inCard(c, "challengeDoneState").waitForExistence(timeout: 10), "Erledigt fehlt")
        XCTAssertTrue(inCard(c, "challengeDoneState").label.contains("Erledigt"))
        XCTAssertFalse(el("challengeSheetTitle").exists, "Es darf kein Blatt erscheinen")
        XCTAssertEqual(inCard(c, "challengeDoneNote").label, "„\(answer)“", "Antwort in Anfuehrungszeichen erwartet")
        XCTAssertTrue(inCard(c, "challengeQuestionText").exists, "Frage muss sichtbar bleiben")
        XCTAssertFalse(inCard(c, "challengeInlineNote").exists, "Notizfeld muss weg sein")
        XCTAssertFalse(inCard(c, "challengeCompleteButton").exists, "Knopf muss weg sein")
    }

    /// Verhalten (AC-7): Abschliessen ohne Text zeigt nur Erledigt, keine Antwort.
    func testQuestionDayCompleteWithEmptyNoteShowsDoneOnly() throws {
        let c = makeChallenge("q7")
        start(deliveryJSON(c, kinds: [1: "question"]))
        waitForCard(c)
        typeInlineAndComplete(c, text: nil)

        XCTAssertTrue(inCard(c, "challengeDoneState").waitForExistence(timeout: 10), "Erledigt fehlt")
        XCTAssertFalse(inCard(c, "challengeDoneNote").exists, "Ohne Eingabe keine Antwort")
        XCTAssertFalse(el("challengeSheetTitle").exists)
        XCTAssertTrue(inCard(c, "challengeQuestionText").exists)
    }

    /// Verhalten (AC-9): Impuls-Tage (ohne kind und mit kind impulse) bleiben unveraendert und oeffnen das Blatt.
    func testImpulseDayKeepsHeaderAndSheetFlow() throws {
        let plain = makeChallenge("q9a")
        let explicit = makeChallenge("q9b")
        start(deliveryJSON(explicit, kinds: [1: "impulse"], extra: [plain], extraOffsets: [0]))
        waitForCard(explicit)
        waitForCard(plain)
        for c in [plain, explicit] {
            XCTAssertEqual(inCard(c, "challengeDayLabel").label, "Tag 1 von 7")
            XCTAssertTrue(inCard(c, "challengeImpulseText").label.contains("Impulstext 1"))
            XCTAssertFalse(inCard(c, "challengeQuestionText").exists)
            XCTAssertFalse(inCard(c, "challengeInlineNote").exists)
        }
        openSheet(explicit)
        XCTAssertTrue(el("challengeSheetTitle").exists)
    }

    /// Verhalten (AC-10): In einer gemischten Challenge ist nur der markierte Tag eine Frage (heute Tag 2).
    func testQuestionOnlyOnMarkedDayInMixedChallenge() throws {
        let c = makeChallenge("q10")
        start(deliveryJSON(c, startOffset: -1, kinds: [1: "impulse", 2: "question"]))
        waitForCard(c)
        assertQuestionCard(c, dayText: "Frage · Tag 2 von 7")
    }

    // MARK: - #170 Tagesblatt im Kalender

    private func dayCellID(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = Calendar.current.timeZone
        f.dateFormat = "yyyy-MM-dd"
        return "calendar.day.\(f.string(from: date))"
    }

    private func openCalendarToday() {
        XCTAssertEqual(app.tabBars.buttons.count, 4, "Erwartet 4 Tabs")
        app.tabBars.buttons.element(boundBy: 3).tap()
        app.dismissHealthSheetIfAny()
        let cell = el(dayCellID(Date()))
        XCTAssertTrue(cell.waitForExistence(timeout: 15), "Tageszelle fehlt")
        cell.tap()
    }

    private func firstElement(prefix: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
    }

    /// Verhalten (AC-11): Im Tagesblatt steht an einem Frage-Tag die Frage ueber der Antwort in Anfuehrungszeichen.
    func testDayDetailShowsQuestionAboveAnswerOnQuestionDay() throws {
        let c = makeChallenge("q11")
        start(deliveryJSON(c, kinds: [1: "question"]))
        waitForCard(c)
        typeInlineAndComplete(c, text: "Notiz")
        XCTAssertTrue(inCard(c, "challengeDoneState").waitForExistence(timeout: 10), "Erledigt fehlt")

        openCalendarToday()
        let question = firstElement(prefix: "dayDetail.habitQuestion.")
        XCTAssertTrue(question.waitForExistence(timeout: 10), "Frage fehlt im Tagesblatt")
        XCTAssertEqual(question.label, dayQuestion)
        let uuid = question.identifier.replacingOccurrences(of: "dayDetail.habitQuestion.", with: "")
        let note = el("dayDetail.habitNote.\(uuid)")
        let value = el("dayDetail.habitValue.\(uuid)")
        XCTAssertTrue(el("dayDetail.habitRow.\(uuid)").exists, "Zeile fehlt")
        XCTAssertTrue(note.waitForExistence(timeout: 5), "Antwort fehlt")
        XCTAssertEqual(note.label, "„Notiz“")
        XCTAssertEqual(value.label, "✓")
        XCTAssertLessThanOrEqual(value.frame.maxY, question.frame.minY + 1, "Haken steht nicht ueber der Frage")
        XCTAssertLessThan(question.frame.minY, note.frame.minY, "Frage steht nicht ueber der Antwort")
    }

    /// Verhalten (AC-11): An einem Impuls-Tag zeigt das Tagesblatt keine Frage, die Notiz steht ohne Anfuehrungszeichen.
    func testDayDetailImpulseDayUnchanged() throws {
        let c = makeChallenge("q11i")
        start(deliveryJSON(c))
        waitForCard(c)
        openSheet(c)
        typeNote("Notiz")
        confirmSheet()
        XCTAssertTrue(inCard(c, "challengeDoneState").waitForExistence(timeout: 10), "Erledigt fehlt")

        openCalendarToday()
        let note = firstElement(prefix: "dayDetail.habitNote.")
        XCTAssertTrue(note.waitForExistence(timeout: 10), "Notiz fehlt im Tagesblatt")
        XCTAssertEqual(note.label, "Notiz", "Notiz ohne Anfuehrungszeichen erwartet")
        XCTAssertFalse(firstElement(prefix: "dayDetail.habitQuestion.").exists, "Impuls-Tag zeigt keine Frage")
    }
}
