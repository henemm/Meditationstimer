//
//  KetteMeditationUnitTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #235 (S12 Wirkungsnachweis, Schnitt 3: Meditation, Teil von #229, Epic #160).
//  Spec: DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md, AC-S3-2, AC-S3-3, Tabelle "Wirkung je Angabe"
//  (Ebene Unit), Test Plan "Unit".
//
//  Lieferungen kommen ausschliesslich aus den Paar-Dateien unter Contracts/deliveries/vertrag/ (Basis `delivery`,
//  `variants[name].delivery`), so wie der Dienst sie erzeugt. Sie laufen den App-Weg: ClaudeDelivery.read -> apply ->
//  AtemView.Preset -> FlowSpec(preset). Jeder Test vergleicht Basis und Variante und fordert ein verschiedenes Ergebnis;
//  gewollte Gleichheit nur bei `type-breath` und `bell-leer` (Spec).
//
//  Neue API (baut der Developer):
//   - `AtemView.endGongPlays(manual: Bool, endGong: Bool?) -> Bool` (static)
//   - `AtemView.bellSound(soft: Bool?) -> String` (static): true -> "glocke:soft", false/nil -> "glocke:normal"
//   - #308: `AtemView.bellSound(soft: Bool?, first: Bool = false)`: first -> "gong-ende:soft"/"gong-ende:normal". Solange `first:`
//     fehlt, scheitert die Unit-Suite schon am Kompilieren (erwarteter RED-Zustand fuer die neue Signatur).
//   - #340: `AtemView.GongPlayer.volume(named: String = IntervalBells.sound, soft:arguments:)`: leise 0,5 nur fuer `glocke`,
//     sonst 0,35; normal 1 (jeweils x Testmodus-Faktor).
//

import XCTest
import Foundation
@testable import Lean_Health_Timer

final class KetteMeditationUnitTests: XCTestCase {

    private typealias Json = [String: Any]
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private static let s2 = "s2-wim-hof-runden.json"
    private static let s4 = "s4-zazen-25.json"
    private static let s5 = "s5-koerperreise-am-abend.json"
    private static let kreisFlach = "zusatz-s2-kreis-flach.json"
    private static let abendatem = "zusatz-s2-abendatem-kreis.json"
    private static let gehen = "zusatz-s4-gehmeditation.json"
    private static let sitzenAusklang = "zusatz-s4-sitzen-ausklang.json"
    private static let einschlafen = "zusatz-s4-einschlafen-still.json"
    private static let stilleKurz = "zusatz-s4-stille-kurz.json"

    // MARK: - Lesehilfe Paar-Dateien (eigene Hilfe, ChainDelivery.swift gehoert dem UI-Target)

    private func pairRoot(_ file: String, path: StaticString = #filePath) throws -> Json {
        let url = URL(fileURLWithPath: "\(path)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/vertrag/\(file)").standardized
        guard let data = try? Data(contentsOf: url) else {
            throw PairError("\(file): Datei fehlt unter \(url.path)")
        }
        guard let root = try JSONSerialization.jsonObject(with: data) as? Json else {
            throw PairError("\(file): kein lesbares JSON-Objekt")
        }
        return root
    }

    private struct PairError: Error, CustomStringConvertible {
        let description: String
        init(_ text: String) { description = "KetteMeditation: " + text }
    }

    /// Basis-Lieferung (`delivery`) als JSON-Objekt.
    private func baseDelivery(_ file: String) throws -> Json {
        guard let delivery = try pairRoot(file)["delivery"] as? Json else {
            throw PairError("\(file): Schluessel delivery fehlt (Paar noch nicht erzeugt)")
        }
        return delivery
    }

    /// Lieferung einer Variante (`variants[name].delivery`).
    private func variantDelivery(_ file: String, _ name: String) throws -> Json {
        guard let list = try pairRoot(file)["variants"] as? [Json] else {
            throw PairError("\(file): Schluessel variants fehlt")
        }
        guard let entry = list.first(where: { $0["name"] as? String == name }) else {
            let names = list.compactMap { $0["name"] as? String }.joined(separator: ", ")
            throw PairError("\(file): Variante \(name) fehlt (vorhanden: \(names))")
        }
        guard let delivery = entry["delivery"] as? Json else {
            throw PairError("\(file): variants[\(name)].delivery fehlt")
        }
        return delivery
    }

