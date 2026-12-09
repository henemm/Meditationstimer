//
//  ChallengeStufenUITests.swift
//  LeanHealthTimerUITests
//
//  #175 (S7/11): Stufen nacheinander auf der Karte "Heute". Spec: DOCS/specs/features/feature-175-karte-stufen.md
//  (AC-1, AC-2, AC-3, AC-7). TDD RED #233 (zweite rote Phase, AC-G-39, AC-G-46): auf die Kette umgehaengt.
//  Aufruf: ./Scripts/run-uitests.sh ChallengeStufenUITests/<Methode>
//
//  Lieferprobe: Jede Lieferung kommt ueber `ChainDelivery` aus einem Paar unter Contracts/deliveries/vertrag/
//  (`s7-dehnen-einfuehren`, `s8-meditation-einueben`), Start vor n Tagen in Geraetezeit, eingespeist per
//  `uitest-claude-apply`. Geprueft wird ueber Kennungen und den Wert von `challengeDayLabel`
//  (`<stage>/<count> <dayInStage>/<stageLength>`), nie ueber Text der App; keine Sprache erzwungen.
//

import XCTest

final class ChallengeStufenUITests: KetteUITestCase {

    private let dehnen = "s7-dehnen-einfuehren.json"          // drei Impuls-Stufen (3, 4, 7 Tage)
    private let meditation = "s8-meditation-einueben.json"    // drei Stufen (7, 7, 14 Tage)

    /// Tage je Stufe der Lieferung (`stages[].days`).
    private func stageDays(_ d: ChainDelivery.Item) -> [Int] {
        (itemDict(d)["stages"] as? [[String: Any]] ?? []).compactMap { $0["days"] as? Int }
    }

    /// Text des ersten Impulses der ersten Stufe (`stages[0].content.impulses[0].text`).
    private func firstImpulseText(_ d: ChainDelivery.Item) -> String? {
        let first = (itemDict(d)["stages"] as? [[String: Any]])?.first
        let impulses = (first?["content"] as? [String: Any])?["impulses"] as? [[String: Any]]
        return impulses?.first?["text"] as? String
    }

    // MARK: - AC-1 (Lieferprobe, erster roter Test)

    /// Verhalten: Die Lieferung "Dehnen einfuehren" (drei Stufen) laeuft ohne Zutun: "Heute" zeigt die Karte mit
    /// Stufe 1 von 3, Tag 1 von 3 und dem gelieferten Impuls des ersten Tages.
    func testDehnenEinfuehrenZeigtStufeEinsVonDrei() throws {
        let d = try ChainDelivery(dehnen, startDaysAgo: 0).base()
        XCTAssertEqual(stageDays(d), [3, 4, 7], "Das Paar muss drei Stufen mit 3, 4 und 7 Tagen tragen")
        let text = try XCTUnwrap(firstImpulseText(d), "Das Paar traegt keinen Impuls fuer den ersten Tag")
        start(d)
        assertDayLabel(d, "1/3 1/3")
        let impulse = inCard(d, "challengeImpulseText")
        XCTAssertTrue(impulse.waitForExistence(timeout: 10), "Impuls des ersten Tages fehlt")
        XCTAssertEqual(impulse.label, text, "Impuls des ersten Tages weicht von der Lieferung ab")
    }

    // MARK: - AC-2

    /// Verhalten: Am 4. Tag (Start vor 3 Tagen) beginnt Stufe 2 von 3, Tag 1 von 4.
    func testStufeZweiAmVierenTag() throws {
        let d = try ChainDelivery(dehnen, startDaysAgo: 3).base()
        XCTAssertEqual(stageDays(d), [3, 4, 7], "Das Paar muss drei Stufen mit 3, 4 und 7 Tagen tragen")
        start(d)
        assertDayLabel(d, "2/3 1/4")
    }

    // MARK: - AC-3

    /// Verhalten: "Meditation einueben" (7/7/14 Tage) zeigt am 8. Tag Stufe 2 von 3, Tag 1 von 7.
    func testMeditationEinuebenAmAchtenTag() throws {
        let d = try ChainDelivery(meditation, startDaysAgo: 7).base()
        XCTAssertEqual(stageDays(d), [7, 7, 14], "Das Paar muss drei Stufen mit 7, 7 und 14 Tagen tragen")
        start(d)
        assertDayLabel(d, "2/3 1/7")
    }

    // MARK: - AC-7

    /// Verhalten: In Stufe 2 hat das Menue der Karte nur den Eintrag "beenden" (keine Stufen anlegen oder aendern);
    /// nach dem Beenden ist die Karte aus "Heute" verschwunden und steht nicht in der Gewohnheitsleiste.
    func testChallengeInStufeZweiBeenden() throws {
        let d = try ChainDelivery(dehnen, startDaysAgo: 3).base()
        start(d)
        assertDayLabel(d, "2/3 1/4")

        openChallengeMenu(d)
        XCTAssertEqual(openMenuEntryCount(containing: challengeMenuEndId(d)), 1,
                       "Menue darf genau einen Eintrag haben (kein Anlegen oder Aendern von Stufen)")
        el(challengeMenuEndId(d)).tap()
        let confirm = el(challengeEndConfirmId(d))
        XCTAssertTrue(confirm.waitForExistence(timeout: 10), "Roter Knopf der Rueckfrage fehlt (\(challengeEndConfirmId(d)))")
        confirm.tap()
        XCTAssertTrue(waitUntilGone(card(d)), "Karte muss nach dem Beenden weg sein")

        assertNotInHabitStrip(d)
    }
}
