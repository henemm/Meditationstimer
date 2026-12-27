//
//  ChallengeFrageUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #380 (Epic #44): Frage bei ausgelassenem Tag einer Impuls-Challenge in der Karte "Heute" (Variante A).
//  Spec: DOCS/specs/fast/feat-380-impuls-frage.md (AC-1 bis AC-5, AC-7).
//  Aufruf: UITEST_NO_RETRY=1 ./Scripts/run-uitests.sh ChallengeFrageUITests/<Methode>
//
//  Lieferprobe: Die Lieferung kommt aus dem Paar `s3-handy-beim-essen-weg` (7 Impuls-Tage, eine Stufe) ueber
//  `uitest-claude-apply`, auf fester App-Uhr (`FesteUhr`), Start vor einem Tag: Tag 1 ist ausgelassen, Tag 2 ist heute.
//  Gefunden wird nur ueber Kennungen und ihre Werte (`challengeMissed_<itemId>`, `challengeMissed.makeUp|extend|leave_<itemId>`,
//  `challengeDayLabel`, `challengeDots`), nie ueber Text der App. Neustart ohne Lieferung und ohne Zuruecksetzen (`uitest-disk-store`).
//

import XCTest

final class ChallengeFrageUITests: KetteUITestCase {

    private let handy = "s3-handy-beim-essen-weg.json"
    private let dotsId = "challengeDots"

    private func missedId(_ d: ChainDelivery.Item) -> String { "challengeMissed_\(d.itemId)" }
    private func answerId(_ d: ChainDelivery.Item, _ answer: String) -> String { "challengeMissed.\(answer)_\(d.itemId)" }

    private func totalDays(_ d: ChainDelivery.Item) -> Int {
        (itemDict(d)["stages"] as? [[String: Any]])?.first?["days"] as? Int ?? 0
    }

    /// Lieferung mit Start vor `daysAgo` Tagen auf fester Uhr; Karte steht, Tracker-Reiter offen.
    private func zeige(daysAgo: Int) throws -> ChainDelivery.Item {
        festeUhr = FesteUhr.gestern2000
        let d = try ChainDelivery(handy, startDaysAgo: daysAgo).base()
        XCTAssertEqual(totalDays(d), 7, "Das Paar muss sieben Tage tragen")
        start(d)
        waitForCard(d)
        return d
    }

    private func assertDots(_ d: ChainDelivery.Item, _ expected: String, file: StaticString = #filePath, line: UInt = #line) {
        let dots = inCard(d, dotsId)
        _ = dots.waitForExistence(timeout: 10)
        let match = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", expected), object: dots)
        _ = XCTWaiter().wait(for: [match], timeout: 5)
        XCTAssertEqual(dots.value as? String, expected, "Wert von \(dotsId)", file: file, line: line)
    }

    private func assertQuestionGone(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(waitUntilGone(el(missedId(d)), timeout: 10), "Frage verschwindet nach der Antwort nicht", file: file, line: line)
    }

    // MARK: - AC-1, AC-7 (Lieferprobe, erster roter Test)

    /// Verhalten: Eine gelieferte Impuls-Challenge mit einem ausgelassenen Tag zeigt in der Karte die Frage mit drei Antworten.
    func testFrageErscheintBeiAusgelassenemTag() throws {
        let d = try zeige(daysAgo: 1)
        assertDayLabel(d, "2/7")
        assertDots(d, "-o-----")
        XCTAssertTrue(inCard(d, missedId(d)).waitForExistence(timeout: 10),
                      "\(missedId(d)) fehlt in der Karte")
        for answer in ["makeUp", "extend", "leave"] {
            XCTAssertTrue(inCard(d, answerId(d, answer)).exists, "\(answerId(d, answer)) fehlt in der Karte")
        }
    }

