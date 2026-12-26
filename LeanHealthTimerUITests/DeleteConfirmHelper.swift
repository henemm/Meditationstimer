//
//  DeleteConfirmHelper.swift
//  LeanHealthTimerUITests
//
//  #210 (S3/11): Gemeinsamer Helfer fuer die Rueckfrage beim Loeschen und Beenden (Apple-Sprechblase, `confirmationDialog`).
//  Spec: DOCS/specs/features/feature-210-loeschen-beenden.md, Abschnitt "Bestehende UI-Tests".
//
//  Der rote Knopf der Rueckfrage traegt eine Kennung `…deleteConfirm` (#250); der Helfer erkennt und bestaetigt die Rueckfrage nur darueber.
//  Titel und Text (`deleteQuestionTitle`, `deleteQuestionMessage`) sind nur fuer Tests, die den Wortlaut selbst pruefen (Wortlaut aus `UITestCatalog`).
//
//  `tapDeleteConfirmingIfAsked` ist tolerant: erscheint keine Rueckfrage (Stand vor #210), passiert nichts weiter.
//  So bleiben Aufraeum-Schritte der Bestandstests vor und nach der Umsetzung gruen.
//
//  #229 Runde 3b (AC-17): Klassen mit erzwungenem Deutsch und Klassen ohne feste Sprache nutzen diesen Helfer; er erkennt
//  die Rueckfrage deshalb auf Deutsch und Englisch (Wortlaut aus `UITestCatalog`).
//

import XCTest

extension XCUIApplication {

    /// Titel der Loesch-Rueckfrage zu einem Namen, wörtlich (Deutsch oder Englisch).
    func deleteQuestionTitle(_ name: String) -> XCUIElement {
        staticTexts.matching(NSPredicate(format: "label IN %@", UITestCatalog.allLanguages("„%@“ löschen?", name))).firstMatch
    }

    /// Text der Loesch-Rueckfrage, wörtlich (Deutsch oder Englisch).
    var deleteQuestionMessage: XCUIElement {
        staticTexts.matching(NSPredicate(format: "label IN %@", UITestCatalog.allLanguages("Das lässt sich nicht rückgängig machen."))).firstMatch
    }

    /// Der rote Bestaetigungsknopf einer Loesch-Rueckfrage, ueber seine Kennung (`…deleteConfirm`, `…DeleteConfirm_<id>`), nie ueber Text (#250).
    var deleteConfirmButtons: XCUIElementQuery {
        buttons.matching(NSPredicate(format: "identifier CONTAINS[c] 'deleteConfirm'"))
    }

    /// Wartet bis zu `timeout` Sekunden auf eine Loesch-Rueckfrage (erkannt an der Kennung ihres roten Knopfs, sprachunabhaengig).
    func waitForDeleteQuestion(timeout: TimeInterval = 3) -> Bool {
        deleteConfirmButtons.firstMatch.waitForExistence(timeout: timeout)
    }

    /// Tippt den Loeschen-Knopf. Erscheint eine Rueckfrage, wird deren roter Knopf (ueber die Kennung, nie der Ausgangsknopf) bestaetigt und das
    /// Verschwinden der Rueckfrage abgewartet. Ohne Rueckfrage keine weitere Aktion. Gibt zurueck, ob gefragt wurde.
    @discardableResult
    func tapDeleteConfirmingIfAsked(_ first: XCUIElement, wait: TimeInterval = 3) -> Bool {
        first.tap()
        guard waitForDeleteQuestion(timeout: wait) else { return false }
        let confirm = deleteConfirmButtons.firstMatch
        confirm.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: confirm)
        _ = XCTWaiter().wait(for: [gone], timeout: 10)
        return true
    }

    /// Bricht eine offene Rueckfrage ab. Ab iOS 26 gibt es kein sichtbares "Abbrechen": Tipp neben die Sprechblase
    /// (`PopoverDismissRegion`), sonst "Einblendmenü schließen" / "dismiss popup", sonst eine Ecke des Bildschirms.
    func dismissQuestionBubble() {
        let region = descendants(matching: .any)["PopoverDismissRegion"].firstMatch
        let byLabel = descendants(matching: .any).matching(NSPredicate(format: "label == 'Einblendmenü schließen' OR label ==[c] 'dismiss popup'")).firstMatch
        if region.exists {
            region.tap()
        } else if byLabel.exists {
            byLabel.tap()
        } else {
            coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.1)).tap()
        }
    }
}
