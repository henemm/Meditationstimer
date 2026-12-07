//
//  KetteMeditationAblaufUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #235 (#229 Schnitt 3). Spec: DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md,
//  Tabelle "Wirkung je Angabe" (Ebene UI: flache Zeiten und rounds, Folge-rounds, Atemzeiten, Abschnitts-rounds, title,
//  text in Stille, untilTap, Stille seconds, bell.everyMinutes).
//  Aufruf: ./Scripts/run-uitests.sh KetteMeditationAblaufUITests/   (Schraegstrich am Ende)
//
//  Nur kurze Ablaeufe: wo die Basis lang ist, wird nur der Anfangszustand verglichen (Restzeit `atem.session.remaining`,
//  Abschnittszeile `atem.session.sectionLabel`, Pruefelement `atem.session.liveStep`). Erwartete Werte kommen aus den
//  Paar-Dateien; jeder Test fordert, dass Basis und Variante sich unterscheiden.
//

import XCTest

final class KetteMeditationAblaufUITests: KetteMeditationBasis {

    /// Startet `item` und misst die Dauer einer vollen Atemrunde: vom Wechsel auf Runde 2 bis zum Wechsel auf Runde 3
    /// (der Start der Sitzung liegt vor der ersten Abfrage, Runde 1 waere zu kurz gemessen).
    private func firstRoundDuration(_ item: ChainDelivery.Item, timeout: TimeInterval,
                                    file: StaticString = #filePath, line: UInt = #line) throws -> TimeInterval? {
        deliverFresh(item, file: file, line: line)
        try start(try itemName(item), file: file, line: line)
        XCTAssertNotNil(measure(timeout: timeout) { (roundNumber() ?? 0) >= 2 }, "Rundenzeile erreicht Runde 2 nicht",
                        file: file, line: line)
        return measure(timeout: timeout) { (roundNumber() ?? 0) >= 3 }
    }

    /// Verhalten (flache Zeiten): `zusatz-s2-kreis-flach` und `zeiten-flach-anders`: die erste Runde dauert so lange
    /// wie die gelieferten Phasenzeiten (Basis 4-4-4-4 = 16 s), die Variante anders lang (gemessen: Runde 2 bis 3).
    func testFlacheZeitenAendernPhasenzeit() throws {
        let pair = try ChainDelivery("zusatz-s2-kreis-flach.json")
        let base = try pair.base(), variant = try pair.variant("zeiten-flach-anders")
        let expectedBase = roundSeconds(try content(base)), expectedVariant = roundSeconds(try content(variant))
        XCTAssertNotEqual(expectedBase, expectedVariant, "zeiten-flach-anders muss eine andere Rundendauer liefern")

        for (item, expected) in [(base, expectedBase), (variant, expectedVariant)] {
            let measured = try XCTUnwrap(try firstRoundDuration(item, timeout: TimeInterval(expected + 10)),
                                         "Runde 3 beginnt nicht \(expected + 10) s nach Runde 2")
            XCTAssertEqual(measured, TimeInterval(expected), accuracy: 2.0, "Eine Runde soll \(expected) s dauern")
        }
        app.terminate()
    }

    /// Verhalten (flache rounds): `rounds-flach-1` endet nach einer Runde (Sitzung schliesst, Zeile wieder in der Liste);
    /// die Basis (4 Runden) laeuft nach der ersten Runde weiter.
    func testFlacheRoundsEndeNachEinerRunde() throws {
        let pair = try ChainDelivery("zusatz-s2-kreis-flach.json")
        let base = try pair.base(), variant = try pair.variant("rounds-flach-1")
        XCTAssertEqual(try content(variant)["rounds"] as? Int, 1)
        XCTAssertGreaterThan((try content(base)["rounds"] as? Int) ?? 1, 1)
        let perRound = roundSeconds(try content(variant))
        let name = try itemName(variant)

        deliverFresh(variant)
        try start(name)
        XCTAssertTrue(waitUntilGone(liveStep, timeout: TimeInterval(perRound + 20)),
                      "rounds-flach-1: Sitzung endet nicht nach einer Runde (\(perRound) s)")
        XCTAssertTrue(scrollTo(rowInfo(name)), "Nach dem Ende ist die Zeile '\(name)' nicht wieder erreichbar")

        _ = try firstRoundDuration(base, timeout: TimeInterval(roundSeconds(try content(base)) + 10))
        XCTAssertTrue(liveStep.exists, "Basis (mehrere Runden): Sitzung darf nach der ersten Runde nicht enden (laeuft bis Runde 3)")
        XCTAssertGreaterThanOrEqual(roundNumber() ?? 0, 3, "Basis: Runde 3 soll laufen")
        app.terminate()
    }

