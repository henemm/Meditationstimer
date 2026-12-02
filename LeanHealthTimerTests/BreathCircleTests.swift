//
//  BreathCircleTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #164 (G4): Atem, atmender Kreis als Darstellung.
//  Spec: DOCS/specs/features/feature-164-atem-kreis.md (AC-1 bis AC-6, AC-11, AC-13, AC-15).
//  API-Annahmen: DOCS/artifacts/feat-164-atem-kreis/red-api-hinweise.md
//

import XCTest
@testable import Lean_Health_Timer

final class BreathCircleTests: XCTestCase {

    private typealias Json = [String: Any]

    private func preset(display: BreathDisplay? = nil) -> AtemView.Preset {
        AtemView.Preset(id: UUID(uuidString: "11111111-2222-3333-4444-555555555555")!,
                        name: "Kreis", emoji: "🌬️", inhale: 4, holdIn: 2, exhale: 6, holdOut: 0,
                        repetitions: 5, display: display)
    }

    private func jsonObject(_ p: AtemView.Preset) throws -> Json {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .secondsSince1970
        return try XCTUnwrap(try JSONSerialization.jsonObject(with: try enc.encode(p)) as? Json)
    }

    // MARK: - AC-1 Alt-JSON

    /// Verhalten: Ein gespeichertes Preset ohne Feld "display" wird als Ringe gelesen; alle anderen Felder bleiben.
    func testAC1_altJsonOhneDisplayDekodiertMitNil() throws {
        let json = """
        {"id":"11111111-2222-3333-4444-555555555555","name":"Alt","emoji":"🌬️","inhale":4,"holdIn":4,"exhale":4,
         "holdOut":4,"repetitions":10}
        """
        let p = try JSONDecoder().decode(AtemView.Preset.self, from: Data(json.utf8))
        XCTAssertNil(p.display, "Alt-JSON ohne display muss nil ergeben (Ringe)")
        XCTAssertEqual(p.name, "Alt")
        XCTAssertEqual(p.inhale, 4)
        XCTAssertEqual(p.repetitions, 10)
        XCTAssertNil(p.sections)
    }

    // MARK: - AC-2 Rundreise

    /// Verhalten: Die Darstellung "Kreis" ueberlebt Speichern und Laden unveraendert.
    func testAC2_rundreiseCircle() throws {
        let p = preset(display: .circle)
        let data = try JSONEncoder().encode(p)
        let back = try JSONDecoder().decode(AtemView.Preset.self, from: data)
        XCTAssertEqual(back, p)
        XCTAssertEqual(back.display, .circle)
    }

    /// Verhalten: Ohne Darstellung (Ringe) wird kein Feld "display" gespeichert.
    func testAC2_nilWirdNichtKodiert() throws {
        let obj = try jsonObject(preset(display: nil))
        XCTAssertNil(obj["display"], "display == nil darf nicht kodiert werden")
    }

    /// Verhalten: Die Darstellung wird unter dem Schluessel "display" mit dem Wert "circle" gespeichert.
    func testAC2_circleWirdAlsTextGespeichert() throws {
        let obj = try jsonObject(preset(display: .circle))
        XCTAssertEqual(obj["display"] as? String, "circle")
    }

    // MARK: - AC-3 Init-Default

    /// Verhalten: Bestehende Aufrufer ohne Darstellung bekommen Ringe (nil).
    func testAC3_initOhneDisplayIstNil() {
        let p = AtemView.Preset(name: "X", emoji: "🌬️", inhale: 4, holdIn: 0, exhale: 4, holdOut: 0, repetitions: 3)
        XCTAssertNil(p.display)
    }

    // MARK: - AC-4 / AC-5 / AC-6 Kurve

    private func scale(_ cue: StepCue, _ f: Double, untilTap: Bool = false) -> Double {
        AtemView.circleScale(cue: cue, fraction: f, untilTap: untilTap)
    }

    /// Verhalten: Beim Einatmen waechst der Kreis von klein (0.35) auf gross (1.0), gleichmaessig steigend.
    func testAC4_einatmenWaechstVonKleinNachGross() {
        XCTAssertEqual(scale(.inhale, 0), 0.35, accuracy: 1e-9)
        XCTAssertEqual(scale(.inhale, 1), 1.0, accuracy: 1e-9)
        XCTAssertEqual(scale(.inhale, 0.5), 0.675, accuracy: 1e-9)
        var last = -1.0
        for i in 0...10 {
            let v = scale(.inhale, Double(i) / 10)
            XCTAssertGreaterThan(v, last, "Einatmen muss streng steigen (Stelle \(i))")
            last = v
        }
    }

