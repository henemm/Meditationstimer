//
//  ChallengeHeuteKarteUITests.swift
//  LeanHealthTimerUITests
//
//  #155 (= #63 Runde 63-4): Karte "Heute" im Tracker-Reiter (AC-12 bis AC-20), #170 Frage-Tag.
//  Spec: DOCS/specs/features/feature-155-heute-karte.md
//  TDD RED #233 (zweite rote Phase, AC-G-39, AC-G-46): auf die Kette umgehaengt.
//  Aufruf: ./Scripts/run-uitests.sh ChallengeHeuteKarteUITests/<Methode>
//
//  Jede Lieferung kommt ueber `ChainDelivery` aus einem Paar unter Contracts/deliveries/vertrag/:
//  `s3-handy-beim-essen-weg` (eine Stufe, 7 Impulse, tagsueber; Variante `nachfrage`), `zusatz-s6-abendrueckblick`
//  (14 Frage-Tage, abends; Variante `kind-impulse`: Tag 1 Impuls, danach Fragen) und `s7-dehnen-einfuehren` (zweite
//  laufende Challenge). Start in Geraetezeit (`startDaysAgo`). Gefunden wird nur ueber Kennungen, ihre Werte und
//  gelieferte bzw. im Test eingegebene Daten, nie ueber Text der App; keine Sprache erzwungen.
//

import XCTest

final class ChallengeHeuteKarteUITests: KetteUITestCase {

    private let handy = "s3-handy-beim-essen-weg.json"
    private let abend = "zusatz-s6-abendrueckblick.json"
    private let dehnen = "s7-dehnen-einfuehren.json"

    // Eingaben des Tests: je ein Wort mit Ziffern, damit keine Tastaturkorrektur sie veraendert.
    private let typedNote = "N7x41"
    private let typedMore = "Z9k2"
    private let typedAnswer = "A3q58"

    private let titleId = "challengeTitle"
    private let impulseId = "challengeImpulseText"
    private let questionId = "challengeQuestionText"
    private let momentId = "challengeMoment"
    private let inlineNoteId = "challengeInlineNote"
    private let doneNoteId = "challengeDoneNote"
    private let todaySectionId = "challengeTodaySection"

    // MARK: - Lieferung lesen

    /// Impulse der ersten Stufe (`stages[0].content.impulses`).
    private func impulses(_ d: ChainDelivery.Item) -> [[String: Any]] {
        let first = (itemDict(d)["stages"] as? [[String: Any]])?.first
        return (first?["content"] as? [String: Any])?["impulses"] as? [[String: Any]] ?? []
    }

    /// Text des Impulses bzw. der Frage von Tag `day` (1 = erster Tag).
    private func dayText(_ d: ChainDelivery.Item, day: Int) throws -> String {
        let list = impulses(d)
        XCTAssertTrue(list.indices.contains(day - 1), "Lieferung \(d.itemId) traegt keinen Eintrag fuer Tag \(day)")
        return try XCTUnwrap(list.indices.contains(day - 1) ? list[day - 1]["text"] as? String : nil, "Tag \(day) ohne Text")
    }

    /// Tage der ersten Stufe (`stages[0].days`).
    private func totalDays(_ d: ChainDelivery.Item) -> Int {
        (itemDict(d)["stages"] as? [[String: Any]])?.first?["days"] as? Int ?? 0
    }

    // MARK: - Wege

    /// Liefert erst `first`, dann ohne Zuruecksetzen `second`, und oeffnet den Tracker-Reiter.
    private func startBoth(_ first: ChainDelivery.Item, _ second: ChainDelivery.Item) {
        start(first)
        waitForCard(first)
        app.terminate()
        launch(delivery: second, seed: nil, reset: false)
        openTab(2)
    }