    /// Verhalten (Folge-rounds): s2 Basis rollt die Folge 3-mal aus, `folge-rounds-1` einmal: Abschnittszahl im
    /// Pruefelement (`section=1/N`) ist Abschnitte x Folge-Runden; die Sitzung endet nach der einen Folge.
    func testFolgeRoundsEineRundeEndetNachDerFolge() throws {
        let pair = try ChainDelivery("s2-wim-hof-runden.json")
        let base = try pair.base(), variant = try pair.variant("folge-rounds-1")
        let totalBase = resolvedCount(try content(base)), totalVariant = resolvedCount(try content(variant))
        XCTAssertNotEqual(totalBase, totalVariant, "folge-rounds-1 muss die Abschnittszahl aendern")

        for (item, total) in [(base, totalBase), (variant, totalVariant)] {
            deliverFresh(item)
            try start(try itemName(item))
            expectLive(["section": "1/\(total)"], within: 10, "Abschnittszahl der ausgerollten Folge")
            XCTAssertTrue(measure(timeout: 5) { (currentLabel(sectionLabel) ?? "").contains("\(total)") } != nil,
                          "Abschnittszeile soll die Gesamtzahl \(total) nennen, ist: \(currentLabel(sectionLabel) ?? "-")")
        }
        app.terminate()
    }

    /// Verhalten (Atemzeiten): s2 Basis (Ein/Aus 2/2) und `atemzeiten-3-3`: ein Atemzug des ersten Abschnitts dauert 4 s bzw. 6 s (gemessen: Atemzug 2 bis 3).
    func testAtemzeitenAendernDieAbschnittsrestzeit() throws {
        let pair = try ChainDelivery("s2-wim-hof-runden.json")
        let base = try pair.base(), variant = try pair.variant("atemzeiten-3-3")
        let expectedBase = roundSeconds(try content(base), section: 0)
        let expectedVariant = roundSeconds(try content(variant), section: 0)
        XCTAssertNotEqual(expectedBase, expectedVariant, "atemzeiten-3-3 muss die Zeiten des ersten Abschnitts aendern")

        for (item, expected) in [(base, expectedBase), (variant, expectedVariant)] {
            let measured = try XCTUnwrap(try firstRoundDuration(item, timeout: TimeInterval(expected + 10)),
                                         "Dritter Atemzug beginnt nicht \(expected + 10) s nach dem zweiten")
            XCTAssertEqual(measured, TimeInterval(expected), accuracy: 2.0, "Ein Atemzug soll \(expected) s dauern")
        }
        app.terminate()
    }

    /// Verhalten (Abschnitts-rounds): `abschnitts-rounds-1` endet den ersten Abschnitt nach einem Atemzug (danach Halten
    /// bis Tippen, Abschnitt 2); die Basis (30 Atemzuege) ist zur selben Zeit noch im ersten Abschnitt.
    func testAbschnittsRoundsVerkuerztDenAbschnitt() throws {
        let pair = try ChainDelivery("s2-wim-hof-runden.json")
        let base = try pair.base(), variant = try pair.variant("abschnitts-rounds-1")
        XCTAssertEqual(sections(try content(variant)).first?["rounds"] as? Int, 1)
        let total = resolvedCount(try content(variant))
        let breath = roundSeconds(try content(variant), section: 0)

        deliverFresh(variant)
        try start(try itemName(variant))
        expectLive(["section": "2/\(total)"], within: TimeInterval(breath + 8), "abschnitts-rounds-1: Abschnitt 2 nach einem Atemzug")

        deliverFresh(base)
        try start(try itemName(base))
        pause(TimeInterval(breath + 3))
        XCTAssertEqual(liveFields()?["section"], "1/\(resolvedCount(try content(base)))",
                       "Basis (30 Atemzuege): nach \(breath + 3) s noch im ersten Abschnitt")
        app.terminate()
    }