    /// Verhalten: Ohne ausgelassenen Tag (Start heute) erscheint keine Frage.
    func testKeineFrageOhneAusgelassenenTag() throws {
        let d = try zeige(daysAgo: 0)
        assertDayLabel(d, "1/7")
        XCTAssertFalse(el(missedId(d)).waitForExistence(timeout: 3), "Am heutigen offenen Tag darf keine Frage stehen")
    }

    // MARK: - AC-2

    /// Verhalten: Nachholen macht den ausgelassenen Tag zum erledigten (Punkt x), die Frage kommt nicht wieder, auch nicht nach Neustart.
    func testNachholenMachtTagErledigt() throws {
        let d = try zeige(daysAgo: 1)
        let button = inCard(d, answerId(d, "makeUp"))
        XCTAssertTrue(button.waitForExistence(timeout: 10), "\(answerId(d, "makeUp")) fehlt")
        button.tap()
        assertQuestionGone(d)
        assertDots(d, "xo-----")
        assertDayLabel(d, "2/7")

        restart()
        waitForCard(d)
        assertDots(d, "xo-----")
        XCTAssertFalse(el(missedId(d)).waitForExistence(timeout: 3), "Frage kommt nach dem Neustart wieder")
    }

    // MARK: - AC-3

    /// Verhalten: Verlaengern macht aus "2 von 7" ein "2 von 8", Tag 1 bleibt ausgelassen, die Frage kommt nicht wieder.
    func testVerlaengernErhoehtGesamtzahl() throws {
        let d = try zeige(daysAgo: 1)
        let button = inCard(d, answerId(d, "extend"))
        XCTAssertTrue(button.waitForExistence(timeout: 10), "\(answerId(d, "extend")) fehlt")
        button.tap()
        assertQuestionGone(d)
        assertDayLabel(d, "2/8")
        assertDots(d, "-o------")

        restart()
        waitForCard(d)
        assertDayLabel(d, "2/8")
        XCTAssertFalse(el(missedId(d)).waitForExistence(timeout: 3), "Frage kommt nach dem Neustart wieder")
    }

    // MARK: - AC-4

    /// Verhalten: So lassen aendert weder Tage noch Gesamtzahl; die Frage kommt auch nach einem Neustart nicht wieder.
    func testSoLassenAendertNichtsUndBleibtBeantwortet() throws {
        let d = try zeige(daysAgo: 1)
        let button = inCard(d, answerId(d, "leave"))
        XCTAssertTrue(button.waitForExistence(timeout: 10), "\(answerId(d, "leave")) fehlt")
        button.tap()
        assertQuestionGone(d)
        assertDayLabel(d, "2/7")
        assertDots(d, "-o-----")

        restart()
        waitForCard(d)
        assertDayLabel(d, "2/7")
        assertDots(d, "-o-----")
        XCTAssertFalse(el(missedId(d)).waitForExistence(timeout: 3), "Frage kommt nach dem Neustart wieder")
    }

    // MARK: - AC-5

    /// Verhalten: Drei ausgelassene Tage werden nacheinander gefragt (je Tag einmal); die Antworten bleiben nach dem Neustart.
    func testMehrereAusgelasseneTageNacheinander() throws {
        let d = try zeige(daysAgo: 3)
        assertDayLabel(d, "4/7")
        for round in 1...3 {
            let button = inCard(d, answerId(d, "leave"))
            XCTAssertTrue(button.waitForExistence(timeout: 10), "Frage \(round) von 3 fehlt")
            button.tap()
            if round < 3 {
                XCTAssertTrue(inCard(d, answerId(d, "leave")).waitForExistence(timeout: 10), "Naechste Frage nach Antwort \(round) fehlt")
            }
        }
        assertQuestionGone(d)

        restart()
        waitForCard(d)
        assertDayLabel(d, "4/7")
        XCTAssertFalse(el(missedId(d)).waitForExistence(timeout: 3), "Beantwortete Tage werden nach dem Neustart erneut gefragt")
    }
}
