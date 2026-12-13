//
//  WirkungRunde7WorkoutTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #229 Runde 7 (AC-47, AC-3), Spec DOCS/specs/fast/feat-229-runde7-abdeckung-paare.md.
//  Wirkung der Schritt-Angaben INNERHALB eines Teils (`parts[].steps[]`): je Angabe eine Variante in
//  `Contracts/deliveries/vertrag/s1-kraft-zu-hause.json`, die genau diese Angabe aendert; Basis und Variante laufen im selben Test
//  ueber den echten Leser (`ClaudeDelivery.read`) und die echte Annahme (`apply`).
//
//  Neue Varianten (Aufgabe der gruenen Phase, bis dahin rot: "Variante ... fehlt"):
//    teil-uebung  -> change.path parts.1.steps.0.exerciseId  (builtin.liegestuetze durch eine andere Katalog-Uebung)
//    teil-arbeit  -> change.path parts.0.steps.0.workSeconds (40 durch einen kleineren Wert)
//    teil-pause   -> change.path parts.0.steps.0.restSeconds (10 durch einen kleineren Wert)
//    teil-seiten  -> change.path parts.1.steps.2.bothSides   (true durch false)
//  Phasen der Basis (ausgerollt): 0, 1 = Aufwaermen; 2 bis 10 = Hauptteil (drei Runden zu je drei Schritten, Schritt 2 jeder Runde
//  ist das umgekehrte Rudern mit bothSides); 11 = Ausklang.
//

import XCTest
import Foundation
@testable import Lean_Health_Timer

final class WirkungRunde7WorkoutTests: XCTestCase {

    private typealias Json = [String: Any]
    private typealias Phase = WorkoutProgramsView.SessionPhase
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let kraft = "s1-kraft-zu-hause.json"

    private struct Applied {
        let set: WorkoutSet
        let item: Json
    }