    /// Verhalten (title): s2 ↔ `titel-gesetzt`, s4 ↔ `titel-anders`, s5 ↔ `titel-fehlt`: die Abschnittszeile
    /// `atem.session.sectionLabel` traegt jeweils den gelieferten Titel des ersten Abschnitts bzw. nicht mehr den alten.
    func testTitelErscheintInDerAbschnittszeile() throws {
        for (file, variantName) in [("s2-wim-hof-runden.json", "titel-gesetzt"), ("s4-zazen-25.json", "titel-anders"),
                                    ("s5-koerperreise-am-abend.json", "titel-fehlt")] {
            let pair = try ChainDelivery(file)
            let base = try pair.base(), variant = try pair.variant(variantName)
            let index = try XCTUnwrap(firstDifference(try content(base), try content(variant), key: "title"),
                                      "\(file)/\(variantName) aendert keinen title")
            XCTAssertEqual(index, 0, "\(file)/\(variantName): Titel des ersten Abschnitts soll sich aendern")
            let baseTitle = sections(try content(base))[0]["title"] as? String
            let variantTitle = sections(try content(variant))[0]["title"] as? String

            for (item, shown, hidden) in [(base, baseTitle, variantTitle), (variant, variantTitle, baseTitle)] {
                deliverFresh(item)
                try start(try itemName(item))
                XCTAssertTrue(sectionLabel.waitForExistence(timeout: 10), "\(file): Abschnittszeile fehlt")
                let label = currentLabel(sectionLabel) ?? ""
                if let shown { XCTAssertTrue(label.contains(shown), "\(file): Abschnittszeile soll '\(shown)' tragen, ist '\(label)'") }
                if let hidden { XCTAssertFalse(label.contains(hidden), "\(file): Abschnittszeile traegt noch '\(hidden)': '\(label)'") }
            }
        }
        app.terminate()
    }

    /// Verhalten (text in Stille): s5 ↔ `text-fehlt`, `zusatz-s5-metta` ↔ `text-fehlt`, `zusatz-s5-leitsatz-tag` ↔
    /// `text-anders`: unter dem Ring (`atem.session.sectionText`) steht der gelieferte Satz bzw. keiner bzw. der andere.
    func testTextInStilleErscheintUnterDemRing() throws {
        for (file, variantName) in [("s5-koerperreise-am-abend.json", "text-fehlt"), ("zusatz-s5-metta.json", "text-fehlt"),
                                    ("zusatz-s5-leitsatz-tag.json", "text-anders")] {
            let pair = try ChainDelivery(file)
            let base = try pair.base(), variant = try pair.variant(variantName)
            let index = try XCTUnwrap(firstDifference(try content(base), try content(variant), key: "text"),
                                      "\(file)/\(variantName) aendert keinen text")
            XCTAssertEqual(index, 0, "\(file)/\(variantName): Satz des ersten Abschnitts soll sich aendern")

            for item in [base, variant] {
                let expected = sections(try content(item))[0]["text"] as? String
                deliverFresh(item)
                try start(try itemName(item))
                XCTAssertTrue(remaining.waitForExistence(timeout: 10), "\(file): Restzeit der Stille fehlt")
                if let expected {
                    XCTAssertTrue(sectionText.waitForExistence(timeout: 5), "\(file): Satz atem.session.sectionText fehlt")
                    XCTAssertEqual(currentLabel(sectionText), expected, "\(file): Satz unter dem Ring")
                } else {
                    XCTAssertFalse(sectionText.exists, "\(file)/\(variantName): ohne text kein Satz, ist: \(currentLabel(sectionText) ?? "-")")
                }
            }
        }
        app.terminate()
    }

