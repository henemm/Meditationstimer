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

    /// Verhalten (Runde 7, tracker.answer.note): Bei gleicher Skala bestimmt allein `answer.note` das Notizfeld: die Grundfassung
    /// des Schlaf-Checks zeigt es, die Variante `note-false` nicht; die Zahlenreihe bleibt in beiden.
    func testNoteBestimmtDasNotizfeldBeiGleicherSkala() throws {
        let pair = try ChainDelivery(schlaf, startDaysAgo: 0)
        let basis = try pair.base()
        let variante = try pair.variant("note-false")
        XCTAssertTrue(hasNote(basis), "Paar: Grundfassung ohne `answer.note` true")
        XCTAssertFalse(hasNote(variante), "Paar: `note-false` ohne `answer.note` false")

        start(basis)
        waitForCard(basis)
        XCTAssertTrue(inCard(basis, questionId).waitForExistence(timeout: 10), "Karte der Grundfassung nicht geladen")
        XCTAssertTrue(inCard(basis, "\(checkinScalePrefix)1").exists, "Grundfassung: Zahlenreihe fehlt")
        XCTAssertTrue(inCard(basis, noteId).exists, "Grundfassung: \(noteId) fehlt")
        app.terminate()

        start(variante, reset: true)
        waitForCard(variante)
        XCTAssertTrue(inCard(variante, questionId).waitForExistence(timeout: 10), "Karte der Variante nicht geladen")
        XCTAssertTrue(inCard(variante, "\(checkinScalePrefix)1").exists, "Variante: Zahlenreihe fehlt")
        XCTAssertFalse(inCard(variante, noteId).exists, "Variante: \(noteId) darf bei `note: false` nicht stehen")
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

    // MARK: - Zweite rote Phase #233 (AC-G-10, AC-G-27 bis AC-G-29, AC-G-39, AC-G-41, AC-G-42)
    //
    // Neue Varianten: s3-handy-beim-essen-weg `titel-andere`, `beschreibung-andere`, `impuls-text-andere`, `nachfrage`;
    // s6-schlaf-check `text-andere`, `name-andere`, `symbol-andere`, `art-notiz`. Neu am Paar S3: `update`, `withdraw`.
    // Neuer Wert: `challengeDoneState` traegt als `accessibilityValue` die Skalenzahl.

    private let titleId = "challengeTitle"
    private let descriptionId = "challengeDescription"
    private let stufenplan = "s7-dehnen-einfuehren.json"

    /// Erster Impuls der ersten Stufe (`stages[0].content.impulses[0]`).
    private func firstImpulse(_ d: ChainDelivery.Item) -> [String: Any] {
        let stages = itemDict(d)["stages"] as? [[String: Any]] ?? []
        let content = stages.first?["content"] as? [String: Any]
        return (content?["impulses"] as? [[String: Any]])?.first ?? [:]
    }

    private func answerType(_ d: ChainDelivery.Item) -> String? {
        (itemDict(d)["answer"] as? [String: Any])?["type"] as? String
    }

    private func doneValue(_ d: ChainDelivery.Item) -> String {
        let done = inCard(d, doneStateId)
        XCTAssertTrue(done.waitForExistence(timeout: 10), "\(doneStateId) fehlt in \(cardId(d))")
        return done.value as? String ?? ""
    }

    /// Zwei Lieferungen, die sich in einem Anzeige-Text unterscheiden (AC-G-27): Grundfassung und Variante werden
    /// nacheinander gestartet; die Beschriftung der Kennung `id` muss je dem gelieferten Wert entsprechen (`read` liest ihn
    /// aus der Lieferung, kein fester Text).
    private func assertTextFollowsDelivery(_ fileName: String, variant: String, id: String, startDaysAgo: Int?,
                                           read: (ChainDelivery.Item) -> String?,
                                           file: StaticString = #filePath, line: UInt = #line) throws {
        let pair = try ChainDelivery(fileName, startDaysAgo: startDaysAgo)
        let basis = try pair.base()
        let variante = try pair.variant(variant)
        let textBasis = try XCTUnwrap(read(basis), "Grundfassung traegt die Angabe nicht", file: file, line: line)
        let textVariante = try XCTUnwrap(read(variante), "Variante \(variant) traegt die Angabe nicht", file: file, line: line)
        XCTAssertNotEqual(textBasis, textVariante, "Die Variante \(variant) aendert den Text nicht", file: file, line: line)

        for (what, d, text) in [("Grundfassung", basis, textBasis), ("Variante \(variant)", variante, textVariante)] {
            start(d, reset: true)
            waitForCard(d, file: file, line: line)
            let shownText = inCard(d, id)
            XCTAssertTrue(shownText.waitForExistence(timeout: 10), "\(what): \(id) fehlt", file: file, line: line)
            XCTAssertEqual(shownText.label, text, "\(what): \(id) zeigt nicht den gelieferten Text", file: file, line: line)
            app.terminate()
        }
    }

    // MARK: - AC-G-27 Anzeige-Texte

    /// Verhalten: Der gelieferte Titel steht auf der Karte (`challengeTitle`); die Variante `titel-andere` zeigt ihren Titel.
    func testVarianteTitelAendertDieKarte() throws {
        try assertTextFollowsDelivery(handy, variant: "titel-andere", id: titleId, startDaysAgo: 0,
                                      read: { self.itemDict($0)["title"] as? String })
    }

    /// Verhalten: Vor dem Starttag steht die gelieferte Beschreibung auf der Karte (`challengeDescription`); die Variante
    /// `beschreibung-andere` zeigt ihre Beschreibung. Ohne `startDaysAgo` bleibt der Versatz der Datei (Start morgen).
    func testVarianteBeschreibungAendertDenText() throws {
        try assertTextFollowsDelivery(handy, variant: "beschreibung-andere", id: descriptionId, startDaysAgo: nil,
                                      read: { self.itemDict($0)["description"] as? String })
    }

    /// Verhalten: Am ersten Tag steht der gelieferte Impuls auf der Karte (`challengeImpulseText`); die Variante
    /// `impuls-text-andere` zeigt ihren Impuls.
    func testVarianteImpulsTextAendertDieAnzeige() throws {
        try assertTextFollowsDelivery(handy, variant: "impuls-text-andere", id: impulseId, startDaysAgo: 0,
                                      read: { self.firstImpulse($0)["text"] as? String })
    }

    /// Verhalten: Die gelieferte Frage steht auf der Karte des Schlaf-Checks (`challengeQuestionText`); die Variante
    /// `text-andere` zeigt ihre Frage.
    func testVarianteFrageTextAendertDieKarte() throws {
        try assertTextFollowsDelivery(schlaf, variant: "text-andere", id: questionId, startDaysAgo: 0,
                                      read: { self.itemDict($0)["text"] as? String })
    }

    /// Verhalten: Nach einer Antwort steht der Schlaf-Check im Kalender-Tagesblatt von heute als Zeile
    /// (`dayDetail.habitRow.<uuid>`) mit dem gelieferten Namen; die Variante `name-andere` zeigt dort ihren Namen.
    /// Der Name wird ueber den gelieferten Text in der Zeile gefunden (O15), nicht ueber festen Text.
    func testVarianteNameAendertDenZeilennamenImTagesblatt() throws {
        let pair = try ChainDelivery(schlaf, startDaysAgo: 0)
        let basis = try pair.base()
        let variante = try pair.variant("name-andere")
        let nameBasis = try XCTUnwrap(itemDict(basis)["name"] as? String, "Grundfassung traegt keinen name")
        let nameVariante = try XCTUnwrap(itemDict(variante)["name"] as? String, "Variante name-andere traegt keinen name")
        XCTAssertNotEqual(nameBasis, nameVariante, "Die Variante name-andere aendert den Namen nicht")

        for (what, d, name) in [("Grundfassung", basis, nameBasis), ("Variante name-andere", variante, nameVariante)] {
            start(d, reset: true)
            waitForCard(d)
            enterScale(d, 4)
            openCalendarToday()
            let rows = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'dayDetail.habitRow.'"))
            XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 10), "\(what): keine Zeile dayDetail.habitRow.* im Tagesblatt")
            let inRow = rows.descendants(matching: .any).matching(NSPredicate(format: "label == %@", name)).firstMatch
            let rowItself = rows.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
            XCTAssertTrue(inRow.waitForExistence(timeout: 5) || rowItself.exists,
                          "\(what): die Zeile im Tagesblatt traegt nicht den gelieferten Namen '\(name)'")
            app.terminate()
        }
    }

    // MARK: - AC-G-28 Symbol bei tracker_create

    /// Verhalten: Das Symbol der Karte eines Karten-Trackers folgt der Lieferung: Grundfassung und Variante `symbol-andere`
    /// des Schlaf-Checks zeigen je ihr Symbol (`challengeSymbol`).
    func testVarianteSymbolSchlafCheckAendertDieKarte() throws {
        let pair = try ChainDelivery(schlaf, startDaysAgo: 0)
        let basis = try pair.base()
        let variante = try pair.variant("symbol-andere")
        let symbolBasis = try XCTUnwrap(itemDict(basis)["symbol"] as? String, "Grundfassung traegt kein symbol")
        let symbolVariante = try XCTUnwrap(itemDict(variante)["symbol"] as? String, "Variante symbol-andere traegt kein symbol")
        XCTAssertNotEqual(symbolBasis, symbolVariante, "Die Variante symbol-andere aendert das Symbol nicht")

        start(basis)
        waitForCard(basis)
        XCTAssertEqual(symbolOnCard(basis), symbolBasis, "Grundfassung zeigt nicht ihr Symbol")
        app.terminate()

        start(variante, reset: true)
        waitForCard(variante)
        XCTAssertEqual(symbolOnCard(variante), symbolVariante, "Variante zeigt nicht das andere Symbol")
    }

    // MARK: - AC-G-29 Nachfrage

    /// Verhalten: Ohne Nachfrage hat das Blatt zum Abschliessen keine Ueberschrift (`challengeSheetQuestion` fehlt); die
    /// Variante `nachfrage` zeigt dort die gelieferte Nachfrage.
    func testVarianteNachfrageZeigtUeberschriftImBlatt() throws {
        let pair = try ChainDelivery(handy, startDaysAgo: 0)
        let basis = try pair.base()
        let variante = try pair.variant("nachfrage")
        XCTAssertNil(firstImpulse(basis)["question"], "Die Grundfassung darf am ersten Impuls keine Nachfrage tragen")
        let question = try XCTUnwrap(firstImpulse(variante)["question"] as? String, "Variante nachfrage traegt keine question")

        start(basis)
        waitForCard(basis)
        openCompleteSheet(basis)
        XCTAssertFalse(el(sheetQuestionId).exists, "Grundfassung: \(sheetQuestionId) darf ohne Nachfrage nicht stehen")
        app.terminate()

        start(variante, reset: true)
        waitForCard(variante)
        openCompleteSheet(variante)
        let heading = el(sheetQuestionId)
        XCTAssertTrue(heading.waitForExistence(timeout: 10), "Variante: \(sheetQuestionId) fehlt im Blatt")
        XCTAssertEqual(heading.label, question, "Variante: Ueberschrift im Blatt ist nicht die gelieferte Nachfrage")
    }

    // MARK: - AC-G-41 S3: Aendern, Zuruecknehmen, Neustart

    /// Verhalten: `update.delivery` von S3 in denselben Speicher: genau eine Karte, `challengeTitle` traegt den neuen Titel.
    func testHandyBeimEssenWegUpdateAendertTitel() throws {
        let pair = try ChainDelivery(handy, startDaysAgo: 0)
        let nachher = try pair.update()
        let vorher = try pair.base()
        XCTAssertEqual(nachher.itemId, vorher.itemId, "update.delivery gilt derselben itemId")
        let titelVorher = try XCTUnwrap(itemDict(vorher)["title"] as? String)
        let titelNachher = try XCTUnwrap(itemDict(nachher)["title"] as? String, "update.delivery traegt keinen title")
        XCTAssertNotEqual(titelVorher, titelNachher, "Das update der Datei aendert den Titel nicht")

        start(vorher)
        waitForCard(vorher)
        XCTAssertTrue(inCard(vorher, titleId).waitForExistence(timeout: 10), "\(titleId) fehlt")
        XCTAssertEqual(inCard(vorher, titleId).label, titelVorher, "Titel vor dem Update")
        app.terminate()

        launch(delivery: nachher, seed: nil, reset: false)
        openTab(2)
        waitForCard(nachher)
        let title = inCard(nachher, titleId)
        XCTAssertTrue(title.waitForExistence(timeout: 10), "\(titleId) fehlt nach dem Update")
        XCTAssertEqual(title.label, titelNachher, "Titel zeigt nicht die geaenderte Fassung")
        XCTAssertEqual(allCards().count, 1, "Nach dem Update darf genau eine Karte unter Heute stehen")
    }

    /// Verhalten: `withdraw.delivery` von S3 in denselben Speicher: die Karte verschwindet aus "Heute", nichts bleibt geplant.
    func testHandyBeimEssenWegWithdrawNimmtKarteAusHeute() throws {
        let pair = try ChainDelivery(handy, startDaysAgo: 0)
        let withdraw = try pair.withdraw()
        let d = try pair.base()
        XCTAssertEqual(withdraw.itemId, d.itemId, "withdraw.delivery gilt derselben itemId")
        start(d)
        waitForCard(d)
        app.terminate()

        launch(delivery: withdraw, seed: nil, reset: false)
        openTab(2)
        assertNothingPlanned(d)
    }

    /// Verhalten: Der ueber das Blatt abgeschlossene Tag von S3 uebersteht einen Neustart ohne Lieferung und ohne Reset:
    /// `challengeDoneState` bleibt, der Knopf zum Abschliessen kommt nicht zurueck.
    func testHandyBeimEssenWegUeberstehtNeustart() throws {
        let d = try ChainDelivery(handy, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        completeDayViaSheet(d)
        restart()
        waitForCard(d)
        XCTAssertTrue(inCard(d, doneStateId).waitForExistence(timeout: 10), "\(doneStateId) fehlt nach dem Neustart")
        XCTAssertFalse(inCard(d, completeButtonId).exists, "\(completeButtonId) darf nach dem Neustart nicht wieder stehen")
    }

    // MARK: - AC-G-42 Antwort uebersteht den Neustart

    /// Verhalten: Die Antwort 4 auf der Skala des Schlaf-Checks steht nach dem Abschliessen an der Karte (`challengeDoneState`
    /// mit Wert `4`) und uebersteht einen Neustart ohne Lieferung und ohne Reset.
    func testSchlafCheckAntwortUeberstehtNeustart() throws {
        let d = try ChainDelivery(schlaf, startDaysAgo: 0).base()
        start(d)
        waitForCard(d)
        enterScale(d, 4)
        XCTAssertEqual(doneValue(d), "4", "Wert von \(doneStateId) nach der Antwort 4")
        restart()
        waitForCard(d)
        XCTAssertEqual(doneValue(d), "4", "Wert von \(doneStateId) nach dem Neustart")
    }

    // MARK: - AC-G-10 Antwortart an zwei Lieferungen

    /// Verhalten: Die Grundfassung des Schlaf-Checks (Skala) zeigt die Zahlenreihe; die Variante `art-notiz`
    /// (`answer.type note`) zeigt die Notiz-Karte: gleiche Frage, Notizfeld, keine Zahlenreihe.
    func testVarianteArtNotizZeigtKeineSkala() throws {
        let pair = try ChainDelivery(schlaf, startDaysAgo: 0)
        let basis = try pair.base()
        let variante = try pair.variant("art-notiz")
        XCTAssertEqual(answerType(basis), "scale", "Die Grundfassung muss eine Skala sein")
        XCTAssertEqual(answerType(variante), "note", "Die Variante art-notiz muss die Antwortart note tragen")

        start(basis)
        waitForCard(basis)
        XCTAssertTrue(inCard(basis, "\(checkinScalePrefix)1").waitForExistence(timeout: 10), "Grundfassung: Zahlenreihe fehlt")
        app.terminate()

        start(variante, reset: true)
        waitForCard(variante)
        let q = inCard(variante, questionId)
        XCTAssertTrue(q.waitForExistence(timeout: 10), "Variante: \(questionId) fehlt")
        XCTAssertEqual(q.label, itemText(variante), "Variante: Frage weicht von der Lieferung ab")
        XCTAssertTrue(inCard(variante, noteId).exists, "Variante: \(noteId) fehlt an der Notiz-Karte")
        let scales = card(variante).descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", checkinScalePrefix))
        XCTAssertEqual(scales.count, 0, "Variante: die Notiz-Karte darf keine Zahlenreihe haben")
    }

    // MARK: - AC-G-39 Aufraeumen im Aufbau

    /// Verhalten: Bleibt nach einem abgebrochenen Lauf eine Challenge aus einem Paar liegen (Lieferung ohne Abbau), raeumt der
    /// Aufbau des naechsten Tests sie ab (Ruecknahme und seit #229 Runde 4 auch `uitest-reset-store`): Der naechste Start ohne
    /// Lieferung zeigt die Karte nicht mehr.
    /// Der abgebrochene Lauf wird nachgestellt, indem die Lieferung am Abbau-Merker der Klasse vorbei gestartet wird.
    /// Damit ein roter Lauf nichts liegen laesst, nimmt der Test die Challenge am Ende selbst zurueck (`withdraw.delivery`
    /// des Paares) und wertet erst danach aus.
    func testAufbauRaeumtLiegengebliebenePaarKennungenAuf() throws {
        let pair = try ChainDelivery(stufenplan, startDaysAgo: 0)
        let d = try pair.base()
        let withdraw = try pair.withdraw()

        // 1. Abgebrochener Lauf: Lieferung kommt an, kein Abbau.
        app.launchArguments = ["enable-testing", "uitest-disk-store", "uitest-reset-store", "uitest-claude-apply"]
        app.launchEnvironment = ["UITEST_CLAUDE_DELIVERY": d.json]
        app.launch()
        openTab(2)
        let delivered = card(d).waitForExistence(timeout: 20)
        app.terminate()

        // 2. Naechster Test: Aufbau, dann Start ohne Lieferung.
        try setUpWithError()
        start(nil)
        let leftOver = card(d).waitForExistence(timeout: 8)
        app.terminate()

        // 3. Eigenes Aufraeumen (auch im roten Fall), dann auswerten.
        launch(delivery: withdraw, seed: nil, reset: true)
        _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
        app.terminate()

        XCTAssertTrue(delivered, "Vorbedingung: Karte \(cardId(d)) fehlt nach der Lieferung")
        XCTAssertFalse(leftOver, "Der Aufbau raeumt nicht auf: Karte \(cardId(d)) aus dem abgebrochenen Lauf steht noch unter Heute")
    }
}
