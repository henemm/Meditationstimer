//
//  KetteWorkoutTests.swift
//  LeanHealthTimerTests
//
//  #234 (S12 Schnitt 2, Epic #160): Wirkungsnachweis Workout.
//  Spec: DOCS/specs/fast/feat-234-wirkungsnachweis-workout.md, Abschnitt 5.
//  Liest `delivery` bzw. `variants[name].delivery` der Paar-Dateien unter Contracts/deliveries/vertrag/ ueber den echten
//  Leser (`ClaudeDelivery.read`) und die echte Annahme (`apply`). Erwartungswerte kommen aus derselben Lieferung.
//

import XCTest
import Foundation
@testable import Lean_Health_Timer

final class KetteWorkoutTests: XCTestCase {

    private typealias Json = [String: Any]
    private typealias Phase = WorkoutProgramsView.SessionPhase
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private let tabata = "zusatz-s1-tabata-klassisch.json"
    private let kraft = "s1-kraft-zu-hause.json"
    private let seiten = "zusatz-s1-seitenwechsel.json"

    // MARK: - Hilfen

    /// Eine Lieferung aus dem Paar: gelesen und angenommen (`set`), dazu ihr Programm-Eintrag als JSON (`item`).
    private struct Applied {
        let set: WorkoutSet
        let item: [String: Any]
    }

