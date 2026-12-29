//
//  ClaudeProgramPartsTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #193 (S1 Workout: Teile, Wiederholungen, Seiten von Claude beschreiben).
//  Spec: DOCS/specs/features/feature-193-workout-teile.md, Test Plan Punkt 6 (AC-4, AC-5, AC-6).
//  Neue Felder der Phase (partName, partRound, partRounds) werden nur ueber kodiertes JSON geprueft, damit die Datei
//  gegen den heutigen Code uebersetzt. Lieferungen kommen aus Contracts/deliveries/valid/ und invalid/.
//  Bestandsschutz (heute gruen, bleibt gruen): testAusrollenOhneTeileBleibtWieBisher.
//

import XCTest
import Foundation
@testable import Lean_Health_Timer

final class ClaudeProgramPartsTests: XCTestCase {

    private typealias Json = [String: Any]
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    // MARK: - Hilfen

    private func fixtureData(_ folder: String, _ name: String, file: StaticString = #filePath) throws -> Data {
        let dir = URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/\(folder)").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: dir.appendingPathComponent(name))) as? Json)
        let delivery = try XCTUnwrap(root["delivery"] as? Json, "\(name): delivery fehlt")
        return try JSONSerialization.data(withJSONObject: delivery)
    }

    private func readValid(_ name: String) throws -> ClaudeDelivery {
        try ClaudeDelivery.read(try fixtureData("valid", name))
    }

    private func applied(_ delivery: ClaudeDelivery) throws -> WorkoutSet {
        let empty = ClaudeApplyState(sets: [], presets: [], exercises: [], log: [])
        let (state, result) = apply(delivery, to: empty, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied)
        return try XCTUnwrap(state.sets.first, "kein Programm entstanden")
    }

    /// Kodierte Phase als JSON-Objekt (so wie sie in UserDefaults liegt).
    private func encoded(_ phase: WorkoutPhase) throws -> Json {
        try XCTUnwrap(try JSONSerialization.jsonObject(with: JSONEncoder().encode(phase)) as? Json)
    }

    private func int(_ value: Any?) -> Int? { (value as? NSNumber)?.intValue }

    // MARK: - AC-5: Kraft zu Hause ausrollen

    /// Verhalten: Die Lieferung "Kraft zu Hause" wird gelesen und zu 12 flachen Schritten mit Teilmarken ausgerollt.
    func testAusrollenKraftZuHause() throws {
        let set = try applied(try readValid("program-kraft-zu-hause.json"))
        XCTAssertEqual(set.name, "Kraft zu Hause")
        XCTAssertEqual(set.repetitions, 1, "ausgerollt: Programmwiederholung 1")
        XCTAssertEqual(set.phases.count, 12, "2 + 3 x 3 + 1 Schritte")

        let names = try set.phases.map { try encoded($0)["partName"] as? String }
        let rounds = try set.phases.map { try encoded($0)["partRound"].flatMap(int) }
        let roundsOf = try set.phases.map { try encoded($0)["partRounds"].flatMap(int) }
        XCTAssertEqual(names, ["Aufwärmen", "Aufwärmen"] + Array(repeating: "Hauptteil", count: 9) + ["Ausklang"])
        XCTAssertEqual(rounds, [1, 1, 1, 1, 1, 2, 2, 2, 3, 3, 3, 1])
        XCTAssertEqual(roundsOf, [1, 1, 3, 3, 3, 3, 3, 3, 3, 3, 3, 1])

        // Hauptteil, erste Runde: Wiederholungsschritte mit workDuration 30, reps und bothSides uebernommen, Pause 45 unveraendert
        let main = Array(set.phases[2..<5])
        XCTAssertEqual(main.map(\.exerciseId), ["builtin.liegestuetze", "builtin.kniebeugen", "builtin.umgekehrtes-rudern"])
        XCTAssertEqual(main.map(\.reps), [12, 15, 10])
        XCTAssertEqual(main.map { $0.bothSides ?? false }, [false, false, true])
        XCTAssertEqual(main.map(\.workDuration), [30, 30, 30])
        XCTAssertEqual(main.map(\.restDuration), [45, 45, 45])
        // Zeitschritte ohne reps, Ausklang ohne Pause
        XCTAssertNil(set.phases[0].reps)
        XCTAssertEqual(set.phases[0].workDuration, 40)
        XCTAssertEqual(set.phases[11].exerciseId, "builtin.kindspose")
        XCTAssertEqual(set.phases[11].workDuration, 60)
        XCTAssertEqual(set.phases[11].restDuration, 0)
    }

    // MARK: - AC-6: Bestand ohne Teile

