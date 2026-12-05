//
//  DeleteConfirmHelper.swift
//  LeanHealthTimerUITests
//
//  #210 (S3/11): Gemeinsamer Helfer fuer die Rueckfrage beim Loeschen und Beenden (Apple-Sprechblase, `confirmationDialog`).
//  Spec: DOCS/specs/features/feature-210-loeschen-beenden.md, Abschnitt "Bestehende UI-Tests".
//
//  Zwei Knoepfe heissen "Loeschen": der im Formular (bzw. die Wisch-Aktion) und der rote der Rueckfrage. Der Helfer merkt
//  sich den Rahmen des ersten Knopfs und bestaetigt danach den anderen. Titel der Rueckfrage: `„<Name>“ löschen?`.
//
//  `tapDeleteConfirmingIfAsked` ist tolerant: erscheint keine Rueckfrage (Stand vor #210), passiert nichts weiter.
//  So bleiben Aufraeum-Schritte der Bestandstests vor und nach der Umsetzung gruen.
//

import XCTest

extension XCUIApplication {

    /// Alle Titel einer Loesch-Rueckfrage (`„<Name>“ löschen?`).
    var deleteQuestionTitles: XCUIElementQuery {
        staticTexts.matching(NSPredicate(format: "label ENDSWITH 'löschen?'"))
    }

    /// Titel der Loesch-Rueckfrage zu einem Namen, wörtlich.
    func deleteQuestionTitle(_ name: String) -> XCUIElement {
        staticTexts["„\(name)“ löschen?"]
    }

    /// Text der Loesch-Rueckfrage, wörtlich.
    var deleteQuestionMessage: XCUIElement { staticTexts["Das lässt sich nicht rückgängig machen."] }

    /// Der Knopf einer Rueckfrage mit diesem Text: bevorzugt im Popover/Sheet/Alert, sonst der letzte (oberste) Treffer,
    /// der nicht der Ausgangsknopf (`excluding`) ist.
    func questionButton(_ label: String, excluding formFrame: CGRect? = nil) -> XCUIElement? {
        for container in [popovers, sheets, alerts] {
            let b = container.buttons[label].firstMatch
            if b.exists { return b }
        }
        let all = buttons.matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex.filter { $0.exists }
        let others = all.filter { b in
            guard let formFrame else { return true }
            return b.frame != formFrame
        }
        return (others.last ?? all.last)
    }

    /// Wartet bis zu `timeout` Sekunden auf eine Loesch-Rueckfrage.
    func waitForDeleteQuestion(timeout: TimeInterval = 3) -> Bool {
        deleteQuestionTitles.firstMatch.waitForExistence(timeout: timeout)
    }

    /// Tippt den Loeschen-Knopf. Erscheint eine Rueckfrage, wird deren roter Knopf "Löschen" bestaetigt und das
    /// Verschwinden der Rueckfrage abgewartet. Ohne Rueckfrage keine weitere Aktion. Gibt zurueck, ob gefragt wurde.
    @discardableResult
    func tapDeleteConfirmingIfAsked(_ first: XCUIElement, wait: TimeInterval = 3) -> Bool {
        let formFrame = first.exists ? first.frame : nil
        first.tap()
        guard waitForDeleteQuestion(timeout: wait) else { return false }
        if let confirm = questionButton("Löschen", excluding: formFrame) { confirm.tap() }
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: deleteQuestionTitles.firstMatch)
        _ = XCTWaiter().wait(for: [gone], timeout: 10)
        return true
    }

    /// Bricht eine offene Rueckfrage ab. Ab iOS 26 gibt es kein sichtbares "Abbrechen": Tipp neben die Sprechblase
    /// (`PopoverDismissRegion`), sonst "Einblendmenü schließen", sonst eine Ecke des Bildschirms.
    func dismissQuestionBubble() {
        let region = descendants(matching: .any)["PopoverDismissRegion"].firstMatch
        let byLabel = descendants(matching: .any).matching(NSPredicate(format: "label == 'Einblendmenü schließen'")).firstMatch
        if region.exists {
            region.tap()
        } else if byLabel.exists {
            byLabel.tap()
        } else {
            coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.1)).tap()
        }
    }
}
