//
//  KetteStufenplanUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #233 (S12 Schnitt 1, Epic #160), Stufenplan S7 ("Dehnen einfuehren" u. a.) in der geschlossenen Kette:
//  Lieferung aus dem Paar -> App -> Karte unter "Heute".
//  Spec: DOCS/specs/features/feature-233-wirkung-gewohnheiten.md (AC-G14, AC-G21, AC-G22, AC-G23).
//  Aufruf: ./Scripts/run-uitests.sh KetteStufenplanUITests/<Methode>   (oder KetteStufenplanUITests/)
//
//  LIEFERPROBE (Projektregel "Lieferprobe zuerst", Schritt 1): `testStufe1Von3AusDerKette` speist das `delivery` von
//  `s7-dehnen-einfuehren.json` ein (Inhalt, der ueber die Kette noch nie lief). Rot, solange das Paar kein `delivery` traegt.
//  Geprueft wird der Wert von `challengeDayLabel` (`<stage>/<count> <dayInStage>/<stageLength>`), nie deutscher Text.
//  `startDaysAgo` wirkt erst, wenn `ChainDelivery` es anwendet (E3); bis dahin bleibt der Versatz der Datei.
//

import XCTest

final class KetteStufenplanUITests: KetteUITestCase {

    private let dehnen = "s7-dehnen-einfuehren.json"

    // MARK: - Aus der Lieferung abgeleitete Erwartung (kein fester Text)

    /// Erwarteter Wert von `challengeDayLabel` am ersten Tag des Plans: `1/<Stufenzahl> 1/<Tage der ersten Stufe>`.
    private func firstDayValue(_ d: ChainDelivery.Item) -> String {
        let stages = itemDict(d)["stages"] as? [[String: Any]] ?? []
        return "1/\(stages.count) 1/\(stages.first?["days"] as? Int ?? -1)"
    }

    /// Impuls des ersten Tages der ersten Stufe.
    private func firstImpulse(_ d: ChainDelivery.Item) -> String {
        let stages = itemDict(d)["stages"] as? [[String: Any]] ?? []
        let content = stages.first?["content"] as? [String: Any]
        let impulses = content?["impulses"] as? [[String: Any]] ?? []
        return impulses.first?["text"] as? String ?? ""
    }

    // MARK: - AC-G14 (Lieferprobe)

    /// Verhalten (Lieferprobe, erster roter UI-Test): "Dehnen einfuehren" (drei Stufen, nie ueber die Kette gelaufen) laeuft
    /// ohne Zutun: "Heute" zeigt die Karte am ersten Tag mit Stufe 1 von 3, Tag 1 von 3 (Wert `1/3 1/3`),
    /// dem gelieferten Titel und dem Impuls des ersten Tages.
    func testStufe1Von3AusDerKette() throws {
        let d = try ChainDelivery(dehnen, startDaysAgo: 0).base()
        start(d)
        assertDayLabel(d, "1/3 1/3")
        let title = inCard(d, "challengeTitle")
        XCTAssertTrue(title.waitForExistence(timeout: 10), "challengeTitle fehlt")
        XCTAssertEqual(title.label, itemDict(d)["title"] as? String, "Titel der Karte weicht von der Lieferung ab")
        let impulse = inCard(d, "challengeImpulseText")
        XCTAssertTrue(impulse.waitForExistence(timeout: 10), "Impuls des ersten Tages fehlt")
        XCTAssertEqual(impulse.label, firstImpulse(d), "Impuls des ersten Tages weicht von der Lieferung ab")
    }

    /// Verhalten: Am 4. Tag (Start vor 3 Tagen) beginnt Stufe 2 von 3, Tag 1 von 4 (Wert `2/3 1/4`).
    func testStufe2NachDreiTagen() throws {
        let d = try ChainDelivery(dehnen, startDaysAgo: 3).base()
        start(d)
        assertDayLabel(d, "2/3 1/4")
    }

    /// Verhalten: Am letzten Tag der letzten Stufe (Start vor 13 Tagen) steht Stufe 3 von 3, Tag 7 von 7 (Wert `3/3 7/7`).
    func testLetzterTagDerLetztenStufe() throws {
        let d = try ChainDelivery(dehnen, startDaysAgo: 13).base()
        start(d)
        assertDayLabel(d, "3/3 7/7")
    }

    /// Verhalten: Die Variante `stufen-zwei` (zwei Stufen) zeigt am ersten Tag `1/2 1/3`.
    func testVarianteStufenzahlZwei() throws {
        let d = try ChainDelivery(dehnen, startDaysAgo: 0).variant("stufen-zwei")
        start(d)
        assertDayLabel(d, "1/2 1/3")
    }