    /// `variant` nil = `delivery` des Paars, sonst `variants[name].delivery`.
    private func applied(_ file: String, _ variant: String? = nil, path: StaticString = #filePath) throws -> Applied {
        let dir = URL(fileURLWithPath: "\(path)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/vertrag").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: dir.appendingPathComponent(file))) as? Json)
        var source = root
        if let variant {
            let list = try XCTUnwrap(root["variants"] as? [Json], "\(file): variants fehlt")
            source = try XCTUnwrap(list.first { $0["name"] as? String == variant }, "\(file): Variante \(variant) fehlt")
        }
        let label = "\(file) \(variant ?? "delivery")"
        let json = try XCTUnwrap(source["delivery"] as? Json, "\(label): delivery fehlt")
        let item = try XCTUnwrap((json["items"] as? [Json])?.first, "\(label): items[0] fehlt")
        let delivery = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: json))
        let empty = ClaudeApplyState(sets: [], presets: [], exercises: [], log: [])
        let (state, result) = apply(delivery, to: empty, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied, label)
        return Applied(set: try XCTUnwrap(state.sets.first, "\(label): kein Programm entstanden"), item: item)
    }

    private func steps(_ item: Json) throws -> [Json] { try XCTUnwrap(item["steps"] as? [Json], "steps fehlt") }
    private func parts(_ item: Json) throws -> [Json] { try XCTUnwrap(item["parts"] as? [Json], "parts fehlt") }
    private func int(_ json: Json, _ key: String) throws -> Int { try XCTUnwrap(json[key] as? Int, "\(key) fehlt") }

    // MARK: - Schritt nach Zeit

    /// Verhalten: `workSeconds` bestimmt die Dauer der ersten Arbeitsphase in der Zeitrechnung des Abspielers; der Schritt
    /// endet genau dann von selbst. Zwei Lieferungen mit verschiedener Arbeitszeit laufen verschieden lang.
    func testArbeitszeitWirkt() throws {
        let base = try applied(tabata), short = try applied(tabata, "arbeit-kurz")
        let baseWork = try int(try steps(base.item)[0], "workSeconds"), shortWork = try int(try steps(short.item)[0], "workSeconds")
        XCTAssertNotEqual(baseWork, shortWork, "Paar: arbeit-kurz ohne andere Arbeitszeit")
        for (entry, work) in [(base, baseWork), (short, shortWork)] {
            XCTAssertEqual(Phase.work(phaseIndex: 0).seconds(in: entry.set), Double(work))
            let timing = SideStepTiming(phase: entry.set.phases[0], part: .right)
            XCTAssertFalse(timing.isFinished(elapsed: Double(work) - 0.5), "Schritt endet vor \(work) s")
            XCTAssertTrue(timing.isFinished(elapsed: Double(work)), "Schritt endet nicht nach \(work) s")
        }
        XCTAssertEqual(base.set.totalSeconds - short.set.totalSeconds, (baseWork - shortWork) * base.set.repetitions,
                       "Gesamtdauer folgt der Arbeitszeit nicht")
    }

    /// Verhalten: `restSeconds` bestimmt die Dauer der ersten Pause; zwei Lieferungen mit verschiedener Pause pausieren
    /// verschieden lang, die Arbeitsphase bleibt gleich.
    func testPauseWirkt() throws {
        let base = try applied(tabata), short = try applied(tabata, "pause-kurz")
        let baseRest = try int(try steps(base.item)[0], "restSeconds"), shortRest = try int(try steps(short.item)[0], "restSeconds")
        XCTAssertNotEqual(baseRest, shortRest, "Paar: pause-kurz ohne andere Pause")
        XCTAssertEqual(Phase.rest(phaseIndex: 0).seconds(in: base.set), Double(baseRest))
        XCTAssertEqual(Phase.rest(phaseIndex: 0).seconds(in: short.set), Double(shortRest))
        XCTAssertEqual(Phase.work(phaseIndex: 0).seconds(in: base.set), Phase.work(phaseIndex: 0).seconds(in: short.set))
        XCTAssertEqual(base.set.totalSeconds - short.set.totalSeconds, (baseRest - shortRest) * base.set.repetitions,
                       "Gesamtdauer folgt der Pause nicht")
    }

    // MARK: - Rundenzahl

    /// Verhalten: `rounds` des Programms ergibt die Wiederholungen des Programms (4 / 2) und die Gesamtdauer.
    func testRundenWirken() throws {
        let base = try applied(tabata), two = try applied(tabata, "runden-2")
        XCTAssertNotEqual(try int(base.item, "rounds"), try int(two.item, "rounds"), "Paar: runden-2 ohne andere Rundenzahl")
        for entry in [base, two] {
            let rounds = try int(entry.item, "rounds")
            let round = try steps(entry.item).reduce(0) { $0 + (try int($1, "workSeconds")) + (try int($1, "restSeconds")) }
            XCTAssertEqual(entry.set.repetitions, rounds)
            XCTAssertEqual(entry.set.phases.count, try steps(entry.item).count, "Schritte werden nicht je Runde vervielfacht")
            XCTAssertEqual(entry.set.totalSeconds, rounds * round, "Gesamtdauer = Runden x Dauer einer Runde")
        }
        XCTAssertEqual(base.set.repetitions, 4)
        XCTAssertEqual(two.set.repetitions, 2)
    }

    /// Verhalten: `parts[].rounds` rollt die Schritte des Teils je Runde aus (12 / 14 Schritte) und setzt die Marken
    /// `partRound` und `partRounds` (1 / 2 Runden im ersten Teil).
    func testTeilRundenRollenAus() throws {
        let base = try applied(kraft), twice = try applied(kraft, "teil-runden-2")
        for entry in [base, twice] {
            let all = try parts(entry.item)
            let expected = try all.reduce(0) { $0 + (try int($1, "rounds")) * (try XCTUnwrap($1["steps"] as? [Json])).count }
            let first = all[0], firstRounds = try int(first, "rounds")
            let firstSteps = try XCTUnwrap(first["steps"] as? [Json]).count
            XCTAssertEqual(entry.set.repetitions, 1, "ausgerollt: Programmwiederholung 1")
            XCTAssertEqual(entry.set.phases.count, expected)
            let head = Array(entry.set.phases.prefix(firstRounds * firstSteps))
            XCTAssertEqual(head.map(\.partRounds), Array(repeating: firstRounds, count: head.count))
            XCTAssertEqual(head.map(\.partRound), (1...firstRounds).flatMap { Array(repeating: $0, count: firstSteps) })
            XCTAssertEqual(Set(head.map(\.partName)), [first["name"] as? String])
            XCTAssertNotEqual(entry.set.phases[head.count].partName, first["name"] as? String, "naechster Teil beginnt nicht")
        }
        XCTAssertEqual(base.set.phases.count, 12)
        XCTAssertEqual(twice.set.phases.count, 14)
        XCTAssertEqual(base.set.phases[0].partRounds, 1)
        XCTAssertEqual(twice.set.phases[0].partRounds, 2)
    }

    // MARK: - Seitenwechsel

    /// Verhalten: `bothSides: false` verhaelt sich wie ohne Angabe (ein Durchgang, gleiche Dauer); `bothSides: true` hat
    /// zwei Seiten mit Wechselzeit dazwischen.
    func testSeitenAusGleichtOhneAngabe() throws {
        let base = try applied(tabata), off = try applied(tabata, "seiten-aus"), on = try applied(tabata, "seiten-an")
        XCTAssertNil(try steps(base.item)[0]["bothSides"], "Paar: Basis traegt bothSides")
        XCTAssertEqual(try steps(off.item)[0]["bothSides"] as? Bool, false)
        XCTAssertEqual(try steps(on.item)[0]["bothSides"] as? Bool, true)

        let plain = base.set.phases[0], without = off.set.phases[0], with = on.set.phases[0]
        XCTAssertFalse(without.isBothSides)
        XCTAssertEqual(without.bothSides, plain.bothSides, "bothSides false wird anders gespeichert als ohne Angabe")
        XCTAssertEqual(without.totalStepSeconds, plain.totalStepSeconds)
        XCTAssertEqual(off.set.totalSeconds, base.set.totalSeconds)
        XCTAssertEqual(SideSequence.afterEnd(of: .right, bothSides: without.isBothSides), .exerciseDone, "ein Durchgang")
        XCTAssertEqual(SideSequence.afterEnd(of: .right, bothSides: plain.isBothSides), .exerciseDone)

        XCTAssertTrue(with.isBothSides)
        XCTAssertEqual(SideSequence.afterEnd(of: .right, bothSides: with.isBothSides), .advance(to: .switching))
        XCTAssertEqual(SideSequence.afterEnd(of: .switching, bothSides: with.isBothSides), .advance(to: .left))
        XCTAssertEqual(SideSequence.afterEnd(of: .left, bothSides: with.isBothSides), .exerciseDone)
        XCTAssertEqual(Phase.work(phaseIndex: 0).seconds(in: on.set, part: .switching), Double(WorkoutPhase.switchSeconds))
        XCTAssertEqual(with.totalStepSeconds, 2 * with.workDuration + WorkoutPhase.switchSeconds + with.restDuration)
        XCTAssertEqual(on.set.totalSeconds - base.set.totalSeconds,
                       (with.workDuration + WorkoutPhase.switchSeconds) * on.set.repetitions, "zweite Seite und Wechsel fehlen in der Dauer")
    }

    /// #341 AC-1 (Lieferprobe): Einseitige Uebungen ohne Seite im Namen werden angenommen und laufen als ein Schritt mit
    /// zwei Seiten, nach Zeit und nach Wiederholungen; die letzte Uebung bleibt einseitig (AC-9).
    func testSeitenloseUebungenLaufenMitZweiSeiten() throws {
        let entry = try applied(seiten)
        XCTAssertEqual(entry.set.phases.map(\.name), ["Seitliche Planke", "Bulgarische Split-Kniebeugen", "Planke"])
        XCTAssertEqual(entry.set.phases.map(\.isBothSides), [true, true, false])
        XCTAssertEqual(entry.set.phases.map(\.reps), [nil, 6, nil])
        XCTAssertEqual(entry.set.phases[0].totalStepSeconds, 2 * 10 + WorkoutPhase.switchSeconds + 5)
        XCTAssertEqual(SideSequence.afterEnd(of: .right, bothSides: entry.set.phases[2].isBothSides), .exerciseDone)
    }

    // MARK: - Uebung

    /// Verhalten: `exerciseId` bestimmt die Uebung des Schritts; ihr Name kommt aus dem Katalog. Zwei verschiedene
    /// Kennungen ergeben zwei verschiedene Namen.
    func testUebungsnameKommtAusDemKatalog() throws {
        let base = try applied(tabata), other = try applied(tabata, "uebung")
        var names: [String] = []
        for entry in [base, other] {
            let id = try XCTUnwrap(try steps(entry.item)[0]["exerciseId"] as? String)
            let catalog = try XCTUnwrap(ExerciseDatabase.info(forId: id), "Katalog kennt \(id) nicht")
            let phase = entry.set.phases[0]
            XCTAssertEqual(phase.exerciseId, id)
            XCTAssertEqual(phase.name, catalog.name, "Name der Phase ist nicht der Katalogname von \(id)")
            let shown = ExerciseDatabase.displayName(exerciseId: phase.exerciseId, storedName: phase.name)
            XCTAssertFalse(shown.isEmpty)
            names.append(phase.name)
        }
        XCTAssertNotEqual(names[0], names[1], "Andere Uebung, gleicher Name")
    }

    // MARK: - Eigene Uebung (exercise_define, Abschnitt 7)

    private let wandengel = "zusatz-s1-uebung-wandengel.json"

    /// Liest die Uebungs-Lieferung des Paars, nimmt sie an und legt den Zustand in eine eigene Ablage (wie `ClaudeStore`).
    private func storedExercise(_ variant: String?, in defaults: UserDefaults,
                                path: StaticString = #filePath) throws -> (id: String, name: String, nameEn: String?) {
        let dir = URL(fileURLWithPath: "\(path)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/vertrag").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: dir.appendingPathComponent(wandengel))) as? Json)
        var source = root
        if let variant {
            source = try XCTUnwrap((root["variants"] as? [Json])?.first { $0["name"] as? String == variant }, "Variante \(variant) fehlt")
        }
        let json = try XCTUnwrap(source["delivery"] as? Json)
        let item = try XCTUnwrap((json["items"] as? [Json])?.first)
        let delivery = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: json))
        let (state, result) = apply(delivery, to: ClaudeApplyState(sets: [], presets: [], exercises: [], log: []),
                                    lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied)
        XCTAssertEqual(state.exercises.count, 1, "keine Uebung entstanden")
        defaults.set(try JSONEncoder().encode(ClaudeStoredState(exercises: state.exercises, log: [])), forKey: ClaudeStore.stateKey)
        return (try XCTUnwrap(item["itemId"] as? String), try XCTUnwrap(item["name"] as? String), item["nameEn"] as? String)
    }

    private func langBundle(_ code: String) throws -> Bundle {
        let path = try XCTUnwrap(Bundle(for: Tracker.self).path(forResource: code, ofType: "lproj"), "\(code).lproj fehlt")
        return try XCTUnwrap(Bundle(path: path))
    }

    private func isolatedDefaults() -> UserDefaults {
        let name = "KetteWorkoutTests.\(UUID().uuidString)"
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: name) }
        return UserDefaults(suiteName: name)!
    }

    /// Verhalten: Bei englischer App-Sprache zeigt die Namensaufloesung der gelieferten Uebung `nameEn`, bei deutscher
    /// `name`; fehlt `nameEn`, gilt auch englisch `name`.
    func testNameEnWirktBeiEnglischerSprache() throws {
        let en = try langBundle("en"), de = try langBundle("de")
        let withEn = isolatedDefaults(), withoutEn = isolatedDefaults()
        let a = try storedExercise("name-en", in: withEn), b = try storedExercise(nil, in: withoutEn)
        let nameEn = try XCTUnwrap(a.nameEn, "Paar: Variante name-en ohne nameEn")
        XCTAssertNotEqual(nameEn, a.name)
        XCTAssertNil(b.nameEn, "Paar: Basis traegt nameEn")
        XCTAssertEqual(ExerciseDatabase.displayName(exerciseId: a.id, storedName: a.name, bundle: en, defaults: withEn), nameEn)
        XCTAssertEqual(ExerciseDatabase.displayName(exerciseId: a.id, storedName: a.name, bundle: de, defaults: withEn), a.name)
        XCTAssertEqual(ExerciseDatabase.displayName(exerciseId: b.id, storedName: b.name, bundle: en, defaults: withoutEn), b.name)
    }
}
