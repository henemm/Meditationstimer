//
//  KetteKarteUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #233 (S12 Schnitt 1, Epic #160), Karte "Heute" in der geschlossenen Kette (S3, S6): Lieferung aus dem Paar
//  -> App -> Karte. Spec: DOCS/specs/features/feature-233-wirkung-gewohnheiten.md (AC-G10 bis AC-G13, AC-G21 bis AC-G23).
//  Aufruf: ./Scripts/run-uitests.sh KetteKarteUITests/<Methode>   (oder KetteKarteUITests/)
//
//  Paare: s3-handy-beim-essen-weg (challenge_create), s6-schlaf-check (tracker_create, Skala mit Notiz),
//  zusatz-s6-abendrueckblick (challenge_create, Fragen), zusatz-s6-dankbarkeit (tracker_create, Notiz).
//  Geprueft wird nur ueber Kennungen, `accessibilityValue` und Existenz; Texte werden gegen die gelieferte Datei verglichen,
//  nie gegen festen deutschen Text. Erwartung fuer Symbol: Wert (oder Beschriftung) der Kennung `challengeSymbol` = Symbol der
//  Lieferung. `challengeMoment` traegt den Wert `day` oder `evening` (Spec "Kennungswerte").
//  `startDaysAgo` wirkt erst, wenn `ChainDelivery` es anwendet (E3).
//

import XCTest

final class KetteKarteUITests: KetteUITestCase {

    private let handy = "s3-handy-beim-essen-weg.json"
    private let schlaf = "s6-schlaf-check.json"
    private let abend = "zusatz-s6-abendrueckblick.json"
    private let dankbar = "zusatz-s6-dankbarkeit.json"

    private let noteId = "challengeInlineNote"
    private let questionId = "challengeQuestionText"
    private let impulseId = "challengeImpulseText"
    private let momentId = "challengeMoment"
    private let symbolId = "challengeSymbol"

    // MARK: - Lesen

    /// Wert der Kennung als Text: `accessibilityValue`, sonst die Beschriftung.
    private func shown(_ e: XCUIElement) -> String {
        if let v = e.value as? String, !v.isEmpty { return v }
        return e.label
    }

    private func itemText(_ d: ChainDelivery.Item) -> String { itemDict(d)["text"] as? String ?? "" }

    /// Notizfeld der Skala: `answer.note` (Standard: aus).
    private func hasNote(_ d: ChainDelivery.Item) -> Bool {
        (itemDict(d)["answer"] as? [String: Any])?["note"] as? Bool ?? false
    }

    private func momentValue(_ d: ChainDelivery.Item) -> String {
        let m = inCard(d, momentId)
        XCTAssertTrue(m.waitForExistence(timeout: 10), "\(momentId) fehlt")
        return m.value as? String ?? ""
    }

    private func symbolOnCard(_ d: ChainDelivery.Item) -> String {
        let s = inCard(d, symbolId)
        XCTAssertTrue(s.waitForExistence(timeout: 10), "\(symbolId) fehlt (Kennung am Symbol der Karte)")
        return shown(s)
    }

    // MARK: - AC-G10 Notiz