    /// Verhalten: Beim Ausatmen schrumpft der Kreis von gross (1.0) auf klein (0.35), gleichmaessig fallend.
    func testAC4_ausatmenSchrumpftVonGrossNachKlein() {
        XCTAssertEqual(scale(.exhale, 0), 1.0, accuracy: 1e-9)
        XCTAssertEqual(scale(.exhale, 1), 0.35, accuracy: 1e-9)
        XCTAssertEqual(scale(.exhale, 0.5), 0.675, accuracy: 1e-9)
        var last = 2.0
        for i in 0...10 {
            let v = scale(.exhale, Double(i) / 10)
            XCTAssertLessThan(v, last, "Ausatmen muss streng fallen (Stelle \(i))")
            last = v
        }
    }

    /// Verhalten: Beim Halten behaelt der Kreis seine Groesse (nach Einatmen gross, nach Ausatmen klein).
    func testAC4_haltenBehaeltGroesse() {
        for f in [0.0, 0.25, 0.5, 0.75, 1.0] {
            XCTAssertEqual(scale(.holdIn, f), 1.0, accuracy: 1e-9, "Halten nach Einatmen bleibt gross")
            XCTAssertEqual(scale(.holdOut, f), 0.35, accuracy: 1e-9, "Halten nach Ausatmen bleibt klein")
        }
    }

    /// Verhalten: An den Phasengrenzen springt der Kreis nie (Einatmen-Ende = Halten = Ausatmen-Anfang, und umgekehrt).
    func testAC4_stetigAnAllenPhasengrenzen() {
        XCTAssertEqual(scale(.inhale, 1), scale(.holdIn, 0), accuracy: 1e-9)
        XCTAssertEqual(scale(.holdIn, 1), scale(.exhale, 0), accuracy: 1e-9)
        XCTAssertEqual(scale(.inhale, 1), scale(.exhale, 0), accuracy: 1e-9, "Einatmen -> Ausatmen ohne Halten")
        XCTAssertEqual(scale(.exhale, 1), scale(.holdOut, 0), accuracy: 1e-9)
        XCTAssertEqual(scale(.holdOut, 1), scale(.inhale, 0), accuracy: 1e-9)
        XCTAssertEqual(scale(.exhale, 1), scale(.inhale, 0), accuracy: 1e-9, "Ausatmen -> Einatmen ohne Halten")
    }

    /// Verhalten: Werte ausserhalb 0...1 werden begrenzt; der Kreis ragt nie ueber den Ring und wird nie kleiner als 0.35.
    func testAC5_klemmungUndWertebereich() {
        XCTAssertEqual(scale(.inhale, -3), 0.35, accuracy: 1e-9)
        XCTAssertEqual(scale(.inhale, 7), 1.0, accuracy: 1e-9)
        XCTAssertEqual(scale(.exhale, -3), 1.0, accuracy: 1e-9)
        XCTAssertEqual(scale(.exhale, 7), 0.35, accuracy: 1e-9)
        let cues: [StepCue] = [.inhale, .holdIn, .exhale, .holdOut]
        for cue in cues {
            for f in [-5.0, -0.1, 0, 0.3, 0.5, 0.99, 1, 1.5, 100] {
                for tap in [false, true] {
                    let v = scale(cue, f, untilTap: tap)
                    XCTAssertGreaterThanOrEqual(v, 0.35 - 1e-9, "\(cue) f=\(f) tap=\(tap)")
                    XCTAssertLessThanOrEqual(v, 1.0 + 1e-9, "\(cue) f=\(f) tap=\(tap)")
                }
            }
        }
    }

    /// Verhalten: Beim Halten bis Tippen ist der Kreis immer klein, egal welche Phase oder welcher Fortschritt.
    func testAC6_haltenBisTippenIstImmerKlein() {
        for cue in [StepCue.inhale, .holdIn, .exhale, .holdOut] {
            for f in [-1.0, 0, 0.5, 1, 2] {
                XCTAssertEqual(scale(cue, f, untilTap: true), 0.35, accuracy: 1e-9, "\(cue) f=\(f)")
            }
        }
    }

    // MARK: - AC-13 Bewegung reduzieren