    /// Tippt (falls angegeben) in das Notizfeld der Karte und schliesst ab.
    private func typeInlineAndComplete(_ d: ChainDelivery.Item, text: String?) {
        let field = inCard(d, inlineNoteId)
        XCTAssertTrue(field.waitForExistence(timeout: 10), "\(inlineNoteId) fehlt")
        if let text {
            field.tap()
            field.typeText(text)
        }
        let button = inCard(d, completeButtonId)
        XCTAssertTrue(button.exists, "\(completeButtonId) fehlt")
        if !button.isHittable { app.swipeUp() }
        button.tap()
    }

    private func firstElement(prefix: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
    }

    /// Oberstes sichtbares Element der Tracker-Liste (Knoepfe und Statusanzeigen der Zeilen), statt ihrer Ueberschrift.
    private func topOfTrackerList() -> XCUIElement? {
        let rows = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier == 'trackerEditButton' OR identifier BEGINSWITH 'generic_' OR identifier BEGINSWITH 'trackerStatus_'"))
        return rows.allElementsBoundByIndex.filter { $0.exists && !$0.frame.isEmpty }.min(by: { $0.frame.minY < $1.frame.minY })
    }

    // MARK: - AC-12

    /// Verhalten: Eine Challenge mit Start heute erscheint oben im Tracker-Reiter mit Tag 1 von 7, Impuls, Moment und Knopf.
    func testCardShowsDayImpulseAndMoment() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 0).base()
        let moment = try XCTUnwrap(impulses(d).first?["moment"] as? String, "Erster Impuls ohne moment")
        XCTAssertEqual(totalDays(d), 7, "Das Paar muss sieben Tage tragen")
        start(d)
        let card = waitForCard(d)
        XCTAssertTrue(el(todaySectionId).waitForExistence(timeout: 10), "Abschnitt Heute fehlt (\(todaySectionId))")
        let title = inCard(d, titleId)
        XCTAssertTrue(title.waitForExistence(timeout: 10), "\(titleId) fehlt in der Karte")
        XCTAssertEqual(title.label, deliveredTitle(d), "Titel der Karte ist nicht der gelieferte")
        assertDayLabel(d, "1/7")
        XCTAssertEqual(inCard(d, impulseId).label, try dayText(d, day: 1), "Impuls ist nicht der gelieferte des ersten Tages")
        XCTAssertEqual(inCard(d, momentId).value as? String, moment, "Wert von \(momentId) ist nicht der gelieferte Moment")
        XCTAssertTrue(inCard(d, completeButtonId).exists, "\(completeButtonId) fehlt")

        // Karte steht ueber der Tracker-Liste (Frames, nicht nur exists)
        let top = try XCTUnwrap(topOfTrackerList(), "Tracker-Liste fehlt unter der Karte")
        XCTAssertLessThanOrEqual(card.frame.maxY, top.frame.minY + 1, "Karte steht nicht ueber der Tracker-Liste")
    }

    // MARK: - AC-13

    /// Verhalten: Abschliessen mit Notiz zeigt Erledigt samt Notiz; der Knopf ist weg; kein Eintrag in der Tracker-Liste.
    func testCompleteWithNoteShowsDoneAndNote() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 0).base()
        let title = deliveredTitle(d)
        start(d)
        waitForCard(d)
        openCompleteSheet(d)
        typeIntoSheetNote(typedNote)
        confirmCompleteSheet()

        XCTAssertTrue(inCard(d, doneStateId).waitForExistence(timeout: 10), "\(doneStateId) fehlt")
        let shown = inCard(d, doneNoteId)
        XCTAssertTrue(shown.waitForExistence(timeout: 10), "\(doneNoteId) fehlt")
        XCTAssertTrue(shown.label.contains(typedNote), "Notiz fehlt: \(shown.label)")
        XCTAssertFalse(inCard(d, completeButtonId).exists, "Knopf muss weg sein")

        let total = app.staticTexts.matching(NSPredicate(format: "label == %@", title)).count
        let inside = card(d).staticTexts.matching(NSPredicate(format: "label == %@", title)).count
        XCTAssertGreaterThan(inside, 0, "Gelieferter Titel fehlt in der Karte")
        XCTAssertLessThanOrEqual(total - inside, 0, "Challenge-Titel steht ausserhalb der Karte (Tracker-Liste)")
    }

    // MARK: - AC-14

    /// Verhalten: Die Nachfrage der Challenge steht als Ueberschrift im Blatt, darunter das Notizfeld.
    func testSheetShowsQuestionAsHeading() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 0).variant("nachfrage")
        let question = try XCTUnwrap(impulses(d).first?["question"] as? String, "Variante nachfrage traegt keine question")
        start(d)
        waitForCard(d)
        openCompleteSheet(d)
        let heading = el(sheetQuestionId)
        XCTAssertTrue(heading.waitForExistence(timeout: 10), "\(sheetQuestionId) fehlt")
        XCTAssertEqual(heading.label, question, "Ueberschrift im Blatt ist nicht die gelieferte Nachfrage")
        let field = el(sheetNoteFieldId)
        XCTAssertTrue(field.exists, "\(sheetNoteFieldId) fehlt")
        XCTAssertLessThanOrEqual(heading.frame.maxY, field.frame.minY + 1, "Nachfrage steht nicht ueber dem Notizfeld")
    }

    /// Verhalten: Ohne Nachfrage gibt es keine Ueberschrift im Blatt.
    func testSheetWithoutQuestionHasNoHeading() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 0).base()
        XCTAssertNil(impulses(d).first?["question"], "Die Grundfassung darf am ersten Impuls keine Nachfrage tragen")
        start(d)
        waitForCard(d)
        openCompleteSheet(d)
        XCTAssertTrue(el(sheetNoteFieldId).waitForExistence(timeout: 10), "\(sheetNoteFieldId) fehlt (Blatt nicht aufgebaut)")
        XCTAssertFalse(el(sheetQuestionId).exists, "Ohne question darf es keine Ueberschrift geben")
    }

    /// Verhalten: Abschliessen mit leerem Notizfeld schliesst den Tag ab, ohne Notiz.
    func testCompleteWithEmptyNoteWorks() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        openCompleteSheet(d)
        confirmCompleteSheet()
        XCTAssertTrue(inCard(d, doneStateId).waitForExistence(timeout: 10), "\(doneStateId) fehlt")
        XCTAssertFalse(inCard(d, doneNoteId).exists, "Ohne Eingabe darf keine Notiz stehen")
        XCTAssertFalse(inCard(d, completeButtonId).exists, "Knopf muss weg sein")
    }

    // MARK: - AC-15

    /// Verhalten: Tipp auf Erledigt oeffnet das Blatt mit der Notiz; nach Aendern zeigt die Karte die neue Notiz.
    func testTapDoneChangesNote() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        openCompleteSheet(d)
        typeIntoSheetNote(typedNote)
        confirmCompleteSheet()
        let done = inCard(d, doneStateId)
        XCTAssertTrue(done.waitForExistence(timeout: 10), "\(doneStateId) fehlt")

        done.tap()
        XCTAssertTrue(el(sheetTitleId).waitForExistence(timeout: 10), "Blatt oeffnet nicht nach Tipp auf \(doneStateId)")
        let field = el(sheetNoteFieldId)
        XCTAssertTrue(field.waitForExistence(timeout: 10), "\(sheetNoteFieldId) fehlt")
        let old = (field.value as? String) ?? ""
        XCTAssertTrue(old.contains(typedNote), "Bisherige Notiz fehlt im Blatt: \(old)")
        typeIntoSheetNote(typedMore)
        confirmCompleteSheet()

        let shown = inCard(d, doneNoteId)
        XCTAssertTrue(shown.waitForExistence(timeout: 10), "\(doneNoteId) fehlt")
        XCTAssertTrue(shown.label.contains(typedMore), "Neue Notiz fehlt: \(shown.label)")
        XCTAssertEqual(card(d).descendants(matching: .any).matching(identifier: doneStateId).count, 1,
                       "Es darf nur einen Erledigt-Zustand geben")
    }

    // MARK: - AC-16

    /// Verhalten: Abbrechen schreibt nichts, die Karte bleibt offen.
    func testCancelSheetWritesNothing() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        openCompleteSheet(d)
        typeIntoSheetNote(typedNote)
        let cancel = el(sheetCancelButtonId)
        XCTAssertTrue(cancel.waitForExistence(timeout: 10), "\(sheetCancelButtonId) fehlt")
        cancel.tap()
        XCTAssertTrue(waitUntilGone(el(sheetTitleId), timeout: 10), "Blatt schliesst nicht")
        XCTAssertTrue(inCard(d, completeButtonId).waitForExistence(timeout: 10), "Knopf muss bleiben")
        XCTAssertFalse(inCard(d, doneStateId).exists, "Es darf nichts erledigt sein")
    }

    // MARK: - AC-17

    /// Verhalten: Start in drei Tagen zeigt die Dauer, das Startdatum und die Beschreibung, aber keinen Knopf und keinen Impuls.
    func testFutureStartShowsStartsOnWithoutButton() throws {
        let d = try ChainDelivery(handy, startDaysAgo: -3).base()   // Start in drei Tagen
        let description = try XCTUnwrap(itemDict(d)["description"] as? String, "Das Paar traegt keine Beschreibung")
        XCTAssertEqual(itemDict(d)["startDate"] as? String, KetteUITestCase.dayString(offset: 3), "Lieferung startet nicht in drei Tagen")
        start(d)
        waitForCard(d)
        assertDayLabel(d, "0/\(totalDays(d))")

        let startsOn = inCard(d, "challengeStartsOn")
        XCTAssertTrue(startsOn.waitForExistence(timeout: 10), "challengeStartsOn fehlt")
        XCTAssertEqual(startsOn.value as? String, KetteUITestCase.dayString(offset: 3),
                       "Wert von challengeStartsOn ist nicht das gelieferte Startdatum")
        XCTAssertEqual(inCard(d, "challengeDescription").label, description, "Beschreibung ist nicht die gelieferte")
        XCTAssertFalse(inCard(d, completeButtonId).exists, "Vor dem Start darf es keinen Knopf geben")
        XCTAssertFalse(inCard(d, impulseId).exists, "Vor dem Start darf kein Impuls stehen")
    }

    // MARK: - AC-18

    /// Verhalten: Ohne Challenge gibt es weder "Heute" noch eine Karte; der Tracker-Reiter ist offen.
    func testNoChallengeShowsNoTodaySection() throws {
        start(nil)
        assertTrackerTabSelected()
        XCTAssertNotNil(topOfTrackerList(), "Tracker-Liste fehlt")
        XCTAssertFalse(el(todaySectionId).waitForExistence(timeout: 3), "Ohne Challenge kein Abschnitt Heute")
        XCTAssertEqual(allCards().count, 0, "Ohne Challenge keine Karte")
    }

    // MARK: - AC-19

    /// Verhalten: Einen Tag nach dem letzten Tag steht der ruhige Abschluss, ohne Knopf und ohne Tageszaehler.
    func testQuietClosingOneDayAfterLastDay() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 7).base()
        XCTAssertEqual(totalDays(d), 7, "Das Paar muss sieben Tage tragen")
        start(d)
        waitForCard(d)
        let closing = inCard(d, "challengeClosingText")
        XCTAssertTrue(closing.waitForExistence(timeout: 10), "challengeClosingText fehlt am Tag nach dem letzten Tag")
        XCTAssertEqual(closing.value as? String, "0/\(totalDays(d))", "Abschluss nennt nicht Zahl erledigter und gelieferter Tage")
        XCTAssertFalse(inCard(d, completeButtonId).exists, "Im Abschluss darf es keinen Knopf geben")
        XCTAssertFalse(inCard(d, dayLabelId).exists, "Im Abschluss darf kein Tageszaehler stehen")
    }

    /// Verhalten (#379 AC-8): Am letzten Tag erscheint der Abschluss sofort nach "Abschliessen", ohne Neustart, ohne Knopf.
    func testClosingAppearsOnLastDayAfterCompleting() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 6).base()
        XCTAssertEqual(totalDays(d), 7, "Das Paar muss sieben Tage tragen")
        start(d)
        waitForCard(d)
        XCTAssertFalse(inCard(d, "challengeClosingText").exists, "Vor dem Abschliessen darf es keinen Abschluss geben")
        openCompleteSheet(d)
        confirmCompleteSheet()
        let closing = inCard(d, "challengeClosingText")
        XCTAssertTrue(closing.waitForExistence(timeout: 10), "challengeClosingText fehlt am letzten Tag nach dem Abschliessen")
        XCTAssertEqual(closing.value as? String, "1/7", "Abschluss nennt nicht die erledigten Tage")
        XCTAssertFalse(inCard(d, completeButtonId).exists, "Im Abschluss darf es keinen Knopf geben")
    }

    /// Verhalten: Zwei Tage nach dem Ende gibt es weder Karte noch "Heute".
    func testNoCardTwoDaysAfterEnd() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 8).base()
        start(d)
        assertTrackerTabSelected()
        XCTAssertNotNil(topOfTrackerList(), "Tracker-Liste fehlt")
        XCTAssertFalse(card(d).waitForExistence(timeout: 5), "Karte darf nicht mehr stehen")
        XCTAssertFalse(el(todaySectionId).exists, "Abschnitt Heute darf nicht stehen")
    }

    // MARK: - AC-20

    /// Verhalten: Zwei laufende Challenges stehen untereinander unter einem Abschnitt; Abschliessen der einen laesst die andere offen.
    func testTwoRunningChallengesStackedIndependent() throws {
        let a = try ChainDelivery(handy, startDaysAgo: 0).base()
        let b = try ChainDelivery(dehnen, startDaysAgo: 0).base()
        startBoth(a, b)
        let cardA = waitForCard(a)
        let cardB = waitForCard(b)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: todaySectionId).count, 1,
                       "Genau ein Abschnitt Heute")
        XCTAssertTrue(cardA.frame.maxY <= cardB.frame.minY + 1 || cardB.frame.maxY <= cardA.frame.minY + 1,
                      "Karten stehen nicht untereinander")

        completeDayViaSheet(a)
        XCTAssertTrue(inCard(b, completeButtonId).exists, "B muss offen bleiben")
        XCTAssertFalse(inCard(b, doneStateId).exists, "B darf nicht erledigt sein")
    }

    // MARK: - #170 Frage-Tag auf der Karte

    /// Frage-Tag: Tageszaehler `dayValue`, gelieferte Frage, kein Impulstext, Notizfeld und Knopf in dieser Reihenfolge.
    private func assertQuestionCard(_ d: ChainDelivery.Item, dayValue: String, question: String,
                                    file: StaticString = #filePath, line: UInt = #line) {
        assertDayLabel(d, dayValue, file: file, line: line)
        let q = inCard(d, questionId)
        XCTAssertTrue(q.waitForExistence(timeout: 10), "\(questionId) fehlt", file: file, line: line)
        XCTAssertEqual(q.label, question, "Frage ist nicht die gelieferte", file: file, line: line)
        XCTAssertFalse(inCard(d, impulseId).exists, "Impulstext darf an Frage-Tagen nicht stehen", file: file, line: line)
        let field = inCard(d, inlineNoteId)
        let button = inCard(d, completeButtonId)
        XCTAssertTrue(field.exists, "\(inlineNoteId) fehlt", file: file, line: line)
        XCTAssertTrue(button.exists, "\(completeButtonId) fehlt", file: file, line: line)
        let moment = inCard(d, momentId)
        XCTAssertTrue(moment.exists, "\(momentId) fehlt", file: file, line: line)
        XCTAssertLessThanOrEqual(moment.frame.maxY, q.frame.minY + 1, "Moment steht nicht ueber der Frage", file: file, line: line)
        XCTAssertLessThanOrEqual(q.frame.maxY, field.frame.minY + 1, "Frage steht nicht ueber dem Notizfeld", file: file, line: line)
        XCTAssertLessThanOrEqual(field.frame.maxY, button.frame.minY + 1, "Notizfeld steht nicht ueber dem Knopf", file: file, line: line)
    }

    /// Verhalten (AC-5): Frage-Tag zeigt Tag 1, die Frage, Notizfeld und Abschliessen in dieser Reihenfolge.
    func testQuestionDayShowsHeaderQuestionNoteField() throws {
        let d = try ChainDelivery(abend, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        assertQuestionCard(d, dayValue: "1/\(totalDays(d))", question: try dayText(d, day: 1))
    }

    /// Verhalten (AC-6): Antwort ins Feld tippen und Abschliessen zeigt Erledigt samt Antwort, ohne Blatt; Frage bleibt.
    func testQuestionDayCompleteWithNoteShowsDoneAndNoteWithoutSheet() throws {
        let d = try ChainDelivery(abend, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        typeInlineAndComplete(d, text: typedAnswer)

        XCTAssertTrue(inCard(d, doneStateId).waitForExistence(timeout: 10), "\(doneStateId) fehlt")
        XCTAssertFalse(el(sheetTitleId).exists, "Es darf kein Blatt erscheinen")
        let shown = inCard(d, doneNoteId).label
        XCTAssertTrue(shown.contains(typedAnswer) && shown != typedAnswer, "Antwort in Anfuehrungszeichen erwartet: \(shown)")
        XCTAssertTrue(inCard(d, questionId).exists, "Frage muss sichtbar bleiben")
        XCTAssertFalse(inCard(d, inlineNoteId).exists, "Notizfeld muss weg sein")
        XCTAssertFalse(inCard(d, completeButtonId).exists, "Knopf muss weg sein")
    }

    /// Verhalten (AC-7): Abschliessen ohne Text zeigt nur Erledigt, keine Antwort.
    func testQuestionDayCompleteWithEmptyNoteShowsDoneOnly() throws {
        let d = try ChainDelivery(abend, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        typeInlineAndComplete(d, text: nil)

        XCTAssertTrue(inCard(d, doneStateId).waitForExistence(timeout: 10), "\(doneStateId) fehlt")
        XCTAssertFalse(inCard(d, doneNoteId).exists, "Ohne Eingabe keine Antwort")
        XCTAssertFalse(el(sheetTitleId).exists, "Es darf kein Blatt erscheinen")
        XCTAssertTrue(inCard(d, questionId).exists, "Frage muss sichtbar bleiben")
    }

    /// Verhalten (AC-9): Impuls-Tage (ohne Angabe der Art und mit Art "impulse") bleiben unveraendert und oeffnen das Blatt.
    func testImpulseDayKeepsHeaderAndSheetFlow() throws {
        let plain = try ChainDelivery(handy, startDaysAgo: 0).base()
        let explicit = try ChainDelivery(abend, startDaysAgo: 0).variant("kind-impulse")
        let kindKey = "kind"
        XCTAssertNil(impulses(plain).first?[kindKey], "Die Grundfassung von \(handy) darf am ersten Tag keine Art tragen")
        XCTAssertEqual(impulses(explicit).first?[kindKey] as? String, "impulse", "Variante kind-impulse: Tag 1 muss ein Impuls sein")
        startBoth(explicit, plain)
        for d in [plain, explicit] {
            assertDayLabel(d, "1/\(totalDays(d))")
            XCTAssertEqual(inCard(d, impulseId).label, try dayText(d, day: 1), "Impuls von \(d.itemId) ist nicht der gelieferte")
            XCTAssertFalse(inCard(d, questionId).exists, "Impuls-Tag zeigt keine Frage (\(d.itemId))")
            XCTAssertFalse(inCard(d, inlineNoteId).exists, "Impuls-Tag hat kein Notizfeld an der Karte (\(d.itemId))")
        }
        openCompleteSheet(explicit)
        XCTAssertTrue(el(sheetTitleId).exists, "Blatt muss offen sein")
    }

    /// Verhalten (AC-10): In einer gemischten Challenge ist nur der markierte Tag eine Frage (heute Tag 2).
    func testQuestionOnlyOnMarkedDayInMixedChallenge() throws {
        let d = try ChainDelivery(abend, startDaysAgo: 1).variant("kind-impulse")
        let kindKey = "kind"
        XCTAssertEqual(impulses(d).first?[kindKey] as? String, "impulse", "Variante kind-impulse: Tag 1 muss ein Impuls sein")
        XCTAssertEqual(impulses(d).dropFirst().first?[kindKey] as? String, "question", "Variante kind-impulse: Tag 2 muss eine Frage sein")
        start(d)
        waitForCard(d)
        assertQuestionCard(d, dayValue: "2/\(totalDays(d))", question: try dayText(d, day: 2))
    }

    // MARK: - #170 Tagesblatt im Kalender

    /// Verhalten (AC-11): Im Tagesblatt steht an einem Frage-Tag die Frage ueber der Antwort in Anfuehrungszeichen.
    func testDayDetailShowsQuestionAboveAnswerOnQuestionDay() throws {
        let d = try ChainDelivery(abend, startDaysAgo: 0).base()
        let asked = try dayText(d, day: 1)
        start(d)
        waitForCard(d)
        typeInlineAndComplete(d, text: typedAnswer)
        XCTAssertTrue(inCard(d, doneStateId).waitForExistence(timeout: 10), "\(doneStateId) fehlt")

        openCalendarToday()
        let question = firstElement(prefix: "dayDetail.habitQuestion.")
        XCTAssertTrue(question.waitForExistence(timeout: 10), "Frage fehlt im Tagesblatt")
        XCTAssertEqual(question.label, asked, "Frage im Tagesblatt ist nicht die gelieferte")
        let uuid = question.identifier.replacingOccurrences(of: "dayDetail.habitQuestion.", with: "")
        let note = el("dayDetail.habitNote.\(uuid)")
        let value = el("dayDetail.habitValue.\(uuid)")
        XCTAssertTrue(el("dayDetail.habitRow.\(uuid)").exists, "Zeile fehlt")
        XCTAssertTrue(note.waitForExistence(timeout: 5), "Antwort fehlt")
        XCTAssertTrue(note.label.contains(typedAnswer) && note.label != typedAnswer, "Antwort in Anfuehrungszeichen erwartet: \(note.label)")
        XCTAssertTrue(value.exists, "Wert der Zeile fehlt")
        XCTAssertLessThanOrEqual(value.frame.maxY, question.frame.minY + 1, "Wert steht nicht ueber der Frage")
        XCTAssertLessThan(question.frame.minY, note.frame.minY, "Frage steht nicht ueber der Antwort")
    }

    /// Verhalten (AC-11): An einem Impuls-Tag zeigt das Tagesblatt keine Frage, die Notiz steht ohne Anfuehrungszeichen.
    func testDayDetailImpulseDayUnchanged() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        openCompleteSheet(d)
        typeIntoSheetNote(typedNote)
        confirmCompleteSheet()
        XCTAssertTrue(inCard(d, doneStateId).waitForExistence(timeout: 10), "\(doneStateId) fehlt")

        openCalendarToday()
        let note = firstElement(prefix: "dayDetail.habitNote.")
        XCTAssertTrue(note.waitForExistence(timeout: 10), "Notiz fehlt im Tagesblatt")
        XCTAssertEqual(note.label, typedNote, "Notiz ohne Anfuehrungszeichen erwartet")
        XCTAssertFalse(firstElement(prefix: "dayDetail.habitQuestion.").exists, "Impuls-Tag zeigt keine Frage")
    }
}