    /// `variant` nil = `delivery` des Paars, sonst `variants[name].delivery`; Fehler nennen die fehlende Variante.
    private func applied(_ variant: String? = nil, path: StaticString = #filePath) throws -> Applied {
        let dir = URL(fileURLWithPath: "\(path)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/vertrag").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: dir.appendingPathComponent(kraft))) as? Json)
        var source = root
        if let variant {
            let list = try XCTUnwrap(root["variants"] as? [Json], "\(kraft): variants fehlt")
            let names = list.compactMap { $0["name"] as? String }.joined(separator: ", ")
            source = try XCTUnwrap(list.first { $0["name"] as? String == variant },
                                   "\(kraft): Variante \(variant) fehlt (vorhanden: \(names))")
        }
        let label = "\(kraft) \(variant ?? "delivery")"
        let json = try XCTUnwrap(source["delivery"] as? Json, "\(label): delivery fehlt")
        let item = try XCTUnwrap((json["items"] as? [Json])?.first, "\(label): items[0] fehlt")
        let delivery = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: json))
        let empty = ClaudeApplyState(sets: [], presets: [], exercises: [], log: [])
        let (state, result) = apply(delivery, to: empty, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied, label)
        return Applied(set: try XCTUnwrap(state.sets.first, "\(label): kein Programm entstanden"), item: item)
    }

    /// Schritt `step` des Teils `part` aus der Lieferung (Rohform).
    private func step(_ entry: Applied, part: Int, step: Int) throws -> Json {
        let parts = try XCTUnwrap(entry.item["parts"] as? [Json], "parts fehlt")
        return try XCTUnwrap((parts[part]["steps"] as? [Json])?[step], "parts.\(part).steps.\(step) fehlt")
    }

    /// Verhalten (Runde 7, program.parts[].steps[].workSeconds): Die Arbeitszeit des ersten Schritts im ersten Teil gilt fuer
    /// diese Phase und die Gesamtdauer; der zweite Schritt desselben Teils bleibt gleich.
    func testTeilArbeitszeitWirkt() throws {
        let base = try applied(), variant = try applied("teil-arbeit")
        let a = try XCTUnwrap(try step(base, part: 0, step: 0)["workSeconds"] as? Int)
        let b = try XCTUnwrap(try step(variant, part: 0, step: 0)["workSeconds"] as? Int)
        XCTAssertNotEqual(a, b, "Paar: teil-arbeit ohne andere Arbeitszeit")
        XCTAssertEqual(Phase.work(phaseIndex: 0).seconds(in: base.set), Double(a))
        XCTAssertEqual(Phase.work(phaseIndex: 0).seconds(in: variant.set), Double(b))
        XCTAssertEqual(Phase.work(phaseIndex: 1).seconds(in: base.set), Phase.work(phaseIndex: 1).seconds(in: variant.set),
                       "der zweite Schritt darf sich nicht aendern")
        XCTAssertEqual(base.set.totalSeconds - variant.set.totalSeconds, (a - b) * base.set.repetitions, "Gesamtdauer folgt der Arbeitszeit")
    }

    /// Verhalten (Runde 7, program.parts[].steps[].restSeconds): Die Pause nach dem ersten Schritt des ersten Teils gilt fuer
    /// diese Phase und die Gesamtdauer; die Arbeitszeit bleibt.
    func testTeilPauseWirkt() throws {
        let base = try applied(), variant = try applied("teil-pause")
        let a = try XCTUnwrap(try step(base, part: 0, step: 0)["restSeconds"] as? Int)
        let b = try XCTUnwrap(try step(variant, part: 0, step: 0)["restSeconds"] as? Int)
        XCTAssertNotEqual(a, b, "Paar: teil-pause ohne andere Pause")
        XCTAssertEqual(Phase.rest(phaseIndex: 0).seconds(in: base.set), Double(a))
        XCTAssertEqual(Phase.rest(phaseIndex: 0).seconds(in: variant.set), Double(b))
        XCTAssertEqual(Phase.work(phaseIndex: 0).seconds(in: base.set), Phase.work(phaseIndex: 0).seconds(in: variant.set))
        XCTAssertEqual(base.set.totalSeconds - variant.set.totalSeconds, (a - b) * base.set.repetitions, "Gesamtdauer folgt der Pause")
    }

    /// Verhalten (Runde 7, program.parts[].steps[].exerciseId): Die Uebung des ersten Schritts im Hauptteil kommt aus dem Katalog.
    /// Der Hauptteil hat drei Runden zu je drei Schritten; die geaenderte Uebung gilt deshalb in jeder Runde (Phasen 2, 5 und 8),
    /// alle anderen Phasen behalten ihre Uebung.
    func testTeilUebungKommtAusDemKatalog() throws {
        let base = try applied(), variant = try applied("teil-uebung")
        let a = try XCTUnwrap(try step(base, part: 1, step: 0)["exerciseId"] as? String)
        let b = try XCTUnwrap(try step(variant, part: 1, step: 0)["exerciseId"] as? String)
        XCTAssertNotEqual(a, b, "Paar: teil-uebung ohne andere Uebung")
        let name = try XCTUnwrap(ExerciseDatabase.info(forId: b), "Katalog kennt \(b) nicht").name
        XCTAssertEqual(base.set.phases.count, variant.set.phases.count, "gleiche Zahl an Phasen")
        let changed = [2, 5, 8]
        for index in changed {
            XCTAssertEqual(base.set.phases[index].exerciseId, a, "Basis Phase \(index)")
            XCTAssertEqual(variant.set.phases[index].exerciseId, b, "teil-uebung Phase \(index)")
            XCTAssertEqual(variant.set.phases[index].name, name, "Name aus dem Katalog in Phase \(index)")
            XCTAssertNotEqual(base.set.phases[index].name, variant.set.phases[index].name, "Andere Uebung, gleicher Name in Phase \(index)")
        }
        let others = base.set.phases.indices.filter { !changed.contains($0) }
        for index in others {
            XCTAssertEqual(base.set.phases[index].exerciseId, variant.set.phases[index].exerciseId, "Phase \(index) darf sich nicht aendern")
            XCTAssertEqual(base.set.phases[index].name, variant.set.phases[index].name, "Phase \(index) darf ihren Namen nicht aendern")
        }
    }

    /// Verhalten (Runde 7, program.parts[].steps[].bothSides): Das umgekehrte Rudern im Hauptteil hat mit `bothSides: true` zwei Seiten
    /// mit Wechselzeit in jeder der drei Runden, mit der Variante `teil-seiten` (false) einen Durchgang und eine kuerzere Gesamtdauer.
    func testTeilSeitenwechselWirkt() throws {
        let base = try applied(), variant = try applied("teil-seiten")
        XCTAssertEqual(try step(base, part: 1, step: 2)["bothSides"] as? Bool, true, "Paar: Basis ohne bothSides true")
        XCTAssertEqual(try step(variant, part: 1, step: 2)["bothSides"] as? Bool, false, "Paar: teil-seiten ohne bothSides false")
        let rows = [4, 7, 10]
        for index in rows {
            XCTAssertTrue(base.set.phases[index].isBothSides, "Basis Phase \(index): zwei Seiten")
            XCTAssertFalse(variant.set.phases[index].isBothSides, "teil-seiten Phase \(index): ein Durchgang")
            XCTAssertEqual(SideSequence.afterEnd(of: .right, bothSides: base.set.phases[index].isBothSides), .advance(to: .switching))
            XCTAssertEqual(SideSequence.afterEnd(of: .right, bothSides: variant.set.phases[index].isBothSides), .exerciseDone)
        }
        XCTAssertGreaterThan(base.set.totalSeconds, variant.set.totalSeconds, "zweite Seite und Wechsel fehlen in der Dauer")
    }
}