    /// Verhalten: Bei "Bewegung reduzieren" folgt die Deckkraft derselben Kurve wie der Maßstab.
    func testAC13_deckkraftFolgtKreisMassstab() {
        for cue in [StepCue.inhale, .holdIn, .exhale, .holdOut] {
            for f in [-1.0, 0, 0.2, 0.5, 0.8, 1, 2] {
                for tap in [false, true] {
                    XCTAssertEqual(AtemView.circleOpacity(cue: cue, fraction: f, untilTap: tap),
                                   AtemView.circleScale(cue: cue, fraction: f, untilTap: tap), accuracy: 1e-9,
                                   "\(cue) f=\(f) tap=\(tap)")
                }
            }
        }
    }

    /// Verhalten: Heller beim Einatmen (Ende), blasser beim Ausatmen (Ende).
    func testAC13_heller_beimEinatmen_blasser_beimAusatmen() {
        XCTAssertGreaterThan(AtemView.circleOpacity(cue: .inhale, fraction: 1, untilTap: false),
                             AtemView.circleOpacity(cue: .inhale, fraction: 0, untilTap: false))
        XCTAssertLessThan(AtemView.circleOpacity(cue: .exhale, fraction: 1, untilTap: false),
                          AtemView.circleOpacity(cue: .exhale, fraction: 0, untilTap: false))
    }

    // MARK: - AC-11 Phasenwort

    /// Verhalten: Einatmen zeigt "Inhale" (DE Einatmen), Halten nach Ein- und Ausatmen zeigt "Hold", Ausatmen "Exhale".
    func testAC11_phasenwortSchluessel() {
        XCTAssertEqual(AtemView.circleWord(for: .inhale), "Inhale")
        XCTAssertEqual(AtemView.circleWord(for: .holdIn), "Hold")
        XCTAssertEqual(AtemView.circleWord(for: .holdOut), "Hold")
        XCTAssertEqual(AtemView.circleWord(for: .exhale), "Exhale")
    }

    // MARK: - AC-15 Claude-Aktualisierung

    private func breathItem(_ id: String, rev: Int, name: String) -> Json {
        ["kind": "breath", "itemId": id, "revision": rev, "name": name, "symbol": "🌙",
         "inhaleSeconds": 4, "holdInSeconds": 2, "exhaleSeconds": 6, "holdOutSeconds": 0, "rounds": 10]
    }

    private func delivery(_ id: String, items: [Json]) throws -> ClaudeDelivery {
        let json: Json = ["format": "hhhaven.delivery/1", "deliveryId": id, "source": "claude",
                          "createdAt": "2026-11-13T10:15:00Z", "why": "Weil es passt.", "items": items]
        return try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: json))
    }

    /// Verhalten: Eine neue Atemuebung von Claude wird als Ringe angelegt (display nil).
    func testAC15_neueClaudeVorgabeHatKeinDisplay() throws {
        let d = try delivery("k-1", items: [breathItem("claude.atem", rev: 1, name: "A")])
        let (state, result) = apply(d, to: ClaudeApplyState(sets: [], presets: [], exercises: [], log: []),
                                    lastSnapshotAt: nil, now: Date(timeIntervalSince1970: 1_800_000_000))
        XCTAssertEqual(result, .applied)
        let p = try XCTUnwrap(state.presets.first)
        XCTAssertNil(p.display)
    }

    /// Verhalten: Aktualisiert Claude eine Vorgabe, die auf "Kreis" steht, bleibt sie auf "Kreis".
    func testAC15_aktualisierungBehaeltKreis() throws {
        let d1 = try delivery("k-2", items: [breathItem("claude.atem", rev: 1, name: "A")])
        var (state, _) = apply(d1, to: ClaudeApplyState(sets: [], presets: [], exercises: [], log: []),
                               lastSnapshotAt: nil, now: Date(timeIntervalSince1970: 1_800_000_000))
        state.presets[0].display = .circle
        let d2 = try delivery("k-3", items: [breathItem("claude.atem", rev: 2, name: "B")])
        let (after, result) = apply(d2, to: state, lastSnapshotAt: nil, now: Date(timeIntervalSince1970: 1_800_000_100))
        XCTAssertEqual(result, .applied)
        let p = try XCTUnwrap(after.presets.first)
        XCTAssertEqual(p.name, "B", "Update muss angewendet sein")
        XCTAssertEqual(p.display, .circle, "Darstellung Kreis darf durch Claude-Update nicht verloren gehen")
    }
}
