//
//  KarteFrageSkalaUITests.swift
//  LeanHealthTimerUITests
//
//  #173 (S6, Epic #160): Karte "Frage und Skala 1-5 mit Notiz" unter "Heute" (AC-1 bis AC-5, AC-8).
//  TDD RED #233 (zweite rote Phase, AC-G-39, AC-G-46): auf die Kette umgebaut. Die Klasse erbt von `KetteUITestCase`,
//  jede Lieferung kommt ueber `ChainDelivery` aus einem Paar unter Contracts/deliveries/vertrag/, es wird keine Sprache
//  erzwungen und nie ueber festen Text gesucht: Kennungen, ihre Werte und gelieferte Daten (Frage, Name aus dem Paar).
//  Aufruf: ./Scripts/run-uitests.sh KarteFrageSkalaUITests/<Methode>
//
//  Paare: s6-schlaf-check (tracker_create, Skala mit Notiz), zusatz-s6-dankbarkeit (tracker_create, Notiz),
//  zusatz-s6-abendrueckblick (challenge_create, Fragen). Neue Werte und Kennungen aus GREEN: Wert von `challengeDoneState`
//  (Skalenzahl), Wert `filled` an `dayDetail.habitValue.<uuid>`, `challengeMenuEnd_<itemId>`.
//

import XCTest

final class KarteFrageSkalaUITests: KetteUITestCase {

    private let schlaf = "s6-schlaf-check.json"
    private let dankbar = "zusatz-s6-dankbarkeit.json"
    private let abend = "zusatz-s6-abendrueckblick.json"

    private let questionId = "challengeQuestionText"
    private let noteId = "challengeInlineNote"
    private let doneNoteId = "challengeDoneNote"
    private let todaySectionId = "challengeTodaySection"

    // MARK: - Lieferungen und Schritte