    /// Verhalten: Der gelieferte Schlaf-Check (Skala, `note: true`) steht als Karte unter "Heute": Frage wie geliefert,
    /// Zahlenreihe, Notizfeld.
    func testSchlafCheckZeigtNotizfeld() throws {
        let d = try ChainDelivery(schlaf, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        let q = inCard(d, questionId)
        XCTAssertTrue(q.waitForExistence(timeout: 10), "\(questionId) fehlt")
        XCTAssertEqual(q.label, itemText(d), "Frage der Karte weicht von der Lieferung ab")
        XCTAssertTrue(inCard(d, "\(checkinScalePrefix)1").exists, "Zahlenreihe (\(checkinScalePrefix)1) fehlt")
        XCTAssertTrue(inCard(d, noteId).exists, "\(noteId) fehlt: `note: true` zeigt ein Notizfeld")
    }

    /// Verhalten: Die Variante `note-false` (Skala ohne Notiz) zeigt kein Notizfeld, die Skala bleibt.
    func testVarianteNoteFalseZeigtKeinNotizfeld() throws {
        let d = try ChainDelivery(schlaf, startDaysAgo: 0).variant("note-false")
        start(d)
        waitForCard(d)
        XCTAssertTrue(inCard(d, questionId).waitForExistence(timeout: 10), "Karte nicht geladen (\(questionId) fehlt)")
        XCTAssertTrue(inCard(d, "\(checkinScalePrefix)1").exists, "Zahlenreihe fehlt")
        XCTAssertFalse(inCard(d, noteId).exists, "\(noteId) darf bei `note: false` nicht stehen")
    }

    /// Verhalten: `answer.type note` (Dankbarkeit) zeigt die Notiz-Karte: Frage wie geliefert, Notizfeld, keine Zahlenreihe.
    func testDankbarkeitKarteMitNotiz() throws {
        let d = try ChainDelivery(dankbar, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        let q = inCard(d, questionId)
        XCTAssertTrue(q.waitForExistence(timeout: 10), "\(questionId) fehlt")
        XCTAssertEqual(q.label, itemText(d), "Frage der Karte weicht von der Lieferung ab")
        XCTAssertTrue(inCard(d, noteId).exists, "\(noteId) fehlt an der Notiz-Karte")
        XCTAssertFalse(inCard(d, "\(checkinScalePrefix)1").exists, "Notiz-Karte darf keine Zahlenreihe haben")
    }

    // MARK: - AC-G11 Symbol

    /// Verhalten: Das Symbol der Karte hat die Kennung `challengeSymbol` und zeigt das gelieferte Symbol (`tracker_create`).
    func testKarteZeigtGeliefertesSymbol() throws {
        let d = try ChainDelivery(schlaf, startDaysAgo: 0).base()
        let symbol = try XCTUnwrap(itemDict(d)["symbol"] as? String, "Lieferung traegt kein symbol")
        start(d)
        waitForCard(d)
        XCTAssertEqual(symbolOnCard(d), symbol, "Symbol der Karte weicht von der Lieferung ab")
    }

    /// Verhalten: Die Variante `symbol` an `s3-handy-beim-essen-weg` (`challenge_create`) zeigt ein anderes Symbol als die
    /// Grundfassung.
    func testVarianteSymbolAendertDieAnzeige() throws {
        let pair = try ChainDelivery(handy, startDaysAgo: 0)
        let basis = try pair.base()
        let variante = try pair.variant("symbol")
        let symbolBasis = try XCTUnwrap(itemDict(basis)["symbol"] as? String)
        let symbolVariante = try XCTUnwrap(itemDict(variante)["symbol"] as? String)
        XCTAssertNotEqual(symbolBasis, symbolVariante, "Die Variante `symbol` aendert das Symbol nicht")

        start(basis)
        waitForCard(basis)
        XCTAssertEqual(symbolOnCard(basis), symbolBasis, "Grundfassung zeigt nicht ihr Symbol")
        app.terminate()

        start(variante, reset: true)
        waitForCard(variante)
        XCTAssertEqual(symbolOnCard(variante), symbolVariante, "Variante zeigt nicht das andere Symbol")
    }

    // MARK: - AC-G12 Moment

    /// Verhalten: `moment: day` am Impuls: `challengeMoment` steht an der Karte mit Wert `day`.
    func testHandyBeimEssenWegZeigtMomentTag() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        XCTAssertEqual(momentValue(d), "day", "Wert von \(momentId) bei `moment: day`")
    }

    /// Verhalten: `moment: evening` an einer Frage: `challengeMoment` steht an der Karte mit Wert `evening`.
    func testAbendrueckblickZeigtMomentAbend() throws {
        let d = try ChainDelivery(abend, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        XCTAssertTrue(inCard(d, questionId).waitForExistence(timeout: 10), "Frage des Tages (`kind: question`) fehlt")
        XCTAssertEqual(momentValue(d), "evening", "Wert von \(momentId) bei `moment: evening`")
    }

    /// Verhalten: Die Variante `moment-evening` an S3 wechselt den Wert von `day` auf `evening`.
    func testVarianteMomentEveningAnS3() throws {
        let pair = try ChainDelivery(handy, startDaysAgo: 0)
        let basis = try pair.base()
        start(basis)
        waitForCard(basis)
        XCTAssertEqual(momentValue(basis), "day", "Grundfassung")
        app.terminate()

        let variante = try pair.variant("moment-evening")
        start(variante, reset: true)
        waitForCard(variante)
        XCTAssertEqual(momentValue(variante), "evening", "Variante moment-evening")
    }

    // MARK: - AC-G10 Fragen und Impulse (kind)

    /// Verhalten: `kind: question` zeigt die Frage des Tages (`challengeQuestionText`), die Variante `kind-impulse` zeigt
    /// stattdessen den Impuls (`challengeImpulseText`).
    func testVarianteKindImpulseZeigtImpulsText() throws {
        let pair = try ChainDelivery(abend, startDaysAgo: 0)
        let basis = try pair.base()
        start(basis)
        waitForCard(basis)
        XCTAssertTrue(inCard(basis, questionId).waitForExistence(timeout: 10), "Grundfassung: Frage des Tages fehlt")
        XCTAssertFalse(inCard(basis, impulseId).exists, "Grundfassung: Impuls darf an Frage-Tagen fehlen")
        app.terminate()

        let variante = try pair.variant("kind-impulse")
        start(variante, reset: true)
        waitForCard(variante)
        XCTAssertTrue(inCard(variante, impulseId).waitForExistence(timeout: 10), "Variante: \(impulseId) fehlt")
        XCTAssertFalse(inCard(variante, questionId).exists, "Variante: \(questionId) darf bei `kind: impulse` nicht stehen")
    }

    // MARK: - AC-G13 Beschreibung

    /// Verhalten: Vor dem Starttag (die Paare starten mit "+1", die Kette bleibt unveraendert) steht die Beschreibung auf der
    /// Karte (`challengeDescription`, Text wie geliefert).
    func testBeschreibungErscheintVorDemStarttag() throws {
        let d = try ChainDelivery(handy).base()
        start(d)
        waitForCard(d)
        let description = inCard(d, "challengeDescription")
        XCTAssertTrue(description.waitForExistence(timeout: 10), "challengeDescription fehlt vor dem Starttag")
        XCTAssertEqual(description.label, itemDict(d)["description"] as? String, "Beschreibung weicht von der Lieferung ab")
    }

    /// Verhalten: Ab dem Starttag (`startDaysAgo: 0`) ist die Beschreibung weg, der Impuls des ersten Tages steht da.
    func testBeschreibungVerschwindetAmStarttag() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        XCTAssertTrue(inCard(d, impulseId).waitForExistence(timeout: 10), "Impuls des ersten Tages fehlt (Karte nicht im Starttag)")
        XCTAssertFalse(inCard(d, "challengeDescription").exists, "challengeDescription darf ab dem Starttag nicht mehr stehen")
    }

    // MARK: - AC-G21 Neustart

    /// Verhalten: Die Karte (Schlaf-Check) uebersteht einen Neustart ohne Lieferung und ohne Reset: dieselbe Karte, dieselbe Frage.
    func testKarteUeberstehtNeustart() throws {
        let d = try ChainDelivery(schlaf, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        restart()
        waitForCard(d)
        let q = inCard(d, questionId)
        XCTAssertTrue(q.waitForExistence(timeout: 10), "\(questionId) fehlt nach dem Neustart")
        XCTAssertEqual(q.label, itemText(d), "Frage nach dem Neustart")
    }

    // MARK: - AC-G22 Aendern

    /// Verhalten: `update.delivery` in denselben Speicher: genau eine Karte, sie zeigt die geaenderte Fassung (Frage und
    /// Notizfeld wie im `update`). Die Aenderung der Datei muss sichtbar sein: Frage oder Notizfeld unterscheiden sich.
    func testUpdateAendertKarte() throws {
        let pair = try ChainDelivery(schlaf, startDaysAgo: 0)
        let vorher = try pair.base()
        let nachher = try pair.update()
        XCTAssertEqual(nachher.itemId, vorher.itemId, "update.delivery gilt derselben itemId")
        XCTAssertTrue(itemText(vorher) != itemText(nachher) || hasNote(vorher) != hasNote(nachher),
                      "Das update der Datei aendert nichts Sichtbares (Frage, Notizfeld)")

        start(vorher)
        waitForCard(vorher)
        XCTAssertEqual(inCard(vorher, questionId).label, itemText(vorher))
        XCTAssertEqual(inCard(vorher, noteId).exists, hasNote(vorher), "Notizfeld vor dem Update")
        app.terminate()

        launch(delivery: nachher, seed: nil, reset: false)
        openTab(2)
        waitForCard(nachher)
        let q = inCard(nachher, questionId)
        XCTAssertTrue(q.waitForExistence(timeout: 10), "\(questionId) fehlt nach dem Update")
        XCTAssertEqual(q.label, itemText(nachher), "Frage zeigt nicht die geaenderte Fassung")
        XCTAssertEqual(inCard(nachher, noteId).exists, hasNote(nachher), "Notizfeld nach dem Update")
        XCTAssertEqual(allCards().count, 1, "Nach dem Update darf genau eine Karte unter Heute stehen")
    }

    // MARK: - AC-G23 Zuruecknehmen

    /// Verhalten: `withdraw.delivery` in denselben Speicher: die Karte verschwindet aus "Heute", nichts bleibt geplant.
    func testWithdrawNimmtKarteAusHeute() throws {
        let pair = try ChainDelivery(schlaf, startDaysAgo: 0)
        let d = try pair.base()
        start(d)
        waitForCard(d)
        app.terminate()

        let withdraw = try pair.withdraw()
        XCTAssertEqual(withdraw.itemId, d.itemId, "withdraw.delivery gilt derselben itemId")
        launch(delivery: withdraw, seed: nil, reset: false)
        openTab(2)
        assertNothingPlanned(d)
    }
}
