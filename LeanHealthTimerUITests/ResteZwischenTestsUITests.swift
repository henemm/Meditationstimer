//
//  ResteZwischenTestsUITests.swift
//  LeanHealthTimerUITests
//
//  #229 Runde 4 (S12, Epic #160), AC-1: `uitest-reset-store` leert zusammen mit `enable-testing` auch die UserDefaults der App.
//  Dort liegen gelieferte Challenges, Programme und Atemuebungen; bisher ragten sie als Reste in spaetere Tests.
//  Spec: DOCS/specs/fast/feat-229-runde4-saubere-laeufe.md. Lieferungen nur aus den Paar-Dateien (`ChainDelivery`),
//  geprueft wird nur ueber Kennungen.
//  Aufruf: UITEST_NO_RETRY=1 ./Scripts/run-uitests.sh ResteZwischenTestsUITests/
//

import XCTest

final class ResteZwischenTestsUITests: KetteUITestCase {

    /// Was in der App stehen kann, mit dem Reiter und der Kennung, an der man es findet.
    private struct Inhalt {
        let art: String
        let reiter: Int
        let kennung: String
        let json: String
    }

    override func tearDown() {
        if app.state != .notRunning { app.terminate() }
        withdrawAllPairs()   // auch im roten Fall nichts liegen lassen
        super.tearDown()
    }

    private func inhalte() throws -> [Inhalt] {
        func name(_ d: ChainDelivery.Item) throws -> String {
            try XCTUnwrap(itemDict(d)["name"] as? String, "Lieferung \(d.itemId) ohne Namen")
        }
        let challenge = try ChainDelivery("s3-handy-beim-essen-weg.json", startDaysAgo: 0).base()
        let atem = try ChainDelivery("s2-wim-hof-runden.json").base()
        let programm = try ChainDelivery("s1-kraft-zu-hause.json").base()
        return [
            Inhalt(art: "Challenge", reiter: 2, kennung: cardId(challenge), json: challenge.json),
            Inhalt(art: "Atemuebung", reiter: 0, kennung: "atem.row.\(try name(atem)).start", json: atem.json),
            Inhalt(art: "Programm", reiter: 1, kennung: "workout.programRow.\(try name(programm)).start", json: programm.json),
        ]
    }

    /// Neustart nur mit `enable-testing` und den angegebenen Zusaetzen (ohne `uitest-disk-store`).
    private func neustart(_ zusaetze: [String] = [], lieferung: String? = nil) {
        if app.state != .notRunning { app.terminate() }
        app.launchArguments = ["enable-testing"] + zusaetze + (lieferung == nil ? [] : ["uitest-claude-apply"])
        app.launchEnvironment = lieferung.map { ["UITEST_CLAUDE_DELIVERY": $0] } ?? [:]
        app.launch()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste fehlt")
    }

    /// Die Arten, deren Kennung in ihrem Reiter steht; je Reiter wird bis zu 8 s gewartet.
    private func gefunden(_ inhalte: [Inhalt]) -> [String] {
        handleHealth(allow: false)   // einmal je Start; danach liegt kein Blatt mehr ueber den Reitern
        return inhalte.filter { inhalt in
            app.tabBars.buttons.element(boundBy: inhalt.reiter).tap()
            return el(inhalt.kennung).waitForExistence(timeout: 8)
        }.map(\.art)
    }

    /// Liefert alle drei in je einem Start und belegt, dass sie einen Neustart ohne Zuruecksetzen ueberstehen: Damit ist auch
    /// gezeigt, dass `gefunden` die drei findet, wenn sie da sind.
    private func liefereUndPruefe(_ inhalte: [Inhalt]) {
        neustart()
        XCTAssertEqual(gefunden(inhalte), [], "Vorbedingung: vor der Lieferung steht keines davon in der App")
        for inhalt in inhalte { neustart(lieferung: inhalt.json) }
        neustart()
        XCTAssertEqual(gefunden(inhalte), inhalte.map(\.art), "Ohne `uitest-reset-store` muessen alle drei noch da sein")
    }

    /// Verhalten (AC-1): Challenge, Atemuebung und Programm aus frueheren Starts sind nach einem Neustart mit `enable-testing`
    /// und `uitest-reset-store` weg, und sie bleiben es beim naechsten Start ohne Zuruecksetzen.
    func testZuruecksetzenEntferntChallengeAtemuebungUndProgramm() throws {
        let inhalte = try inhalte()
        liefereUndPruefe(inhalte)

        neustart(["uitest-reset-store"])
        XCTAssertEqual(gefunden(inhalte), [], "Nach `uitest-reset-store` darf keines davon mehr in der App stehen")
        neustart()
        XCTAssertEqual(gefunden(inhalte), [], "Das Zuruecksetzen muss bleiben")
    }

    /// Verhalten (AC-1, Gegenstueck): Ohne `uitest-reset-store` bleiben alle drei stehen, auch nach einem zweiten Neustart.
    func testOhneZuruecksetzenBleibtAllesStehen() throws {
        let inhalte = try inhalte()
        liefereUndPruefe(inhalte)

        neustart()
        XCTAssertEqual(gefunden(inhalte), inhalte.map(\.art), "Ohne `uitest-reset-store` muss alles stehen bleiben")
    }
}
