//
//  KetteMeditationAendernUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #235 (#229 Schnitt 3). Spec: DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md,
//  AC-S3-6 (Aendern und Zuruecknehmen) und Tabelle "Wirkung je Angabe" (name).
//  Aufruf: ./Scripts/run-uitests.sh KetteMeditationAendernUITests/   (Schraegstrich am Ende)
//
//  Revision 2 kommt aus `update.delivery`, die Ruecknahme aus `withdraw.delivery` der Paar-Dateien s2, s4, s5, s11
//  (`ChainDelivery.update()` / `.withdraw()`); zwischen Basis und Aenderung wird nichts zurueckgenommen.
//

import XCTest

final class KetteMeditationAendernUITests: KetteMeditationBasis {

    private static let files = ["s2-wim-hof-runden.json", "s4-zazen-25.json", "s5-koerperreise-am-abend.json",
                                "s11-wim-hof-sperrbildschirm.json"]

    /// Speist Basis und danach Revision 2 ein; prueft, dass die Zeile den neuen Namen traegt und der alte fehlt.
    private func deliverBaseThenUpdate(_ file: String) throws -> (base: KetteJson, update: KetteJson) {
        let pair = try ChainDelivery(file)
        let base = try pair.base(), update = try pair.update()
        XCTAssertEqual(base.itemId, update.itemId, "\(file): update muss dieselbe itemId tragen")
        XCTAssertEqual(try content(update)["revision"] as? Int, 2, "\(file): update ist nicht Revision 2")
        let oldName = try itemName(base), newName = try itemName(update)
        deliverFresh(base)
        XCTAssertTrue(scrollTo(rowInfo(oldName), timeout: 30), "\(file): Basis '\(oldName)' fehlt in der Liste")
        deliver(update)
        XCTAssertTrue(scrollTo(rowInfo(newName), timeout: 30), "\(file): nach update fehlt die Zeile '\(newName)'")
        if oldName != newName {
            XCTAssertFalse(rowInfo(oldName).exists, "\(file): alte Zeile '\(oldName)' bleibt nach update stehen")
        }
        return (try content(base), try content(update))
    }

    /// Verhalten (name): s2 Basis und `update` (anderer Name): der Zeilentitel der Liste wechselt.
    func testNameAendernZeigtNeuenTitel() throws {
        let pair = try ChainDelivery("s2-wim-hof-runden.json")
        let oldName = try itemName(try pair.base()), newName = try itemName(try pair.update())
        XCTAssertNotEqual(oldName, newName, "update von s2 soll den Namen aendern")
        _ = try deliverBaseThenUpdate("s2-wim-hof-runden.json")
        XCTAssertTrue(app.staticTexts[newName].firstMatch.exists, "Zeilentitel '\(newName)' fehlt")
        XCTAssertFalse(app.staticTexts[oldName].firstMatch.exists, "Zeilentitel '\(oldName)' steht noch in der Liste")
        app.terminate()
    }

    /// Verhalten (AC-S3-6): Revision 2 aus `update` (s2, s4, s5, s11) zeigt die geaenderte Angabe: andere
    /// Abschnittszahl (`section=1/N`) bzw. andere Restzeit des ersten Abschnitts (`atem.session.remaining`).
    func testAendernZeigtGeaenderteAngabe() throws {
        for file in Self.files {
            let (base, update) = try deliverBaseThenUpdate(file)
            let name = try XCTUnwrap(update["name"] as? String)
            if resolvedCount(base) != resolvedCount(update) {
                try start(name)
                expectLive(["section": "1/\(resolvedCount(update))"], within: 10, "\(file): Abschnittszahl der Revision 2")
            } else if let before = sections(base).first?["seconds"] as? Int, let after = sections(update).first?["seconds"] as? Int,
                      before != after {
                try start(name)
                XCTAssertTrue(remaining.waitForExistence(timeout: 10), "\(file): Restzeit fehlt")
                let rest = try XCTUnwrap(remainingSeconds(), "\(file): Restzeit nicht lesbar")
                XCTAssertTrue((after - 6...after).contains(rest), "\(file): Restzeit soll bei \(after) s (Revision 2) beginnen, ist \(rest) s")
            } else {
                XCTFail("\(file): update aendert ausser dem Namen keine pruefbare Angabe (Abschnittszahl, Dauer)")
            }
            app.terminate()
        }
    }

    /// Verhalten (AC-S3-6): Nach `withdraw` (s2, s4, s5, s11) verschwindet die Meditation aus der Liste "Meditationen".
    func testZuruecknehmenEntferntMeditation() throws {
        for file in Self.files {
            let pair = try ChainDelivery(file)
            let base = try pair.base(), withdrawal = try pair.withdraw()
            XCTAssertEqual(base.itemId, withdrawal.itemId, "\(file): withdraw muss dieselbe itemId tragen")
            let name = try itemName(base)
            deliverFresh(base)
            XCTAssertTrue(scrollTo(rowInfo(name), timeout: 30), "\(file): '\(name)' fehlt vor der Ruecknahme")
            deliver(withdrawal)
            XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 10))
            XCTAssertFalse(rowInfo(name).waitForExistence(timeout: 5), "\(file): Zeile '\(name)' nach withdraw noch da")
            XCTAssertFalse(app.staticTexts[name].firstMatch.exists, "\(file): '\(name)' steht nach withdraw noch in der Liste")
            app.terminate()
        }
    }
}