    /// App-Weg: Lieferung lesen und uebernehmen, entstandene Atemuebung zurueckgeben.
    private func preset(from delivery: Json, _ label: String,
                        file: StaticString = #filePath, line: UInt = #line) throws -> AtemView.Preset {
        var copy = delivery
        copy["deliveryId"] = UUID().uuidString.lowercased()
        let read = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: copy))
        let start = ClaudeApplyState(sets: [], presets: [], exercises: [], log: [])
        let (next, result) = apply(read, to: start, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied, "\(label): Lieferung nicht uebernommen", file: file, line: line)
        return try XCTUnwrap(next.presets.last, "\(label): keine Atemuebung entstanden", file: file, line: line)
    }

    private func base(_ file: String) throws -> AtemView.Preset {
        try preset(from: try baseDelivery(file), "\(file) Basis")
    }

    private func variant(_ file: String, _ name: String) throws -> AtemView.Preset {
        try preset(from: try variantDelivery(file, name), "\(file) \(name)")
    }

    private func allSteps(_ spec: FlowSpec) -> [FlowStep] {
        var result: [FlowStep] = []
        for section in spec.sections {
            for _ in 0..<max(section.rounds, 1) { result += section.steps }
        }
        return result
    }

    private func bellSteps(_ spec: FlowSpec) -> [FlowStep] {
        spec.sections.flatMap(\.steps).filter { $0.cue == .bell }
    }

    // MARK: - Flache Atemuebung (zusatz-s2-kreis-flach)

    /// Verhalten: Andere flache Atemzeiten ergeben andere Schrittdauern und eine andere Gesamtdauer.
    func testFlacheZeitenAendernFlowSpec() throws {
        let a = FlowSpec(try base(Self.kreisFlach))
        let b = FlowSpec(try variant(Self.kreisFlach, "zeiten-flach-anders"))
        XCTAssertNotEqual(a.sections.map { $0.steps.map(\.seconds) }, b.sections.map { $0.steps.map(\.seconds) },
                          "zeiten-flach-anders: Schrittdauern muessen sich unterscheiden")
        XCTAssertNotEqual(a.totalSeconds, b.totalSeconds, "zeiten-flach-anders: Gesamtdauer muss sich unterscheiden")
    }

    /// Verhalten: Flache `rounds: 1` ergibt eine Runde statt vier; die Sitzung ist kuerzer.
    func testFlacheRoundsAendernFlowSpec() throws {
        let a = FlowSpec(try base(Self.kreisFlach))
        let b = FlowSpec(try variant(Self.kreisFlach, "rounds-flach-1"))
        XCTAssertEqual(a.sections.map(\.rounds).reduce(0, +), 4, "Basis Box mit Kreis: vier Runden")
        XCTAssertEqual(b.sections.map(\.rounds).reduce(0, +), 1, "rounds-flach-1: genau eine Runde")
        XCTAssertLessThan(b.totalSeconds, a.totalSeconds)
    }

    /// Verhalten (gewollte Gleichheit): `type: breath` ausdruecklich (Abendatem, Abschnitt 1) ergibt dieselbe Folge wie ohne `type`;
    /// Gegenprobe: `type: silence` (Zazen) ergibt Stille statt Atemphasen.
    func testTypeBreathErgibtGleicheFolge() throws {
        let a = FlowSpec(try base(Self.abendatem))
        let b = FlowSpec(try variant(Self.abendatem, "type-breath"))
        XCTAssertEqual(a.sections, b.sections, "type-breath: Folge muss gleich der ohne type sein")
        XCTAssertEqual(a.totalSeconds, b.totalSeconds)
        XCTAssertTrue(allSteps(a).contains { $0.cue == .inhale }, "Atemuebung hat Einatmen-Schritte")

        let stille = FlowSpec(try base(Self.s4))
        XCTAssertFalse(allSteps(stille).contains { $0.cue == .inhale }, "type silence: keine Atemphasen")
        XCTAssertTrue(allSteps(stille).contains { $0.cue == .rest }, "type silence: Stille-Schritte")
    }

    // MARK: - Abschnitte und Folge (s2)

    /// Verhalten: Folge-`rounds: 1` spielt die drei Abschnitte einmal statt dreimal.
    func testFolgeRoundsAendertSchrittzahl() throws {
        let a = FlowSpec(try base(Self.s2))
        let b = FlowSpec(try variant(Self.s2, "folge-rounds-1"))
        XCTAssertEqual(a.sections.count, 9, "Basis: 3 Folgerunden x 3 Abschnitte")
        XCTAssertEqual(b.sections.count, 3, "folge-rounds-1: Folge einmal")
        XCTAssertLessThan(allSteps(b).count, allSteps(a).count)
    }

    /// Verhalten: Ein-/Ausatmen 3/3 statt 2/2 aendert die Dauer des ersten Schritts.
    func testAtemzeitenAendernSchrittdauer() throws {
        let a = FlowSpec(try base(Self.s2))
        let b = FlowSpec(try variant(Self.s2, "atemzeiten-3-3"))
        let first = try XCTUnwrap(a.sections.first?.steps.first)
        let firstVariant = try XCTUnwrap(b.sections.first?.steps.first)
        XCTAssertEqual(first.cue, .inhale)
        XCTAssertEqual(first.seconds, 2, "Basis: Einatmen 2 s")
        XCTAssertEqual(firstVariant.seconds, 3, "atemzeiten-3-3: Einatmen 3 s")
        XCTAssertNotEqual(a.totalSeconds, b.totalSeconds)
    }

    /// Verhalten: Halten bis Tippen ist ein Schritt ohne Dauer; ohne `untilTap` wird es festes Halten (5 s),
    /// die Gesamtdauer waechst.
    func testUntilTapFlowStepHatKeineDauer() throws {
        let a = FlowSpec(try base(Self.s2))
        let b = FlowSpec(try variant(Self.s2, "untiltap-weg"))
        let hold = try XCTUnwrap(a.sections.dropFirst().first?.steps.first, "Basis: zweiter Abschnitt fehlt")
        XCTAssertEqual(hold.untilTap, true, "Basis: zweiter Abschnitt ist Halten bis Tippen")
        XCTAssertEqual(hold.seconds, 0, "Halten bis Tippen hat keine Dauer")
        let second = try XCTUnwrap(b.sections.dropFirst().first, "Variante: zweiter Abschnitt fehlt")
        XCTAssertFalse(second.steps.contains { $0.untilTap == true }, "untiltap-weg: kein Halten bis Tippen mehr")
        XCTAssertEqual(b.totalSeconds - a.totalSeconds, 3 * 5, "untiltap-weg: drei Folgerunden je 5 s laenger")
        XCTAssertEqual(second.steps.reduce(0) { $0 + $1.seconds } * max(second.rounds, 1), 5,
                       "untiltap-weg: zweiter Abschnitt dauert 5 s")
        XCTAssertGreaterThan(b.totalSeconds, a.totalSeconds)
    }

    // MARK: - Stille und Glocken (s4 und Zusatzpaare)

    /// Verhalten: Stille `seconds` aendert die Gesamtdauer.
    func testStilleSecondsAendernGesamtdauer() throws {
        let a = FlowSpec(try base(Self.s4))
        let b = FlowSpec(try variant(Self.s4, "stille-seconds-60"))
        XCTAssertEqual(a.totalSeconds, 1620, "Basis Zazen 25: 25 + 2 min")
        XCTAssertEqual(b.totalSeconds, 180, "stille-seconds-60: 1 + 2 min")

        let c = FlowSpec(try base(Self.einschlafen))
        let d = FlowSpec(try variant(Self.einschlafen, "stille-seconds-anders"))
        XCTAssertNotEqual(c.totalSeconds, d.totalSeconds, "einschlafen stille-seconds-anders: Gesamtdauer verschieden")
    }

    /// Verhalten: `bell.atStart: false` laesst die Glocke am Abschnittsanfang weg; Intervallglocken bleiben.
    func testAtStartFalseOhneGlockenschritt() throws {
        let a = FlowSpec(try base(Self.gehen))
        let b = FlowSpec(try variant(Self.gehen, "bell-atstart-false"))
        XCTAssertEqual(bellSteps(b).count, bellSteps(a).count - 1, "Gehmeditation: eine Anfangsglocke weniger")
        XCTAssertTrue(a.bellOffsets.contains(0), "Gehmeditation Basis: Glocke bei 0 s")
        XCTAssertFalse(b.bellOffsets.contains(0), "Gehmeditation bell-atstart-false: keine Glocke bei 0 s")

        let zazen = FlowSpec(try base(Self.s4))
        let ohne = FlowSpec(try variant(Self.s4, "bell-atstart-false"))
        XCTAssertEqual(bellSteps(ohne).count, bellSteps(zazen).count - 1, "Zazen: eine Anfangsglocke weniger")
        XCTAssertFalse(ohne.bellOffsets.contains(0), "Zazen bell-atstart-false: keine Glocke bei 0 s")
        for offset in [300, 600, 900, 1200] {
            XCTAssertTrue(ohne.bellOffsets.contains(offset), "Intervallglocke bei \(offset) s muss bleiben")
        }
    }

    /// Verhalten: `bell.everyMinutes` bestimmt Zahl und Lage der Intervallglocken.
    func testEveryMinutesBellOffsets() throws {
        let a = FlowSpec(try base(Self.s4))
        let b = FlowSpec(try variant(Self.s4, "bell-everyminutes-fehlt"))
        XCTAssertEqual(a.bellOffsets, [0, 300, 600, 900, 1200, 1500], "Basis Zazen 25: Glocke alle 5 min + Ausklang")
        XCTAssertFalse(b.bellOffsets.contains(300), "bell-everyminutes-fehlt: keine Intervallglocke")
        XCTAssertNotEqual(a.bellOffsets, b.bellOffsets)

        let c = FlowSpec(try base(Self.gehen))
        let d = FlowSpec(try variant(Self.gehen, "bell-everyminutes-anders"))
        XCTAssertNotEqual(c.bellOffsets, d.bellOffsets, "Gehmeditation bell-everyminutes-anders: andere Glockenzeiten")
    }

    /// Verhalten: `bell: {}` wirkt wie ohne `bell` (keine Glocke; gewollte Gleichheit), aber anders als die Basis mit
    /// Anfangsglocke.
    func testLeeresBellWirktWieImCode() throws {
        for file in [Self.s4, Self.einschlafen] {
            let baseSpec = FlowSpec(try base(file))
            let leerDelivery = try variantDelivery(file, "bell-leer")
            let leer = FlowSpec(try preset(from: leerDelivery, "\(file) bell-leer"))
            let ohne = FlowSpec(try preset(from: removingEmptyBells(leerDelivery), "\(file) ohne bell"))
            XCTAssertTrue(containsEmptyBell(leerDelivery), "\(file) bell-leer: Lieferung traegt kein bell: {}")
            XCTAssertEqual(leer.sections, ohne.sections, "\(file): bell {} muss wie ohne bell wirken")
            XCTAssertNotEqual(baseSpec.bellOffsets, leer.bellOffsets, "\(file): Basis mit Anfangsglocke vs. bell {}")
            XCTAssertLessThan(bellSteps(leer).count, bellSteps(baseSpec).count)
        }
    }

    private func sectionsOf(_ delivery: Json) -> [Json] {
        let items = delivery["items"] as? [Json] ?? []
        return items.first?["sections"] as? [Json] ?? []
    }

    private func containsEmptyBell(_ delivery: Json) -> Bool {
        sectionsOf(delivery).contains { ($0["bell"] as? Json)?.isEmpty == true }
    }

    private func removingEmptyBells(_ delivery: Json) -> Json {
        var copy = delivery
        guard var items = copy["items"] as? [Json], var item = items.first,
              let sections = item["sections"] as? [Json] else { return copy }
        item["sections"] = sections.map { section -> Json in
            var s = section
            if (s["bell"] as? Json)?.isEmpty == true { s.removeValue(forKey: "bell") }
            return s
        }
        items[0] = item
        copy["items"] = items
        return copy
    }

    // MARK: - Klang-Entscheidung (AC-S3-3)

    /// Verhalten: Schlussgong bei Abschnitten folgt `endGong` (true/fehlt = ja, false = nein).
    func testSchlussgongEntscheidungMitAbschnitten() throws {
        let cases: [(String, String, Bool, Bool)] = [
            (Self.s4, "endgong-false", true, false),
            (Self.s5, "endgong-true", false, true),
            (Self.sitzenAusklang, "endgong-false", true, false),
        ]
        for (file, name, baseGong, variantGong) in cases {
            let a = try base(file)
            let b = try variant(file, name)
            XCTAssertEqual(AtemView.endGongPlays(manual: false, endGong: a.endGong), baseGong, "\(file) Basis")
            XCTAssertEqual(AtemView.endGongPlays(manual: false, endGong: b.endGong), variantGong, "\(file) \(name)")
        }
    }

    /// Verhalten: `endGong: false` an der flachen Atemuebung laesst den Schlussgong entfallen.
    func testSchlussgongEntscheidungFlach() throws {
        let a = try base(Self.kreisFlach)
        let b = try variant(Self.kreisFlach, "endgong-false")
        XCTAssertNil(a.sections?.first?.silenceSeconds, "flache Atemuebung, keine Stille")
        XCTAssertTrue(AtemView.endGongPlays(manual: false, endGong: a.endGong), "Basis ohne endGong: Schlussgong")
        XCTAssertEqual(b.endGong, false, "endgong-false muss an der flachen Uebung ankommen")
        XCTAssertFalse(AtemView.endGongPlays(manual: false, endGong: b.endGong), "endgong-false: kein Schlussgong")
    }

    /// Verhalten: Manuelles Beenden spielt nie einen Schlussgong; sonst true/nil = ja, false = nein.
    func testManuellBeendenOhneSchlussgong() {
        for value in [true, false, nil] as [Bool?] {
            XCTAssertFalse(AtemView.endGongPlays(manual: true, endGong: value), "manuell, endGong \(String(describing: value))")
        }
        XCTAssertTrue(AtemView.endGongPlays(manual: false, endGong: true))
        XCTAssertTrue(AtemView.endGongPlays(manual: false, endGong: nil))
        XCTAssertFalse(AtemView.endGongPlays(manual: false, endGong: false))
    }

    /// Verhalten: Leise Glocke klingt als `glocke:soft` mit 0,5 (#340), normale als `glocke:normal` mit 1,0; der leise Startgong behaelt 0,35.
    func testKlangEntscheidungSoft() throws {
        XCTAssertEqual(AtemView.bellSound(soft: true), "glocke:soft")
        XCTAssertEqual(AtemView.bellSound(soft: false), "glocke:normal")
        XCTAssertEqual(AtemView.bellSound(soft: nil), "glocke:normal")
        XCTAssertEqual(AtemView.GongPlayer.volume(named: "glocke", soft: true, arguments: []), 0.5, accuracy: 0.001)
        XCTAssertEqual(AtemView.GongPlayer.volume(named: "gong-ende", soft: true, arguments: []), 0.35, accuracy: 0.001)
        XCTAssertEqual(AtemView.GongPlayer.volume(named: "glocke", soft: false, arguments: []), 1.0, accuracy: 0.001)
        XCTAssertEqual(AtemView.GongPlayer.volume(named: "gong-ende", soft: false, arguments: []), 1.0, accuracy: 0.001)

        let pairs: [(String, String, String, String)] = [
            (Self.s5, "bell-soft-false", "glocke:soft", "glocke:normal"),
            (Self.stilleKurz, "bell-soft-true", "glocke:normal", "glocke:soft"),
        ]
        for (file, name, baseSound, variantSound) in pairs {
            let a = Set(bellSteps(FlowSpec(try base(file))).map { AtemView.bellSound(soft: $0.soft) })
            let b = Set(bellSteps(FlowSpec(try variant(file, name))).map { AtemView.bellSound(soft: $0.soft) })
            XCTAssertTrue(a.contains(baseSound), "\(file) Basis: \(a)")
            XCTAssertTrue(b.contains(variantSound), "\(file) \(name): \(b)")
            XCTAssertNotEqual(a, b, "\(file) \(name): Klang der Glocken muss sich unterscheiden")
        }
    }

    /// Verhalten (#308, AC-5): Die erste Glocke der Sitzung klingt als `gong-ende` (leise mit `soft`), jede andere als `glocke`.
    func testBellSoundErsteGlocke() {
        XCTAssertEqual(AtemView.bellSound(soft: true, first: true), "gong-ende:soft")
        XCTAssertEqual(AtemView.bellSound(soft: false, first: true), "gong-ende:normal")
        XCTAssertEqual(AtemView.bellSound(soft: nil, first: true), "gong-ende:normal")
        XCTAssertEqual(AtemView.bellSound(soft: true, first: false), "glocke:soft")
        XCTAssertEqual(AtemView.bellSound(soft: false, first: false), "glocke:normal")
        XCTAssertEqual(AtemView.bellSound(soft: nil, first: false), "glocke:normal")
        XCTAssertEqual(AtemView.bellSound(soft: true), "glocke:soft", "Standard first: false")
    }

    // MARK: - Runde 7 (AC-47): jede Atemzeit einzeln, Basis und Variante im selben Test

    private static let anhalteTabelle = "zusatz-s2-anhalte-tabelle.json"

    /// Indizes, an denen sich zwei Schrittdauer-Listen unterscheiden.
    private func differingIndices(_ a: [Int], _ b: [Int]) -> [Int] {
        XCTAssertEqual(a.count, b.count, "Schrittzahl darf sich bei einer Zeitaenderung nicht aendern")
        return zip(a, b).enumerated().filter { $0.element.0 != $0.element.1 }.map(\.offset)
    }

    private func firstSectionSeconds(_ spec: FlowSpec) -> [Int] { spec.sections.first?.steps.map { Int($0.seconds) } ?? [] }

    /// Verhalten (Runde 7, breath.holdInSeconds / exhaleSeconds / holdOutSeconds, flache Form): Jede der drei Angaben aendert
    /// fuer sich genau ihren Schritt der Runde (Reihenfolge Einatmen, Halten, Ausatmen, Halten) und die Gesamtdauer; die anderen
    /// Schritte bleiben. Varianten in `zusatz-s2-kreis-flach.json`: `halten-ein-flach` (holdInSeconds), `ausatmen-flach`
    /// (exhaleSeconds), `halten-aus-flach` (holdOutSeconds).
    func testFlacheEinzelzeitenWirkenEinzeln() throws {
        let a = FlowSpec(try base(Self.kreisFlach))
        let basis = firstSectionSeconds(a)
        XCTAssertEqual(basis.count, 4, "Basis Box: vier Schritte je Runde (Einatmen, Halten, Ausatmen, Halten)")
        for (name, index) in [("halten-ein-flach", 1), ("ausatmen-flach", 2), ("halten-aus-flach", 3)] {
            let b = FlowSpec(try variant(Self.kreisFlach, name))
            XCTAssertEqual(differingIndices(basis, firstSectionSeconds(b)), [index], "\(name): genau Schritt \(index) aendert sich")
            XCTAssertNotEqual(a.totalSeconds, b.totalSeconds, "\(name): Gesamtdauer muss sich aendern")
        }
    }

    /// Verhalten (Runde 7, breath.sections[].inhaleSeconds / exhaleSeconds): Im Abschnitt aendert jede der beiden Angaben fuer
    /// sich genau ihren Schritt. Varianten in `zusatz-s2-abendatem-kreis.json`: `einatmen-laenger` (sections.0.inhaleSeconds),
    /// `exhale-laenger` (sections.0.exhaleSeconds, gibt es).
    func testAbschnittsAtemzeitenWirkenEinzeln() throws {
        let a = FlowSpec(try base(Self.abendatem))
        let basis = firstSectionSeconds(a)
        for (name, index) in [("einatmen-laenger", 0), ("exhale-laenger", 1)] {
            let b = FlowSpec(try variant(Self.abendatem, name))
            XCTAssertEqual(differingIndices(basis, firstSectionSeconds(b)), [index], "\(name): genau Schritt \(index) aendert sich")
            XCTAssertGreaterThan(b.totalSeconds, a.totalSeconds, "\(name): laengere Zeit, laengere Sitzung")
        }
    }

    /// Verhalten (Runde 7, breath.sections[].holdInSeconds): Das Halten nach dem Einatmen im Abschnitt (Variante
    /// `halten-laenger` in `zusatz-s2-anhalte-tabelle.json`, sections.0.holdInSeconds) aendert genau den Halten-Schritt
    /// (Einatmen, Halten, Ausatmen) und die Gesamtdauer um Unterschied mal Runden des Abschnitts.
    func testAbschnittsHaltenWirktEinzeln() throws {
        let a = FlowSpec(try base(Self.anhalteTabelle)), b = FlowSpec(try variant(Self.anhalteTabelle, "halten-laenger"))
        XCTAssertEqual(differingIndices(firstSectionSeconds(a), firstSectionSeconds(b)), [1], "genau der Halten-Schritt aendert sich")
        let rounds = max(a.sections[0].rounds, 1)
        let delta = firstSectionSeconds(b)[1] - firstSectionSeconds(a)[1]
        XCTAssertNotEqual(delta, 0)
        XCTAssertEqual(Int(b.totalSeconds - a.totalSeconds), delta * rounds, "Gesamtdauer folgt dem Halten mal Runden")
    }
}