    /// Verhalten (Bestandsschutz): Ein Programm mit rounds und steps (Tabata) bleibt wie bisher: 2 Schritte, 4 Wiederholungen, keine Marken.
    func testAusrollenOhneTeileBleibtWieBisher() throws {
        let item: Json = ["kind": "program", "itemId": "claude.tabata-193", "revision": 1, "name": "Tabata klassisch", "symbol": "🔥",
                          "rounds": 4,
                          "steps": [["exerciseId": "builtin.burpees", "workSeconds": 20, "restSeconds": 10],
                                    ["exerciseId": "builtin.mountain-climbers", "workSeconds": 20, "restSeconds": 10]]]
        let json: Json = ["format": "hhhaven.delivery/1", "deliveryId": "193-tabata", "source": "claude",
                          "createdAt": "2026-12-05T10:15:00Z", "why": "Kurzes Intervalltraining.", "items": [item]]
        let set = try applied(try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: json)))
        XCTAssertEqual(set.phases.count, 2)
        XCTAssertEqual(set.repetitions, 4)
        for phase in set.phases {
            let keys = try encoded(phase)
            XCTAssertNil(keys["partName"]); XCTAssertNil(keys["partRound"]); XCTAssertNil(keys["partRounds"])
            XCTAssertNil(phase.reps)
        }
    }

    // MARK: - AC-5: Leser

    /// Verhalten: Der Leser nimmt Fassung 2 mit Teilen an und lehnt einen Schritt ohne Ende (weder workSeconds noch reps) ab.
    func testLeserNimmtFassung2UndLehntSchrittOhneEndeAb() throws {
        XCTAssertNoThrow(try readValid("program-kraft-zu-hause.json"), "Fassung 2 mit Teilen muss lesbar sein")
        XCTAssertThrowsError(try ClaudeDelivery.read(try fixtureData("invalid", "program-step-ohne-ende.json")),
                             "Schritt ohne workSeconds und reps muss abgelehnt werden")
    }

    // MARK: - AC-3: Hüfte öffnen

    /// Verhalten: "Hüfte öffnen": fuenf Schritte, jeder beide Seiten, 45 Sekunden, mit Hinweis, eine Runde.
    func testHuefteOeffnenIstBeideSeiten() throws {
        let set = try applied(try readValid("program-huefte-oeffnen.json"))
        XCTAssertEqual(set.name, "Hüfte öffnen")
        XCTAssertEqual(set.repetitions, 1)
        XCTAssertEqual(set.phases.count, 5)
        XCTAssertEqual(set.phases.map { $0.bothSides ?? false }, Array(repeating: true, count: 5))
        XCTAssertEqual(set.phases.map(\.workDuration), Array(repeating: 45, count: 5))
        XCTAssertEqual(set.phases.first?.hint, "Hüfte nach vorn sinken lassen.")
        XCTAssertEqual(set.phases.first?.exerciseId, "builtin.ausfallschritte")
    }

    // MARK: - AC-4: Header

    /// Verhalten: Beim Abholen meldet die App dem Dienst die Fassungen 1 und 2 im Kopf `X-Delivery-Formats`.
    func testAbholenSendetFormatHeader() async throws {
        let transport = FakeTransport(status: 204)
        let client = ServiceClient(baseURL: URL(string: "https://example.test")!, transport: transport)
        _ = try await client.claimDelivery(token: "tok-1", device: UUID())
        let sent = await transport.requests
        let request = try XCTUnwrap(sent.first, "keine Anfrage gesendet")
        XCTAssertEqual(request.url?.path, "/app/deliveries/claim")
        XCTAssertEqual(request.value(forHTTPHeaderField: "X-Delivery-Formats"), "1,2,3,4")
    }

    // MARK: - Marken der Phase

    /// Verhalten: Altes JSON ohne Marken dekodiert und kodiert ohne Marken; JSON mit Marken geht beim Dekodieren und Kodieren nicht verloren.
    func testPhaseMarkenRundreiseUndAltJson() throws {
        let plain = WorkoutPhase(name: "Planke", workDuration: 30, restDuration: 10, exerciseId: "builtin.planke")
        var old = try encoded(plain)
        for key in ["partName", "partRound", "partRounds"] { old.removeValue(forKey: key) }
        let decodedOld = try JSONDecoder().decode(WorkoutPhase.self, from: JSONSerialization.data(withJSONObject: old))
        XCTAssertEqual(decodedOld.name, "Planke")
        let again = try encoded(decodedOld)
        for key in ["partName", "partRound", "partRounds"] { XCTAssertNil(again[key], "Marke \(key) ohne Wert kodiert") }

        var marked = old
        marked["partName"] = "Hauptteil"; marked["partRound"] = 2; marked["partRounds"] = 3
        let decoded = try JSONDecoder().decode(WorkoutPhase.self, from: JSONSerialization.data(withJSONObject: marked))
        let out = try encoded(decoded)
        XCTAssertEqual(out["partName"] as? String, "Hauptteil")
        XCTAssertEqual(int(out["partRound"]), 2)
        XCTAssertEqual(int(out["partRounds"]), 3)
    }
}
