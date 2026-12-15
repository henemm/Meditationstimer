//
//  ChallengeBreiteUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #286: Lange Stufenplaene passen auf "Heute" in den Bildschirm. Lieferung aus dem Paar zusatz-s8-noalc (30 Tage in
//  einer Stufe), fuer 7/24/25/90 Tage ersetzt nur `items[0].stages[0].days` im JSON der Lieferung.
//  Spec: DOCS/specs/bugfix/fix-286-stufenplan-breite.md (AC-1 bis AC-6).
//  Geprueft wird ueber Kennungen und Rahmen (`challengeDots`, `challengeTitle`, `challengeMenu_<itemId>`), nie ueber Text.
//  Die festen Masse gelten nur fuer das iPhone 17 Pro (Fensterbreite 402 pt).
//  Aufruf: ./Scripts/run-uitests.sh ChallengeBreiteUITests/<Methode>   (oder ChallengeBreiteUITests/)
//

import XCTest

final class ChallengeBreiteUITests: KetteUITestCase {

    private let paar = "zusatz-s8-noalc.json"
    private let toleranzLage: CGFloat = 0.5
    private let toleranzMass: CGFloat = 1

    // MARK: - Lieferung

    /// Lieferung des Paares, Start vor 3 Tagen, App-Uhr fest; `tage` ersetzt nur `items[0].stages[0].days`.
    private func plan(tage: Int?) throws -> ChainDelivery.Item {
        festeUhr = FesteUhr.gestern2000
        let basis = try ChainDelivery(paar, startDaysAgo: 3).base()
        guard let tage else { return basis }
        guard let data = basis.json.data(using: .utf8),
              var root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              var items = root["items"] as? [[String: Any]], !items.isEmpty,
              var stages = items[0]["stages"] as? [[String: Any]] else {
            throw ChainError("\(paar): Struktur items[0].stages nicht lesbar")
        }
        guard stages.count == 1, stages[0]["days"] as? Int == 30 else {
            throw ChainError("\(paar): erwartet genau eine Stufe mit 30 Tagen, gefunden \(stages.count) Stufe(n), days=\(String(describing: stages.first?["days"]))")
        }
        stages[0]["days"] = tage
        items[0]["stages"] = stages
        root["items"] = items
        let neu = try JSONSerialization.data(withJSONObject: root)
        return ChainDelivery.Item(json: String(decoding: neu, as: UTF8.self), itemId: basis.itemId,
                                  withdrawalJSON: basis.withdrawalJSON)
    }

    /// Startet mit der Lieferung und wartet auf die Karte.
    private func zeige(tage: Int?) throws -> ChainDelivery.Item {
        let d = try plan(tage: tage)
        start(d)
        waitForCard(d)
        return d
    }

    // MARK: - Pruefhelfer

    private var fenster: CGRect { app.windows.firstMatch.frame }

    private func pruefeFensterbreite(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(fenster.width, 402, "Feste Masse gelten nur fuer das iPhone 17 Pro (Fensterbreite 402 pt)", file: file, line: line)
    }

    private func imBildschirm(_ element: XCUIElement, _ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let f = element.frame
        let w = fenster
        XCTAssertTrue(element.exists, "\(name) fehlt", file: file, line: line)
        XCTAssertTrue(f.minX >= w.minX - toleranzLage && f.maxX <= w.maxX + toleranzLage,
                      "\(name) liegt nicht im Bildschirm: Rahmen \(f), Fenster \(w)", file: file, line: line)
    }

    private func masse(_ element: XCUIElement, breite: CGFloat, hoehe: CGFloat, _ name: String,
                       file: StaticString = #filePath, line: UInt = #line) {
        let f = element.frame
        XCTAssertTrue(element.exists, "\(name) fehlt", file: file, line: line)
        XCTAssertEqual(f.width, breite, accuracy: toleranzMass, "\(name): Breite, Rahmen \(f)", file: file, line: line)
        XCTAssertEqual(f.height, hoehe, accuracy: toleranzMass, "\(name): Hoehe, Rahmen \(f)", file: file, line: line)
    }

    // MARK: - Tests

    /// Verhalten (AC-1): Bei einem Plan mit 30 Tagen liegen Karte, Titel, Punkte und Menue "..." innerhalb der Bildschirmbreite.
    func testDreissigTageKarteUndInhalteImBildschirm() throws {
        continueAfterFailure = true
        let d = try zeige(tage: nil)
        imBildschirm(card(d), "Karte")
        imBildschirm(inCard(d, "challengeTitle"), "Titel")
        imBildschirm(inCard(d, "challengeDots"), "Punkte")
        imBildschirm(inCard(d, challengeMenuId(d)), "Menue")
    }