    /// Startet mit dem Schlaf-Check aus dem Paar und wartet auf die Karte.
    private func startSchlafCheck() throws -> ChainDelivery.Item {
        let d = try ChainDelivery(schlaf, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        return d
    }

    /// Text der ersten Frage der gelieferten Challenge (`stages[0].content.impulses[0].text`).
    private func firstQuestion(_ d: ChainDelivery.Item) -> String {
        let stages = itemDict(d)["stages"] as? [[String: Any]] ?? []
        let content = stages.first?["content"] as? [String: Any]
        let impulses = content?["impulses"] as? [[String: Any]] ?? []
        return impulses.first?["text"] as? String ?? ""
    }

    private func scale(_ d: ChainDelivery.Item, _ n: Int) -> XCUIElement { inCard(d, "\(checkinScalePrefix)\(n)") }

    private func tapScale(_ d: ChainDelivery.Item, _ n: Int) {
        let button = scale(d, n)
        XCTAssertTrue(button.waitForExistence(timeout: 10), "\(checkinScalePrefix)\(n) fehlt")
        button.tap()
    }

    private func typeNote(_ d: ChainDelivery.Item, _ text: String) {
        let field = inCard(d, noteId)
        XCTAssertTrue(field.waitForExistence(timeout: 10), "\(noteId) fehlt")
        field.tap()
        field.typeText(text)
    }

    private func tapComplete(_ d: ChainDelivery.Item) {
        let button = inCard(d, completeButtonId)
        XCTAssertTrue(button.waitForExistence(timeout: 10), "\(completeButtonId) fehlt")
        if !button.isHittable { app.swipeUp() }
        button.tap()
    }

    /// Wartet auf "Erledigt" und gibt den Wert der Kennung zurueck (Skalenzahl, Tabelle "Kennungen fuer Tests").
    private func doneValue(_ d: ChainDelivery.Item) -> String {
        let done = inCard(d, doneStateId)
        XCTAssertTrue(done.waitForExistence(timeout: 10), "\(doneStateId) fehlt")
        return done.value as? String ?? ""
    }

    /// Die auf der Karte gezeigte Notiz enthaelt den eingegebenen Text (Anfuehrungszeichen bildet die App).
    private func assertDoneNote(_ d: ChainDelivery.Item, contains text: String) {
        let note = inCard(d, doneNoteId)
        XCTAssertTrue(note.waitForExistence(timeout: 10), "\(doneNoteId) fehlt nach dem Abschliessen")
        XCTAssertTrue(note.label.contains(text), "Notiz der Karte zeigt die Eingabe nicht: '\(note.label)'")
    }

    // MARK: - AC-1 Lieferprobe

    /// Verhalten (AC-1): Der gelieferte Schlaf-Check steht ohne weiteres Zutun als Karte unter "Heute": gelieferte Frage,
    /// Tagesangabe, Zahlen 1 bis 5, Notizfeld, Abschliessen; die Frage steht nur einmal im Reiter (nicht zusaetzlich in der Liste).
    func testSchlafCheckErscheintAlsKarteUnterHeute() throws {
        let d = try startSchlafCheck()
        let frage = delivered(d, "text")
        XCTAssertTrue(el(todaySectionId).waitForExistence(timeout: 10), "\(todaySectionId) fehlt")

        let question = inCard(d, questionId)
        XCTAssertTrue(question.waitForExistence(timeout: 10), "\(questionId) fehlt")
        XCTAssertEqual(question.label, frage, "Frage der Karte weicht von der Lieferung ab")
        XCTAssertTrue(inCard(d, dayLabelId).exists, "\(dayLabelId) fehlt an der Karte")
        for n in 1...5 { XCTAssertTrue(scale(d, n).exists, "\(checkinScalePrefix)\(n) fehlt") }
        let note = inCard(d, noteId)
        let button = inCard(d, completeButtonId)
        XCTAssertTrue(note.exists, "\(noteId) fehlt")
        XCTAssertTrue(button.exists, "\(completeButtonId) fehlt")
        XCTAssertLessThan(question.frame.maxY, scale(d, 1).frame.minY + 1, "Frage steht nicht ueber der Zahlenreihe")
        XCTAssertLessThan(scale(d, 1).frame.maxY, note.frame.minY + 1, "Zahlenreihe steht nicht ueber dem Notizfeld")
        XCTAssertLessThan(note.frame.maxY, button.frame.minY + 1, "Notizfeld steht nicht ueber Abschliessen")

        let count = app.staticTexts.matching(NSPredicate(format: "label == %@", frage)).count
        XCTAssertEqual(count, 1, "Die Frage darf nur einmal im Reiter stehen (nicht zusaetzlich in der Liste)")
    }

    // MARK: - AC-2 Antwort

    /// Verhalten (AC-2): 4 ohne Notiz abschliessen zeigt "Erledigt" mit der 4 und ohne Notiz; die Antwort am selben Tag mit
    /// Notiz ergaenzen zeigt die Notiz, die 4 bleibt.
    func testAntwortVierOhneNotizUndNotizSpaeter() throws {
        let d = try startSchlafCheck()
        tapScale(d, 4)
        tapComplete(d)

        XCTAssertEqual(doneValue(d), "4", "Wert von \(doneStateId) nach der Antwort 4")
        XCTAssertFalse(inCard(d, doneNoteId).exists, "Ohne Eingabe darf keine Notiz stehen")
        XCTAssertFalse(scale(d, 4).exists, "Zahlenreihe muss nach dem Abschliessen weg sein")
        XCTAssertFalse(inCard(d, noteId).exists, "Notizfeld muss weg sein")

        inCard(d, doneStateId).tap()
        XCTAssertTrue(scale(d, 4).waitForExistence(timeout: 10), "Zahlenreihe muss wieder da sein")
        XCTAssertTrue(scale(d, 4).isSelected, "Bisherige Zahl 4 muss vorgewaehlt sein")
        typeNote(d, "Der Kopf war klar.")
        tapComplete(d)

        XCTAssertEqual(doneValue(d), "4", "Die 4 muss nach dem Ergaenzen der Notiz bleiben")
        assertDoneNote(d, contains: "Der Kopf war klar.")
        XCTAssertEqual(allCards().count, 1, "Es darf nur eine Karte unter Heute stehen")
    }

    /// Verhalten (AC-2): Die Antwort (4 und Notiz) ueberlebt einen Neustart mit demselben Speicher, ohne neue Lieferung.
    func testAntwortUeberstehtNeustart() throws {
        let d = try startSchlafCheck()
        tapScale(d, 4)
        typeNote(d, "Lange geschlafen.")
        tapComplete(d)
        XCTAssertTrue(inCard(d, doneStateId).waitForExistence(timeout: 10), "\(doneStateId) fehlt")

        restart()
        waitForCard(d)
        XCTAssertEqual(doneValue(d), "4", "Wert von \(doneStateId) nach dem Neustart")
        assertDoneNote(d, contains: "Lange geschlafen.")
    }

    /// Verhalten (AC-2, Nutzenbeweis): Ohne gewaehlte Zahl ist Abschliessen aus; Tippen auf 4 waehlt nur aus
    /// und speichert nichts, erst Abschliessen speichert.
    func testCompleteDisabledWithoutScale() throws {
        let d = try startSchlafCheck()
        let button = inCard(d, completeButtonId)
        XCTAssertTrue(button.waitForExistence(timeout: 10), "\(completeButtonId) fehlt")
        XCTAssertFalse(button.isEnabled, "Ohne Zahl muss Abschliessen deaktiviert sein")

        tapScale(d, 4)
        XCTAssertTrue(button.isEnabled, "Mit Zahl muss Abschliessen aktiv sein")
        XCTAssertFalse(inCard(d, doneStateId).exists, "Tippen auf eine Zahl speichert nicht")
    }

    /// Verhalten (AC-2, Nutzenbeweis): Es ist immer nur eine Zahl gewaehlt; Tippen auf 2 loest die 4 ab.
    func testSelectedScaleHasOnlyOneSelected() throws {
        let d = try startSchlafCheck()
        tapScale(d, 4)
        XCTAssertTrue(scale(d, 4).isSelected, "4 muss ausgewaehlt sein")
        for n in [1, 2, 3, 5] { XCTAssertFalse(scale(d, n).isSelected, "\(n) darf nicht ausgewaehlt sein") }
        tapScale(d, 2)
        XCTAssertTrue(scale(d, 2).isSelected, "2 muss ausgewaehlt sein")
        XCTAssertFalse(scale(d, 4).isSelected, "4 darf nach Wechsel auf 2 nicht mehr ausgewaehlt sein")
    }

    // MARK: - AC-3 Frage-Tage

    /// Verhalten (AC-3): Der gelieferte Abendrueckblick zeigt unter "Heute" die Frage des Tages (die erste der Lieferung)
    /// mit Notizfeld; mit Notiz abschliessen zeigt die Notiz auf der Karte.
    func testAbendrueckblickZeigtFrageDesTages() throws {
        let d = try ChainDelivery(abend, startDaysAgo: 0).base()
        let frage = firstQuestion(d)
        XCTAssertFalse(frage.isEmpty, "Lieferung traegt keine erste Frage")
        start(d)
        waitForCard(d)

        let question = inCard(d, questionId)
        XCTAssertTrue(question.waitForExistence(timeout: 10), "\(questionId) fehlt")
        XCTAssertEqual(question.label, frage, "Frage des Tages weicht von der Lieferung ab")
        XCTAssertTrue(inCard(d, noteId).exists, "\(noteId) fehlt")
        typeNote(d, "Der Kaffee am Morgen.")
        tapComplete(d)

        assertDoneNote(d, contains: "Der Kaffee am Morgen.")
    }

    // MARK: - AC-4 dritter Inhalt

    /// Verhalten (AC-4): Dankbarkeit mit Notiz: Karte mit gelieferter Frage und Notizfeld, keine Zahlenreihe; Notiz
    /// abschliessen zeigt sie.
    func testDankbarkeitMitNotizSchliesstAb() throws {
        let d = try ChainDelivery(dankbar, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        let question = inCard(d, questionId)
        XCTAssertTrue(question.waitForExistence(timeout: 10), "\(questionId) fehlt")
        XCTAssertEqual(question.label, delivered(d, "text"), "Frage der Karte weicht von der Lieferung ab")
        XCTAssertTrue(inCard(d, noteId).exists, "\(noteId) fehlt")
        XCTAssertFalse(scale(d, 1).exists, "Bei Antwort Notiz darf es keine Zahlenreihe geben")

        typeNote(d, "Die Ruhe am Abend.")
        tapComplete(d)

        assertDoneNote(d, contains: "Die Ruhe am Abend.")
    }

    // MARK: - AC-5 Aufbau der Karte

    /// Verhalten (AC-5): Die Skala-Karte traegt Tagesangabe, die Knoepfe 1 bis 5 (jeder mit seiner Zahl), Notizfeld und
    /// Abschliessen; nach der Antwort 4 traegt "Erledigt" die 4. Geprueft ueber Kennungen, Zahlen und Werte; der Wortlaut
    /// der App-Texte ist kein Gegenstand eines UI-Tests mehr (E11).
    func testWortlautKarteSkala() throws {
        let d = try startSchlafCheck()
        XCTAssertTrue(inCard(d, dayLabelId).exists, "\(dayLabelId) fehlt an der Karte")
        for n in 1...5 {
            XCTAssertEqual(digits(in: scale(d, n).label), [n], "Zahl am Knopf \(checkinScalePrefix)\(n)")
        }
        XCTAssertTrue(inCard(d, noteId).exists, "\(noteId) fehlt")
        XCTAssertTrue(inCard(d, completeButtonId).exists, "\(completeButtonId) fehlt")
        tapScale(d, 4)
        tapComplete(d)
        XCTAssertEqual(doneValue(d), "4", "Wert von \(doneStateId) nach der Antwort 4")
    }

    /// Verhalten (AC-5): Das Kalender-Tagesblatt zeigt heute den Schlaf-Check als gefuellte Zeile mit dem gelieferten Namen,
    /// den Zahlen 4 und 5 und der Notiz.
    func testTagesblattZeigtNVonFuenfUndNotiz() throws {
        let d = try startSchlafCheck()
        tapScale(d, 4)
        typeNote(d, "Lange geschlafen.")
        tapComplete(d)
        XCTAssertTrue(inCard(d, doneStateId).waitForExistence(timeout: 10), "\(doneStateId) fehlt")

        openCalendarToday()
        let uuid = habitUUID(d)
        let value = habitValue(d)
        XCTAssertEqual(valueText(value), "filled", "Wert der Wertzeile nach einer Antwort")
        XCTAssertEqual(digits(in: value.label), [4, 5], "Wertzeile zeigt nicht die Antwort 4 auf der Skala bis 5: '\(value.label)'")
        let note = el(habitNotePrefix + uuid)
        XCTAssertTrue(note.waitForExistence(timeout: 5), "Notiz fehlt im Tagesblatt")
        XCTAssertTrue(note.label.contains("Lange geschlafen."), "Notiz im Tagesblatt zeigt die Eingabe nicht: '\(note.label)'")
    }

    // MARK: - AC-8 Loeschen, kein Bearbeiten

    /// Verhalten (AC-8, K7): Kein "•••"-Knopf `checkinMenu` auf der Karte; das Menue der Karte traegt den Eintrag zum
    /// Loeschen und oeffnet kein Bearbeiten-Blatt. (Keine Vorlage "Check-in": Unit `testPresetsContainNoCheckIn`, AC-G-46.)
    func testKeineVorlageCheckInUndKeinBearbeitenBlatt() throws {
        let d = try startSchlafCheck()
        XCTAssertFalse(el("checkinMenu").exists, "Es darf keinen •••-Knopf checkinMenu geben")
        openCardMenu(d)
        let entry = el(cardMenuDeleteId(d))
        XCTAssertTrue(entry.waitForExistence(timeout: 10), "Menueeintrag \(cardMenuDeleteId(d)) fehlt")
        XCTAssertFalse(el("trackerEditor.nameField").exists, "Das Menue darf kein Bearbeiten-Blatt oeffnen")
        XCTAssertFalse(el(trackerEditorDoneId).exists, "Das Menue darf keinen Editor oeffnen")
        app.dismissQuestionBubble()
        XCTAssertTrue(waitUntilGone(entry), "Menue schliesst nicht")
        XCTAssertTrue(card(d).exists, "Karte muss nach dem Schliessen des Menues stehen bleiben")
    }

    /// Verhalten (AC-8): Menue "…" -> Loeschen -> Rueckfrage -> Loeschen entfernt Karte und Abschnitt "Heute".
    func testKarteLoeschenEntferntKarteAusHeute() throws {
        let d = try startSchlafCheck()
        deleteCardViaMenu(d)   // prueft zuerst, dass die eigene Karte weg ist; der Abschnitt ist leer, weil der Start zuruecksetzt
        XCTAssertTrue(waitUntilGone(el(todaySectionId)), "Ohne Karte kein Abschnitt Heute (\(todaySectionId))")
    }

    /// Verhalten (AC-8, Nutzenbeweis): Die Rueckfrage abbrechen laesst die Karte stehen.
    func testKarteLoeschenAbbrechenBehaeltKarte() throws {
        let d = try startSchlafCheck()
        openCardDeleteQuestion(d)
        app.dismissQuestionBubble()
        XCTAssertTrue(waitUntilGone(el(cardDeleteConfirmId(d))), "Rueckfrage bleibt nach dem Abbruch")
        XCTAssertTrue(card(d).exists, "Karte muss nach Abbruch stehen bleiben")
        XCTAssertTrue(el(todaySectionId).exists, "\(todaySectionId) muss nach Abbruch stehen bleiben")
    }

    /// Verhalten (AC-8): Challenge-Karten behalten ihr Menue: Eintrag zum Beenden, keiner zum Loeschen.
    func testChallengeKarteMenueBleibtUnveraendert() throws {
        let d = try ChainDelivery(abend, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        openCardMenu(d)
        XCTAssertTrue(el(challengeMenuEndId(d)).waitForExistence(timeout: 10), "Menueeintrag \(challengeMenuEndId(d)) fehlt")
        XCTAssertFalse(el(cardMenuDeleteId(d)).exists, "Challenge-Karte darf keinen Eintrag \(cardMenuDeleteId(d)) haben")
    }

    /// Verhalten (AC-8): Nach Antwort und Loeschen der Karte steht der Schlaf-Check nicht mehr im Tagesblatt.
    func testGeloeschteKarteHatKeineAntwortImTagesblatt() throws {
        let d = try startSchlafCheck()
        let name = delivered(d, "name")
        tapScale(d, 4)
        tapComplete(d)
        XCTAssertTrue(inCard(d, doneStateId).waitForExistence(timeout: 10), "\(doneStateId) fehlt")

        deleteCardViaMenu(d)

        // Ohne Eintraege oeffnet der Kalender kein Tagesblatt (nur Tage mit Aktivitaet); offen oder nicht,
        // die Zeile der geloeschten Gewohnheit darf nirgends mehr stehen.
        tapCalendarDay(offset: 0)
        _ = el(habitsSectionId).waitForExistence(timeout: 5)
        XCTAssertFalse(habitRow(named: name).exists, "Zeile '\(name)' darf nicht mehr im Tagesblatt stehen")
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label == %@", name)).count, 0,
                       "Der gelieferte Name '\(name)' darf nach dem Loeschen nicht mehr im Kalender stehen")
    }
}