    /// Verhalten (untilTap): s2 Basis hat ein Halten bis Tippen (Sitzungsende offen: `total=open`), `untiltap-weg`
    /// ersetzt es durch 5 s Stille (Sitzungsende bekannt: `total=closed`) bei gleicher Abschnittszahl. Nur der
    /// Anfangszustand wird verglichen (der erste Abschnitt dauert 2 Minuten).
    func testHaltenBisTippenGegenFestesHalten() throws {
        let pair = try ChainDelivery("s2-wim-hof-runden.json")
        let base = try pair.base(), variant = try pair.variant("untiltap-weg")
        let index = try XCTUnwrap(firstDifference(try content(base), try content(variant), key: "untilTap"))
        XCTAssertNil(sections(try content(variant))[index]["untilTap"], "untiltap-weg traegt noch untilTap")
        let total = resolvedCount(try content(base))
        XCTAssertEqual(total, resolvedCount(try content(variant)))

        deliverFresh(base)
        try start(try itemName(base))
        expectLive(["section": "1/\(total)", "total": "open"], within: 10, "Basis mit Halten bis Tippen")

        deliverFresh(variant)
        try start(try itemName(variant))
        expectLive(["section": "1/\(total)", "total": "closed"], within: 10, "untiltap-weg: festes Halten")
        app.terminate()
    }

    /// Verhalten (Stille seconds): s4 ↔ `stille-seconds-60`, `zusatz-s4-einschlafen-still` ↔ `stille-seconds-anders`:
    /// die Restzeit des ersten Abschnitts (`atem.session.remaining`) beginnt bei den gelieferten Sekunden.
    func testStilleSekundenKurzerAblauf() throws {
        for (file, variantName) in [("s4-zazen-25.json", "stille-seconds-60"), ("zusatz-s4-einschlafen-still.json", "stille-seconds-anders")] {
            let pair = try ChainDelivery(file)
            let base = try pair.base(), variant = try pair.variant(variantName)
            let index = try XCTUnwrap(firstDifference(try content(base), try content(variant), key: "seconds"),
                                      "\(file)/\(variantName) aendert keine seconds")
            XCTAssertEqual(index, 0, "\(file)/\(variantName): Dauer des ersten Abschnitts soll sich aendern")
            var seen: [Int] = []
            for item in [base, variant] {
                let expected = try XCTUnwrap(sections(try content(item))[0]["seconds"] as? Int)
                deliverFresh(item)
                try start(try itemName(item))
                XCTAssertTrue(remaining.waitForExistence(timeout: 10), "\(file): Restzeit atem.session.remaining fehlt")
                let rest = try XCTUnwrap(remainingSeconds(), "Restzeit nicht lesbar: \(currentLabel(remaining) ?? "-")")
                XCTAssertTrue((expected - 6...expected).contains(rest), "\(file): Restzeit soll bei \(expected) s beginnen, ist \(rest) s")
                seen.append(rest)
            }
            XCTAssertNotEqual(seen.first, seen.last, "\(file): Basis und \(variantName) zeigen dieselbe Restzeit")
        }
        app.terminate()
    }

    /// Verhalten (bell.everyMinutes): s4 ↔ `bell-everyminutes-fehlt`, `zusatz-s4-gehmeditation` ↔
    /// `bell-everyminutes-anders`: Zahl der Glockenmarken (`atem.session.bellMark.<i>`) im ersten Abschnitt folgt
    /// `everyMinutes` (Marke bei k x everyMinutes < Abschnittsdauer).
    func testGlockenmarkenFolgenEveryMinutes() throws {
        for (file, variantName) in [("s4-zazen-25.json", "bell-everyminutes-fehlt"),
                                    ("zusatz-s4-gehmeditation.json", "bell-everyminutes-anders")] {
            let pair = try ChainDelivery(file)
            let base = try pair.base(), variant = try pair.variant(variantName)
            let index = try XCTUnwrap(firstDifference(try content(base), try content(variant), key: "bell"),
                                      "\(file)/\(variantName) aendert keine bell")
            XCTAssertEqual(index, 0, "\(file)/\(variantName): Glocken des ersten Abschnitts sollen sich aendern")
            let expectedBase = intervalBellCount(sections(try content(base))[0])
            let expectedVariant = intervalBellCount(sections(try content(variant))[0])
            XCTAssertNotEqual(expectedBase, expectedVariant, "\(file)/\(variantName): Markenzahl soll sich unterscheiden")

            for (item, expected) in [(base, expectedBase), (variant, expectedVariant)] {
                deliverFresh(item)
                try start(try itemName(item))
                XCTAssertTrue(remaining.waitForExistence(timeout: 10), "\(file): Ring der Stille fehlt")
                XCTAssertNotNil(measure(timeout: 5) { bellMarks.count == expected },
                                "\(file): \(expected) Glockenmarken erwartet, sichtbar \(bellMarks.count)")
            }
        }
        app.terminate()
    }
}