    /// Verhalten: Die zwei neuen S7-Paare laufen ebenfalls ohne Zutun und zeigen am ersten Tag Stufe 1 von 3
    /// (Wert beginnt mit `1/3 `, danach Tag 1 von der Laenge der ersten Stufe).
    func testZusatzPaareS7ZeigenStufe1Von3() throws {
        for name in ["zusatz-s7-meditation-einueben.json", "zusatz-s7-abendroutine.json"] {
            let d = try ChainDelivery(name, startDaysAgo: 0).base()
            start(d, reset: true)
            waitForCard(d)
            let value = dayLabelValue(d)
            XCTAssertTrue(value.hasPrefix("1/3 1/"), "\(name): \(dayLabelId) ist '\(value)', erwartet '1/3 1/<Tage>'")
            XCTAssertEqual(value, firstDayValue(d), "\(name): Wert passt nicht zu den gelieferten Stufen")
            app.terminate()
        }
    }

    // MARK: - AC-G21 Neustart

    /// Verhalten (AC-4 aus #229): Der Stufenplan uebersteht einen Neustart der App ohne Lieferung und ohne Reset:
    /// dieselbe Karte, derselbe Wert (`2/3 1/4`).
    func testStufenplanUeberstehtNeustart() throws {
        let d = try ChainDelivery(dehnen, startDaysAgo: 3).base()
        start(d)
        assertDayLabel(d, "2/3 1/4")
        restart()
        assertDayLabel(d, "2/3 1/4")
    }

    // MARK: - AC-G22 Aendern

    /// Verhalten (AC-6): `update.delivery` in denselben Speicher: es steht genau eine Karte da, und sie zeigt die geaenderte
    /// Fassung (Stufenzahl und Laenge der ersten Stufe sowie Impuls des ersten Tages wie im `update`). Die Aenderung der Datei
    /// muss sichtbar sein: Erwartung vor und nach dem Update unterscheiden sich.
    func testUpdateAendertStufenplan() throws {
        let pair = try ChainDelivery(dehnen, startDaysAgo: 0)
        let vorher = try pair.base()
        let nachher = try pair.update()
        XCTAssertEqual(nachher.itemId, vorher.itemId, "update.delivery gilt derselben itemId")
        XCTAssertTrue(firstDayValue(vorher) != firstDayValue(nachher) || firstImpulse(vorher) != firstImpulse(nachher),
                      "Das update der Datei aendert nichts Sichtbares (Stufenzahl, erste Stufe, erster Impuls)")

        start(vorher)
        assertDayLabel(vorher, firstDayValue(vorher))
        app.terminate()

        launch(delivery: nachher, seed: nil, reset: false)
        openTab(2)
        assertDayLabel(nachher, firstDayValue(nachher))
        let impulse = inCard(nachher, "challengeImpulseText")
        XCTAssertTrue(impulse.waitForExistence(timeout: 10), "Impuls fehlt nach dem Update")
        XCTAssertEqual(impulse.label, firstImpulse(nachher), "Impuls zeigt nicht die geaenderte Fassung")
        XCTAssertEqual(allCards().count, 1, "Nach dem Update darf genau eine Karte unter Heute stehen")
    }

    // MARK: - AC-G23 Zuruecknehmen

    /// Verhalten (AC-6): `withdraw.delivery` in denselben Speicher: die Karte verschwindet aus "Heute", nichts bleibt
    /// geplant (keine Karte, keine Stufe, kein Impuls).
    func testWithdrawNimmtStufenplanAusHeute() throws {
        let pair = try ChainDelivery(dehnen, startDaysAgo: 0)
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

    // MARK: - Zweite rote Phase #233 (AC-G-30, AC-G-43)

    /// Verhalten (AC-G-30): Die Variante `stufen-sechs` (sechs Stufen, Obergrenze) zeigt am ersten Tag Stufe 1 von 6,
    /// Tag 1 von der Laenge der ersten Stufe (Wert `1/6 1/<Tage>`; die Tage kommen aus `stages[0].days` der Lieferung).
    func testVarianteStufenSechsZeigtSechsStufen() throws {
        let d = try ChainDelivery(dehnen, startDaysAgo: 0).variant("stufen-sechs")
        let stages = itemDict(d)["stages"] as? [[String: Any]] ?? []
        XCTAssertEqual(stages.count, 6, "Die Variante stufen-sechs muss sechs Stufen tragen")
        let days = try XCTUnwrap(stages.first?["days"] as? Int, "Variante stufen-sechs: erste Stufe ohne days")
        start(d)
        assertDayLabel(d, "1/6 1/\(days)")
    }

    /// Verhalten (AC-G-43): Tag 1 des Stufenplans wird ueber das Blatt abgeschlossen; nach einem Neustart ohne Lieferung
    /// und ohne Reset bleibt der Tag erledigt (`challengeDoneState`), und `challengeDayLabel` zeigt denselben Wert.
    func testStufenplanTagAbschlussUeberstehtNeustart() throws {
        let d = try ChainDelivery(dehnen, startDaysAgo: 0).base()
        start(d)
        assertDayLabel(d, firstDayValue(d))
        completeDayViaSheet(d)
        assertDayLabel(d, firstDayValue(d))
        restart()
        waitForCard(d)
        XCTAssertTrue(inCard(d, doneStateId).waitForExistence(timeout: 10), "\(doneStateId) fehlt nach dem Neustart")
        XCTAssertFalse(inCard(d, completeButtonId).exists, "\(completeButtonId) darf nach dem Neustart nicht wieder stehen")
        assertDayLabel(d, firstDayValue(d))
    }
}
