//
//  KetteGeruestUITests.swift
//  LeanHealthTimerUITests
//
//  TDD RED #229 Schnitt 0 (Epic #160), S0-3.
//  Spec: DOCS/specs/features/feature-229-0-ketten-geruest-nebenbefunde.md (Entscheidung 2).
//  Aufruf: ./Scripts/run-uitests.sh KetteGeruestUITests/testAllFilesLiestDenOrdnerUndNurPaareMitDelivery
//
//  Ohne App-Start: prueft nur `ChainDelivery.allFiles` gegen den Ordner Contracts/deliveries/vertrag/.
//

import XCTest

final class KetteGeruestUITests: XCTestCase {

    private func jsonFiles(in directory: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: directory.path).filter { $0.hasSuffix(".json") }
    }

    private func hasDelivery(_ url: URL) -> Bool {
        guard let data = try? Data(contentsOf: url),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return false }
        return object["delivery"] is [String: Any]
    }

    /// Verhalten (S0-3): `ChainDelivery.allFiles` liest den Ordner und liefert genau die Paare mit `delivery`, sortiert.
    /// Dateien ohne `delivery` (s2 bis s8, s10, s11, zusatz-s6) fehlen im Satz. Eine neue Paar-Datei (mit `delivery`)
    /// taucht ohne Codeaenderung im Satz auf, eine neue Datei ohne `delivery` nicht. Der Beweis, dass der Satz nicht fest
    /// verdrahtet ist: der Test legt zwei Wegwerf-Dateien in den Ordner und entfernt sie danach wieder.
    /// (`allFiles` muss dafuer bei jedem Zugriff neu lesen, also eine berechnete Eigenschaft sein, kein einmal
    /// gebildeter Wert.)
    func testAllFilesLiestDenOrdnerUndNurPaareMitDelivery() throws {
        let directory = ChainDelivery.directory()
        let fm = FileManager.default

        // 1. Der Satz entspricht dem Ordner (unabhaengig vom Code neu berechnet).
        let expected = try jsonFiles(in: directory)
            .filter { hasDelivery(directory.appendingPathComponent($0)) }.sorted()
        XCTAssertEqual(ChainDelivery.allFiles, expected, "allFiles muss genau die Paare mit delivery im Ordner sein, sortiert")
        for name in [ChainDelivery.kraft, ChainDelivery.rueckblick, ChainDelivery.dehnen] {
            XCTAssertTrue(ChainDelivery.allFiles.contains(name), "\(name) fehlt im Satz")
        }
        // Seit #178 (s10-) und #234 (s1-) tragen alle sN-Paare ein delivery; die Gleichheit oben
        // (Satz == Ordnerdateien mit delivery) deckt den Ausschluss von Dateien ohne delivery ab.

        // 2. Der Satz waechst und schrumpft mit dem Ordner (nicht fest verdrahtet).
        let unique = UUID().uuidString.lowercased().prefix(8)
        let withDelivery = "zz-test-geruest-\(unique)-mit.json"
        let withoutDelivery = "zz-test-geruest-\(unique)-ohne.json"
        let withURL = directory.appendingPathComponent(withDelivery)
        let withoutURL = directory.appendingPathComponent(withoutDelivery)
        try Data(#"{"input": {}, "delivery": {"items": []}}"#.utf8).write(to: withURL)
        try Data(#"{"input": {}}"#.utf8).write(to: withoutURL)
        defer {
            try? fm.removeItem(at: withURL)
            try? fm.removeItem(at: withoutURL)
        }
        XCTAssertTrue(ChainDelivery.allFiles.contains(withDelivery), "Neue Paar-Datei \(withDelivery) muss ohne Codeaenderung im Satz stehen")
        XCTAssertFalse(ChainDelivery.allFiles.contains(withoutDelivery), "Datei ohne delivery darf nicht im Satz stehen")
        XCTAssertEqual(ChainDelivery.allFiles, ChainDelivery.allFiles.sorted(), "Satz ist sortiert")
    }

    // MARK: - #233 Schnitt 1 (AC-G3, AC-G4)

    private let sechzehnGewohnheitenPaare = [
        "s3-handy-beim-essen-weg.json", "s6-schlaf-check.json", "zusatz-s6-abendrueckblick.json", "zusatz-s6-dankbarkeit.json",
        "s7-dehnen-einfuehren.json", "s8-meditation-einueben.json", "zusatz-s7-meditation-einueben.json",
        "zusatz-s7-abendroutine.json", "zusatz-s8-bewegung-am-tag.json", "zusatz-s8-noalc.json",
        // Zweite rote Phase (AC-G-1, AC-G-39): fuenf Bestand-Paare `tracker_create` und die Ziel-Stufe auf einen Claude-Tracker.
        "zusatz-s6-bestand-zaehler.json", "zusatz-s6-bestand-ja-nein.json", "zusatz-s6-bestand-stufen.json",
        "zusatz-s6-bestand-bewusstsein.json", "zusatz-s6-bestand-vermeiden.json", "zusatz-s8-tracker-claude.json",
    ]

    /// Tag als `yyyy-MM-dd` in Ortszeit, `offset` Tage ab heute.
    private func dayString(offset: Int) -> String {
        let cal = Calendar.current
        let d = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: Date()))!
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    private func challengeDelivery(id: String, revision: Int, startDate: String) -> [String: Any] {
        ["format": "hhhaven.delivery/2", "deliveryId": "00000000-0000-4000-8000-000000000001", "source": "claude",
         "createdAt": "2026-12-01T10:00:00Z", "why": "Geruest-Probe",
         "items": [["kind": "challenge", "itemId": id, "revision": revision, "title": "Probe", "symbol": "T",
                    "startDate": startDate, "marker": "unveraendert"]]]
    }

    /// Wegwerf-Paar mit festem `createdAt` (2026-12-01) und `startDate` = createdAt + `offset` Tage; Inhalt beliebig.
    private func writeTempPair(offset: Int) throws -> (name: String, url: URL) {
        let unique = UUID().uuidString.lowercased().prefix(8)
        let id = "claude.zz-geruest-\(unique)"
        let start = "2026-12-0\(1 + offset)"
        let withdraw: [String: Any] = ["format": "hhhaven.delivery/1", "deliveryId": "00000000-0000-4000-8000-000000000002",
                                       "source": "claude", "createdAt": "2026-12-01T10:00:00Z", "why": "Geruest-Probe",
                                       "items": [["kind": "withdrawal", "itemId": id]]]
        let root: [String: Any] = [
            "input": [:], "delivery": challengeDelivery(id: id, revision: 1, startDate: start),
            "variants": [["name": "andere", "delivery": challengeDelivery(id: id, revision: 1, startDate: start)]],
            "update": ["delivery": challengeDelivery(id: id, revision: 2, startDate: start)],
            "withdraw": ["delivery": withdraw],
        ]
        let name = "zz-test-geruest-\(unique)-start.json"
        let url = ChainDelivery.directory().appendingPathComponent(name)
        try JSONSerialization.data(withJSONObject: root).write(to: url)
        return (name, url)
    }

    private func parsed(_ item: ChainDelivery.Item) throws -> [String: Any] {
        try XCTUnwrap(JSONSerialization.jsonObject(with: Data(item.json.utf8)) as? [String: Any], "Lieferung nicht lesbar")
    }

    private func firstItem(_ delivery: [String: Any]) throws -> [String: Any] {
        try XCTUnwrap((delivery["items"] as? [[String: Any]])?.first, "items[0] fehlt")
    }

    /// Verhalten (AC-G3, E3): `ChainDelivery(file, startDaysAgo: n)` setzt in `base`, `variant`, `update`, `withdraw` das
    /// Startdatum auf heute minus n Tage und aendert sonst nur `deliveryId` (alles andere bleibt wie in der Datei).
    /// Ein Wegwerf-Paar (festes `createdAt`) macht den Test unabhaengig vom Inhalt der echten Paare; es wird danach entfernt.
    func testStartDaysAgoSetztNurStartdatumUndDeliveryId() throws {
        let temp = try writeTempPair(offset: 1)
        defer { try? FileManager.default.removeItem(at: temp.url) }
        let original = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: temp.url)) as? [String: Any])

        for n in [0, 3, 13] {
            let pair = try ChainDelivery(temp.name, startDaysAgo: n)
            let cases: [(String, ChainDelivery.Item, [String: Any])] = [
                ("base", try pair.base(), try XCTUnwrap(original["delivery"] as? [String: Any])),
                ("variant", try pair.variant("andere"),
                 try XCTUnwrap((original["variants"] as? [[String: Any]])?.first?["delivery"] as? [String: Any])),
                ("update", try pair.update(), try XCTUnwrap((original["update"] as? [String: Any])?["delivery"] as? [String: Any])),
                ("withdraw", try pair.withdraw(), try XCTUnwrap((original["withdraw"] as? [String: Any])?["delivery"] as? [String: Any])),
            ]
            for (what, item, source) in cases {
                let delivery = try parsed(item)
                XCTAssertNotEqual(delivery["deliveryId"] as? String, source["deliveryId"] as? String, "\(what) n=\(n): deliveryId muss frisch sein")
                var got = delivery
                var want = source
                got["deliveryId"] = "-"
                want["deliveryId"] = "-"
                var gotItem = try firstItem(got)
                var wantItem = try firstItem(want)
                if what != "withdraw" {
                    XCTAssertEqual(gotItem["startDate"] as? String, dayString(offset: -n), "\(what) n=\(n): startDate")
                    gotItem["startDate"] = "-"
                    wantItem["startDate"] = "-"
                }
                got["items"] = [gotItem]
                want["items"] = [wantItem]
                XCTAssertEqual(got as NSDictionary, want as NSDictionary, "\(what) n=\(n): ausser deliveryId und startDate darf nichts abweichen")
            }
        }
    }

    /// Verhalten (AC-G3, E3): Ohne `startDaysAgo` bleibt der Versatz der Datei ab heute erhalten: Die Datei startet drei Tage
    /// nach `createdAt`, also liefert `ChainDelivery` in `base`, `variant`, `update` den Start heute plus drei Tage.
    func testOhneStartDaysAgoBleibtVersatzDerDatei() throws {
        let temp = try writeTempPair(offset: 3)
        defer { try? FileManager.default.removeItem(at: temp.url) }
        let pair = try ChainDelivery(temp.name)
        for (what, item) in [("base", try pair.base()), ("variant", try pair.variant("andere")), ("update", try pair.update())] {
            let start = try firstItem(try parsed(item))["startDate"] as? String
            XCTAssertEqual(start, dayString(offset: 3), "\(what): Versatz +3 der Datei muss ab heute erhalten bleiben")
        }
    }

    /// Verhalten (AC-G4, AC-G-1): `ChainDelivery.allFiles` enthaelt die sechzehn Paare der Gewohnheiten (sechs erweiterte,
    /// zehn neue), also alle, die jetzt ein `delivery` tragen.
    func testAllFilesEnthaeltDieSechzehnGewohnheitenPaare() throws {
        XCTAssertEqual(sechzehnGewohnheitenPaare.count, 16)
        let files = ChainDelivery.allFiles
        let missing = sechzehnGewohnheitenPaare.filter { !files.contains($0) }
        XCTAssertEqual(missing, [], "Paare fehlen im Satz (kein delivery oder Datei fehlt)")
    }

    // MARK: - #233 Schnitt 1, zweite rote Phase (AC-G-39, AC-G-51)

    /// Liest einen JSON-Text als Objekt; leerer oder unlesbarer Text scheitert als Zusicherung, nicht als Lesefehler.
    private func object(_ text: String, _ what: String) throws -> [String: Any] {
        try XCTUnwrap((try? JSONSerialization.jsonObject(with: Data(text.utf8))) as? [String: Any],
                      "\(what): withdrawalJSON liefert kein JSON-Objekt (Text: '\(text.prefix(80))')")
    }

    /// Vergleicht eine Ruecknahme mit der des Dienstes: alles gleich bis auf `deliveryId` (frisch) und `why` (Eingabe des
    /// Aufrufs `item_withdraw`, aus `delivery` nicht ableitbar; muss aber vertragsgerecht sein: eine Zeile, 1 bis 300 Zeichen).
    private func assertWithdrawal(_ got: [String: Any], equals service: [String: Any], _ what: String, compareWhy: Bool) {
        XCTAssertEqual(got["format"] as? String, "hhhaven.delivery/1", "\(what): Fassung der Ruecknahme")
        XCTAssertEqual(got["format"] as? String, service["format"] as? String, "\(what): Fassung wie der Dienst")
        XCTAssertEqual(got["source"] as? String, service["source"] as? String, "\(what): source")
        XCTAssertEqual(got["createdAt"] as? String, service["createdAt"] as? String, "\(what): createdAt")
        XCTAssertEqual(got["items"] as? NSArray, service["items"] as? NSArray,
                       "\(what): items muss genau ein Eintrag `kind: withdrawal` mit der itemId des Paares sein")
        XCTAssertEqual(Set(got.keys), Set(service.keys), "\(what): Schluessel der Lieferung wie beim Dienst")
        let id = got["deliveryId"] as? String ?? ""
        XCTAssertNotNil(UUID(uuidString: id), "\(what): deliveryId ist keine UUID ('\(id)')")
        let why = got["why"] as? String ?? ""
        XCTAssertTrue((1...300).contains(why.count) && !why.contains("\n") && !why.trimmingCharacters(in: .whitespaces).isEmpty,
                      "\(what): why muss eine Zeile mit 1 bis 300 Zeichen sein ('\(why)')")
        if compareWhy { XCTAssertEqual(why, service["why"] as? String, "\(what): why wie in withdraw.delivery") }
    }

    /// Verhalten (E10, AC-G-39): `Item.withdrawalJSON` ist die Ruecknahme zum Aufraeumen. Traegt das Paar `withdraw`, ist es
    /// `withdraw.delivery`; traegt es keines, wird sie aus `delivery` abgeleitet (Fassung `/1`, `kind: withdrawal`, gleiche
    /// `itemId`). Die Ableitung gleicht der Dienst-Ausgabe `withdraw.delivery` von `s6-schlaf-check`: dafuer liegt eine
    /// Wegwerf-Kopie des Paares ohne den Schluessel `withdraw` im Ordner (wird danach entfernt).
    func testAbgeleiteteRuecknahmeGleichtDemDienst() throws {
        let schlaf = "s6-schlaf-check.json"
        let directory = ChainDelivery.directory()
        let service = try parsed(try ChainDelivery(schlaf).withdraw())
        XCTAssertEqual(try firstItem(service)["kind"] as? String, "withdrawal", "withdraw.delivery von \(schlaf) ist keine Ruecknahme")

        // 1. Paar mit `withdraw`: die Ruecknahme des Paares selbst.
        let base = try ChainDelivery(schlaf).base()
        XCTAssertEqual(try firstItem(service)["itemId"] as? String, base.itemId, "withdraw.delivery gilt derselben itemId")
        assertWithdrawal(try object(base.withdrawalJSON, "Paar mit withdraw"), equals: service, "Paar mit withdraw", compareWhy: true)

        // 2. Dasselbe Paar ohne `withdraw`: abgeleitet aus `delivery`.
        var root = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: directory.appendingPathComponent(schlaf))) as? [String: Any])
        root["withdraw"] = nil
        let name = "zz-test-geruest-\(UUID().uuidString.lowercased().prefix(8))-ruecknahme.json"
        let url = directory.appendingPathComponent(name)
        try JSONSerialization.data(withJSONObject: root).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let copy = try ChainDelivery(name)
        for (what, item) in [("base", try copy.base()), ("variant", try copy.variant("note-false")), ("update", try copy.update())] {
            assertWithdrawal(try object(item.withdrawalJSON, "abgeleitet aus \(what)"), equals: service,
                             "abgeleitet aus \(what)", compareWhy: false)
        }
    }

    /// Verhalten (F003, AC-G-51): `KetteSeed` fuehrt Minuten und Tage als parallele Listen (`UITEST_SEED_MINUTES`,
    /// `UITEST_SEED_DAYS_AGO`). Gleich lange Listen und Seeds ohne Tage gelten, unterschiedlich lange Listen weist er ab.
    func testSeedListenSindParallel() throws {
        XCTAssertTrue(KetteSeed(kind: "meditation", minutes: "2").listsAreParallel, "ohne Tage: alle Einheiten heute")
        XCTAssertTrue(KetteSeed(kind: "meditation", minutes: "4,5").listsAreParallel, "zwei Einheiten ohne Tage")
        XCTAssertTrue(KetteSeed(kind: "workout", minutes: "15", daysAgo: "1").listsAreParallel, "je eine Angabe")
        XCTAssertTrue(KetteSeed(kind: "workout", minutes: "15,15,15", daysAgo: "0,1,2").listsAreParallel, "je drei Angaben")
        XCTAssertFalse(KetteSeed(kind: "workout", minutes: "15,15", daysAgo: "0").listsAreParallel, "zwei Minuten, ein Tag")
        XCTAssertFalse(KetteSeed(kind: "workout", minutes: "15", daysAgo: "0,1").listsAreParallel, "eine Minute, zwei Tage")
        XCTAssertFalse(KetteSeed(kind: "workout", minutes: "15,15,15", daysAgo: "0,1").listsAreParallel, "drei Minuten, zwei Tage")
        XCTAssertFalse(KetteSeed(kind: "workout", minutes: "15,15", daysAgo: "").listsAreParallel, "leere Tagesliste")
    }
}
