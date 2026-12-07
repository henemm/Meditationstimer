//
//  ChallengeBeendenUITests.swift
//  LeanHealthTimerUITests
//
//  #210 (S3/11): Challenge beenden. Spec: DOCS/specs/features/feature-210-loeschen-beenden.md (AC-1, AC-2, AC-4, AC-10).
//  TDD RED #233 (zweite rote Phase, AC-G-39, AC-G-46): auf die Kette umgehaengt.
//  Aufruf: ./Scripts/run-uitests.sh ChallengeBeendenUITests/<Methode>
//
//  Lieferprobe: Jede Lieferung kommt ueber `ChainDelivery` aus dem Paar `s3-handy-beim-essen-weg` (Start in Geraetezeit),
//  eingespeist per `uitest-claude-apply`; Neustart mit `uitest-disk-store` ohne erneute Lieferung. Gefunden wird nur ueber
//  Kennungen, ihre Werte und gelieferte Daten, nie ueber Text der App; keine Sprache erzwungen.
//

import XCTest

final class ChallengeBeendenUITests: KetteUITestCase {

    private let handy = "s3-handy-beim-essen-weg.json"
    private let typedNote = "M4w17"

    // MARK: - AC-1 (Lieferprobe, erster roter Test)

    /// Verhalten: Eine gelieferte Challenge laeuft in "Heute"; Menue "…" -> Eintrag "beenden" -> roter Knopf der Rueckfrage
    /// nimmt die Karte weg, auch nach einem Neustart ohne erneute Lieferung. Die Gewohnheitsleiste zeigt sie nie.
    func testChallengeBeendenUndNeustart() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        endChallengeViaMenu(d)
        XCTAssertFalse(el(challengeMenuId(d)).exists, "Menue muss mit der Karte verschwinden")

        // Gewohnheitsleiste (Kalender-Reiter): kein Eintrag fuer die Challenge (Abwesenheit, nie vorhanden)
        assertNotInHabitStrip(d)

        // Neustart ohne erneute Lieferung und ohne Zuruecksetzen: die Karte bleibt weg
        restart()
        assertTrackerTabSelected()
        XCTAssertFalse(card(d).waitForExistence(timeout: 5), "Karte darf nach dem Neustart nicht zurueckkommen")
        XCTAssertFalse(el("challengeTodaySection").exists, "Ohne Challenge kein Abschnitt Heute")
    }

    // MARK: - AC-2

    /// Verhalten: Die Rueckfrage nennt den gelieferten Titel und hat den roten Knopf; Tippen daneben aendert nichts:
    /// die Karte bleibt, auch nach einem Neustart.
    func testRueckfrageAbbrechenLaesstKarteStehen() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 0).base()
        let title = deliveredTitle(d)
        XCTAssertFalse(title.isEmpty, "Das Paar traegt keinen Titel")
        start(d)
        waitForCard(d)
        let naming = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", title))
        let before = naming.count
        openChallengeEndQuestion(d)
        XCTAssertGreaterThan(naming.count, before, "Die Rueckfrage nennt den gelieferten Titel nicht")

        app.dismissQuestionBubble()
        XCTAssertTrue(waitUntilGone(el(challengeEndConfirmId(d))), "Rueckfrage bleibt nach dem Abbruch")
        XCTAssertTrue(card(d).exists, "Karte muss nach Abbruch stehen bleiben")
        XCTAssertTrue(el(challengeMenuId(d)).isHittable, "Menue muss weiter bedienbar sein")

        restart()
        XCTAssertTrue(card(d).waitForExistence(timeout: 20), "Karte muss nach dem Neustart noch da sein")
    }

    /// Verhalten: Auch eine angekuendigte (noch nicht gestartete) Challenge hat das Menue "…" mit dem Eintrag "beenden".
    func testMenuAuchBeiAngekuendigterChallenge() throws {
        let d = try ChainDelivery(handy, startDaysAgo: -3).base()   // Start in drei Tagen
        start(d)
        waitForCard(d)
        let startsOn = inCard(d, "challengeStartsOn")
        XCTAssertTrue(startsOn.waitForExistence(timeout: 10), "Vorbedingung: Karte ist angekuendigt (challengeStartsOn fehlt)")
        XCTAssertEqual(startsOn.value as? String, KetteUITestCase.dayString(offset: 3),
                       "Vorbedingung: Wert von challengeStartsOn ist das gelieferte Startdatum")
        endChallengeViaMenu(d)
    }

    // MARK: - AC-4

    /// Verhalten: Ein heute abgeschlossener Challenge-Tag bleibt nach dem Beenden im Kalender sichtbar (mit Notiz).
    func testVergangenerTagBleibtImKalenderNachBeenden() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)

        // Tag abschliessen (Blatt mit Notiz)
        openCompleteSheet(d)
        typeIntoSheetNote(typedNote)
        confirmCompleteSheet()
        XCTAssertTrue(inCard(d, doneStateId).waitForExistence(timeout: 10), "\(doneStateId) fehlt nach dem Abschliessen")

        endChallengeViaMenu(d)

        // Kalender: heutiger Tag zeigt weiter den Eintrag samt Notiz
        openCalendarToday()
        let shownNote = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'dayDetail.habitNote.'")).firstMatch
        XCTAssertTrue(shownNote.waitForExistence(timeout: 10), "Eintrag des Challenge-Tages fehlt im Kalender nach dem Beenden")
        XCTAssertEqual(shownNote.label, typedNote, "Notiz im Tagesblatt ist nicht die eingegebene")
    }

    // MARK: - AC-10

    /// Verhalten: Das Menue der Karte hat genau einen Eintrag, "beenden" (keine Verwaltung, kein Bearbeiten, kein Loeschen).
    func testKarteHatNurBeendenImMenue() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        openChallengeMenu(d)
        XCTAssertEqual(openMenuEntryCount(containing: challengeMenuEndId(d)), 1, "Menue darf genau einen Eintrag haben")
        XCTAssertFalse(el("challengeMenuDelete_\(d.itemId)").exists, "Eine Challenge darf im Menue kein Loeschen haben")
        app.dismissQuestionBubble()
    }
}