    /// Verhalten (AC-2): Waagerechtes Wischen nach links und rechts verschiebt die Karte nicht. Schon vor dem Fix gruen (die
    /// Seite war mittig zu breit, rollte aber nicht seitlich); Gegenprobe: derselbe Zug senkrecht bewegt die Karte.
    func testDreissigTageWaagerechtesWischenVerschiebtKarteNicht() throws {
        let d = try zeige(tage: nil)
        if app.healthSheetCoversApp { app.dismissHealthSheetIfAny() }
        let w = fenster
        let vorher = card(d).frame.minX
        let hoehe = (card(d).frame.midY - w.minY) / w.height
        func zug(von: CGFloat, nach: CGFloat) {
            let a = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: von, dy: hoehe))
            let b = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: nach, dy: hoehe))
            a.press(forDuration: 0.1, thenDragTo: b)
        }
        zug(von: 0.8, nach: 0.2)
        let nachLinks = card(d).frame.minX
        XCTAssertEqual(nachLinks, vorher, accuracy: toleranzLage, "Karte wandert nach dem Wischen nach links: vorher \(vorher), nachher \(nachLinks)")
        zug(von: 0.2, nach: 0.8)
        let nachRechts = card(d).frame.minX
        XCTAssertEqual(nachRechts, vorher, accuracy: toleranzLage, "Karte wandert nach dem Wischen nach rechts: vorher \(vorher), nachher \(nachRechts)")
        let oben = card(d).frame.minY
        let start = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
        start.press(forDuration: 0.1, thenDragTo: app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)))
        let nachOben = card(d).frame.minY
        XCTAssertLessThan(nachOben, oben - 20, "Gegenprobe: der Zug bewegt die Seite auch senkrecht nicht (\(oben) -> \(nachOben)), der Test misst nichts")
    }

    /// Verhalten (AC-3): 90 Tage: Karte im Bildschirm, Punkte in sechs Zeilen zu 15 (204 x 78 pt).
    func testNeunzigTageKarteImBildschirmPunkteInSechsZeilen() throws {
        let d = try zeige(tage: 90)
        pruefeFensterbreite()
        imBildschirm(card(d), "Karte")
        masse(inCard(d, "challengeDots"), breite: 204, hoehe: 78, "Punktegruppe 90 Tage")
    }

    /// Verhalten (AC-4): 7 Tage: Punkte in einer Zeile wie bisher (92 x 8 pt).
    func testSiebenTagePunkteInEinerZeile() throws {
        let d = try zeige(tage: 7)
        pruefeFensterbreite()
        masse(inCard(d, "challengeDots"), breite: 92, hoehe: 8, "Punktegruppe 7 Tage")
    }

    /// Verhalten (AC-4): 24 Tage: Punkte noch in einer Zeile wie bisher (330 x 8 pt).
    func testVierundzwanzigTagePunkteInEinerZeile() throws {
        let d = try zeige(tage: 24)
        pruefeFensterbreite()
        masse(inCard(d, "challengeDots"), breite: 330, hoehe: 8, "Punktegruppe 24 Tage")
    }

    /// Verhalten (AC-5): 25 Tage: Punkte in zwei Zeilen (15 und 10, 204 x 22 pt), Karte im Bildschirm.
    func testFuenfundzwanzigTagePunkteInZweiZeilenKarteImBildschirm() throws {
        let d = try zeige(tage: 25)
        pruefeFensterbreite()
        imBildschirm(card(d), "Karte")
        masse(inCard(d, "challengeDots"), breite: 204, hoehe: 22, "Punktegruppe 25 Tage")
    }

    /// Verhalten (AC-6): 30 Tage, Start vor 3 Tagen, nichts erfuellt: Pruefwert je Tag unveraendert, "o" am heutigen Tag.
    func testDreissigTagePruefwertJeTagUnveraendert() throws {
        let d = try zeige(tage: nil)
        let punkte = inCard(d, "challengeDots")
        XCTAssertTrue(punkte.waitForExistence(timeout: 10), "challengeDots fehlt in \(cardId(d))")
        XCTAssertEqual(punkte.value as? String, "---o" + String(repeating: "-", count: 26), "Wert von challengeDots")
    }
}
