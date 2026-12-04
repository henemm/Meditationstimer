//
//  FlowSpecBridgeTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #161 (G1): Ablauf-Modell und Leser-Bruecke.
//  Spec: DOCS/specs/features/feature-161-ablauf-modell.md (AC-1 bis AC-8; AC-9 = bestehende Suite).
//  Golden-Werte stehen als Literale hier, nie aus dem Code abgeleitet.
//

import XCTest
@testable import Lean_Health_Timer

final class FlowSpecBridgeTests: XCTestCase {

    // MARK: - Hilfen

    private func s(_ cue: StepCue, _ seconds: Int, _ text: String? = nil) -> FlowStep {
        FlowStep(cue: cue, seconds: seconds, text: text, say: nil)
    }

    private func preset(_ id: String) -> AtemView.Preset? {
        MeditationTab.defaultPresets.first { $0.id.uuidString.lowercased() == id }
    }

    private func workoutSet(_ id: String) -> WorkoutSet? {
        defaultWorkoutSets.first { $0.id.uuidString.lowercased() == id }
    }

    private func assertBreath(_ id: String, name: String, rounds: Int, steps: [FlowStep],
                              file: StaticString = #filePath, line: UInt = #line) {
        guard let p = preset(id) else { return XCTFail("Vorgabe \(name) fehlt", file: file, line: line) }
        let expected = FlowSpec(id: UUID(uuidString: id)!, name: name, look: .breath,
                                sections: [FlowSection(steps: steps, rounds: rounds)])
        XCTAssertEqual(FlowSpec(p), expected, name, file: file, line: line)
    }

    private func assertWorkout(_ id: String, name: String, rounds: Int, steps: [FlowStep],
                               file: StaticString = #filePath, line: UInt = #line) {
        guard let w = workoutSet(id) else { return XCTFail("Programm \(name) fehlt", file: file, line: line) }
        let expected = FlowSpec(id: UUID(uuidString: id)!, name: name, look: .workout,
                                sections: [FlowSection(steps: steps, rounds: rounds)])
        XCTAssertEqual(FlowSpec(w), expected, name, file: file, line: line)
    }

    // MARK: - AC-1: Golden Atem

    /// Verhalten: Es gibt genau 6 Atem-Vorgaben.
    func testAC1_AnzahlAtemVorgaben() {
        XCTAssertEqual(MeditationTab.defaultPresets.count, 6)
    }

    /// Verhalten: Box Breathing wird als Ablauf mit vier Schritten gelesen.
    func testAC1_BoxBreathing() {
        assertBreath("e1d5a3c9-6f28-47b0-9d14-b5a07e8c2f65", name: "Box Breathing", rounds: 10,
                     steps: [s(.inhale, 4), s(.holdIn, 4), s(.exhale, 4), s(.holdOut, 4)])
    }

    /// Verhalten: Calming Breath hat kein Halten.
    func testAC1_CalmingBreath() {
        assertBreath("73c9b0f4-8a2e-4e61-bf05-1d6c4a97e836", name: "Calming Breath", rounds: 10,
                     steps: [s(.inhale, 4), s(.exhale, 6)])
    }

    /// Verhalten: Coherent Breathing hat kein Halten.
    func testAC1_CoherentBreathing() {
        assertBreath("a8f24d61-3b97-4c0a-8e72-f40b6d1359c7", name: "Coherent Breathing", rounds: 12,
                     steps: [s(.inhale, 5), s(.exhale, 5)])
    }

    /// Verhalten: Deep Calm hat kein Halten.
    func testAC1_DeepCalm() {
        assertBreath("0d6e9b35-c7a1-4f83-a248-8b9e31f5d078", name: "Deep Calm", rounds: 8,
                     steps: [s(.inhale, 7), s(.exhale, 5)])
    }

    /// Verhalten: Relaxing Breath haelt nur nach dem Einatmen.
    func testAC1_RelaxingBreath() {
        assertBreath("4f91c7e8-52d0-4b3a-9c86-a2e7d0481b59", name: "Relaxing Breath", rounds: 10,
                     steps: [s(.inhale, 4), s(.holdIn, 7), s(.exhale, 8)])
    }

    /// Verhalten: Rhythmic Breath haelt nach Ein- und Ausatmen.
    func testAC1_RhythmicBreath() {
        assertBreath("b3a07f52-9e64-4d1c-85f9-3c5d82e6a41a", name: "Rhythmic Breath", rounds: 8,
                     steps: [s(.inhale, 6), s(.holdIn, 3), s(.exhale, 6), s(.holdOut, 3)])
    }

    // MARK: - AC-2: Golden Workout

    /// Verhalten: Es gibt genau 4 Workout-Programme.
    func testAC2_AnzahlProgramme() {
        XCTAssertEqual(defaultWorkoutSets.count, 4)
    }

    /// Verhalten: Tabata Classic: 7 mal Burpees mit Pause, zuletzt Burpees ohne Pause.
    func testAC2_TabataClassic() {
        var steps: [FlowStep] = []
        for _ in 0..<7 { steps += [s(.work, 20, "Burpees"), s(.rest, 10)] }
        steps.append(s(.work, 20, "Burpees"))
        XCTAssertEqual(steps.count, 15)
        assertWorkout("5a1e8c32-7b4d-4f19-9c60-2d3e8a41b701", name: "Tabata Classic", rounds: 1, steps: steps)
    }

    /// Verhalten: Core Circuit mit sechs Uebungen und Pausen.
    func testAC2_CoreCircuit() {
        assertWorkout("9f3b72d4-1c85-4a6e-b2f7-6e0d54c8a912", name: "Core Circuit", rounds: 3, steps: [
            s(.work, 45, "Planke"), s(.rest, 15),
            s(.work, 30, "Seitliche Planke links"), s(.rest, 15),
            s(.work, 30, "Seitliche Planke rechts"), s(.rest, 15),
            s(.work, 40, "Fahrrad-Crunches"), s(.rest, 15),
            s(.work, 30, "Beinheben"), s(.rest, 15),
            s(.work, 40, "Russian Twists"), s(.rest, 10),
        ])
    }

    /// Verhalten: Full Body Burn mit sechs Uebungen und Pausen.
    func testAC2_FullBodyBurn() {
        assertWorkout("c47d09ab-e2f6-4358-8a1b-93b7f5d20c43", name: "Full Body Burn", rounds: 3, steps: [
            s(.work, 30, "Burpees"), s(.rest, 20),
            s(.work, 40, "Kniebeugen"), s(.rest, 20),
            s(.work, 30, "Liegestütze"), s(.rest, 20),
            s(.work, 30, "Mountain Climbers"), s(.rest, 20),
            s(.work, 40, "Ausfallschritte"), s(.rest, 20),
            s(.work, 45, "Planke"), s(.rest, 10),
        ])
    }

    /// Verhalten: Quick Burn endet ohne Pause nach der letzten Uebung.
    func testAC2_QuickBurn() {
        assertWorkout("2b86f1e7-04ca-4d92-a5e3-7c18d9b36f04", name: "Quick Burn", rounds: 3, steps: [
            s(.work, 30, "Burpees"), s(.rest, 15),
            s(.work, 30, "Mountain Climbers"), s(.rest, 15),
            s(.work, 30, "Hampelmänner"), s(.rest, 15),
            s(.work, 30, "Planke"),
        ])
    }

    // MARK: - AC-3: gleiche Kennung = gleicher Ablauf

    /// Verhalten: Dieselbe Vorgabe zweimal gelesen ergibt denselben Ablauf mit der festen Kennung.
    func testAC3_ZweimalLesenGleich() throws {
        let box = try XCTUnwrap(preset("e1d5a3c9-6f28-47b0-9d14-b5a07e8c2f65"))
        XCTAssertEqual(FlowSpec(box), FlowSpec(box))
        XCTAssertEqual(FlowSpec(box).id.uuidString.lowercased(), "e1d5a3c9-6f28-47b0-9d14-b5a07e8c2f65")
        let tabata = try XCTUnwrap(workoutSet("5a1e8c32-7b4d-4f19-9c60-2d3e8a41b701"))
        XCTAssertEqual(FlowSpec(tabata), FlowSpec(tabata))
        XCTAssertEqual(FlowSpec(tabata).id.uuidString.lowercased(), "5a1e8c32-7b4d-4f19-9c60-2d3e8a41b701")
    }

    // MARK: - AC-4: Phasen-IDs irrelevant

    /// Verhalten: Sets mit gleichem Inhalt, aber anderen Phasen-IDs ergeben denselben Ablauf.
    func testAC4_PhasenIdsSindEgal() {
        let id = UUID(uuidString: "5a1e8c32-7b4d-4f19-9c60-2d3e8a41b701")!
        func make() -> WorkoutSet {
            WorkoutSet(id: id, name: "Test", emoji: "💪",
                       phases: [WorkoutPhase(name: "Planke", workDuration: 30, restDuration: 10, exerciseId: "builtin.planke", hint: nil),
                                WorkoutPhase(name: "Burpees", workDuration: 20, restDuration: 0, exerciseId: "builtin.burpees", hint: nil)],
                       repetitions: 2, description: nil, claude: nil, modifiedAt: nil)
        }
        let a = make(), b = make()
        XCTAssertNotEqual(a.phases[0].id, b.phases[0].id)
        XCTAssertEqual(FlowSpec(a), FlowSpec(b))
    }

    // MARK: - AC-5 / AC-6: Alt-JSON

    /// Verhalten: Ein altes Atem-Preset ohne description/claude/modifiedAt wird als Ablauf gelesen.
    func testAC5_AltJsonAtem() throws {
        let json = #"{"id":"11111111-2222-3333-4444-555555555555","name":"Alt","emoji":"🌬️","inhale":4,"holdIn":0,"exhale":6,"holdOut":2,"repetitions":5}"#
        let p = try JSONDecoder().decode(AtemView.Preset.self, from: Data(json.utf8))
        let expected = FlowSpec(id: UUID(uuidString: "11111111-2222-3333-4444-555555555555")!, name: "Alt", look: .breath,
                                sections: [FlowSection(steps: [s(.inhale, 4), s(.exhale, 6), s(.holdOut, 2)], rounds: 5)])
        XCTAssertEqual(FlowSpec(p), expected)
    }

    /// Verhalten: Ein altes Set ohne exerciseId/hint wird als Ablauf gelesen, say ist nil.
    func testAC6_AltJsonWorkout() throws {
        let json = """
        {"id":"AAAAAAAA-0000-0000-0000-000000000001","name":"Alt","repetitions":2,"emoji":"🔥",
         "phases":[{"id":"BBBBBBBB-0000-0000-0000-000000000001","name":"Planke","workDuration":30,"restDuration":10},
                   {"id":"BBBBBBBB-0000-0000-0000-000000000002","name":"Beinheben","workDuration":20,"restDuration":0}]}
        """
        let w = try JSONDecoder().decode(WorkoutSet.self, from: Data(json.utf8))
        let expected = FlowSpec(id: UUID(uuidString: "AAAAAAAA-0000-0000-0000-000000000001")!, name: "Alt", look: .workout,
                                sections: [FlowSection(steps: [s(.work, 30, "Planke"), s(.rest, 10), s(.work, 20, "Beinheben")], rounds: 2)])
        XCTAssertEqual(FlowSpec(w), expected)
        XCTAssertNil(FlowSpec(w).sections[0].steps[0].say)
    }

    // MARK: - AC-7 / AC-8: Rundreise, optionale Felder

    /// Verhalten: Kodieren und Dekodieren eines Ablaufs liefert dasselbe (Atem und Workout).
    func testAC7_Rundreise() throws {
        let breath = FlowSpec(id: UUID(), name: "Atem", look: .breath,
                              sections: [FlowSection(steps: [s(.inhale, 4), s(.holdIn, 2), s(.exhale, 6)], rounds: 3)])
        let workout = FlowSpec(id: UUID(), name: "Training", look: .workout,
                               sections: [FlowSection(steps: [FlowStep(cue: .work, seconds: 30, text: "Planke", say: "Hüfte hoch"),
                                                              s(.rest, 10)], rounds: 2)])
        for spec in [breath, workout] {
            let back = try JSONDecoder().decode(FlowSpec.self, from: try JSONEncoder().encode(spec))
            XCTAssertEqual(back, spec)
        }
    }

    /// Verhalten: Ein Schritt ohne text und say dekodiert mit beiden nil.
    func testAC8_SchrittOhneTextUndSay() throws {
        let json = #"{"cue":"inhale","seconds":4}"#
        let step = try JSONDecoder().decode(FlowStep.self, from: Data(json.utf8))
        XCTAssertEqual(step.cue, .inhale)
        XCTAssertEqual(step.seconds, 4)
        XCTAssertNil(step.text)
        XCTAssertNil(step.say)
    }

    // MARK: - #162 AC-4: Bruecke mit N Abschnitten

    /// Verhalten: Ein Preset mit drei Abschnitten wird als Ablauf mit drei Abschnitten gelesen, Halten bei 0 faellt weg.
    func testAC4_162_DreiAbschnitteInReihenfolge() {
        let id = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
        let p = AtemView.Preset(id: id, name: "Mehr", emoji: "🌬️", inhale: 4, holdIn: 0, exhale: 4, holdOut: 0, repetitions: 2,
                                sections: [
                                    AtemView.BreathSection(inhale: 4, holdIn: 0, exhale: 4, holdOut: 0, rounds: 2),
                                    AtemView.BreathSection(inhale: 4, holdIn: 7, exhale: 8, holdOut: 0, rounds: 3),
                                    AtemView.BreathSection(inhale: 1, holdIn: 1, exhale: 1, holdOut: 1, rounds: 0),
                                ])
        let expected = FlowSpec(id: id, name: "Mehr", look: .breath, sections: [
            FlowSection(steps: [s(.inhale, 4), s(.exhale, 4)], rounds: 2),
            FlowSection(steps: [s(.inhale, 4), s(.holdIn, 7), s(.exhale, 8)], rounds: 3),
            FlowSection(steps: [s(.inhale, 1), s(.holdIn, 1), s(.exhale, 1), s(.holdOut, 1)], rounds: 0),
        ])
        XCTAssertEqual(FlowSpec(p), expected)
        XCTAssertEqual(FlowSpec(p).sections.count, 3)
    }

    /// Verhalten: Mit `sections` ignoriert die Bruecke die flachen Felder (sie spiegeln nur den ersten Abschnitt).
    func testAC4_162_FlacheFelderSindBeiAbschnittenEgal() {
        let id = UUID()
        let p = AtemView.Preset(id: id, name: "X", emoji: "🌬️", inhale: 9, holdIn: 9, exhale: 9, holdOut: 9, repetitions: 9,
                                sections: [
                                    AtemView.BreathSection(inhale: 2, holdIn: 0, exhale: 3, holdOut: 0, rounds: 1),
                                    AtemView.BreathSection(inhale: 5, holdIn: 0, exhale: 5, holdOut: 0, rounds: 4),
                                ])
        XCTAssertEqual(FlowSpec(p).sections, [
            FlowSection(steps: [s(.inhale, 2), s(.exhale, 3)], rounds: 1),
            FlowSection(steps: [s(.inhale, 5), s(.exhale, 5)], rounds: 4),
        ])
    }

    // MARK: - #163 AC-4: Bruecke Halte-Abschnitt

    /// Verhalten (AC-4): Ein Halte-Abschnitt wird ein Abschnitt mit genau einem Schritt holdOut, 0 s, untilTap true, 1 Runde.
    func testAC4_163_HalteAbschnittWirdTippSchritt() {
        let id = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
        let p = AtemView.Preset(id: id, name: "Halten", emoji: "🌬️", inhale: 4, holdIn: 0, exhale: 4, holdOut: 0, repetitions: 2,
                                sections: [
                                    AtemView.BreathSection(inhale: 4, holdIn: 0, exhale: 4, holdOut: 0, rounds: 2),
                                    AtemView.BreathSection(inhale: 0, holdIn: 0, exhale: 0, holdOut: 0, rounds: 1, untilTap: true),
                                    AtemView.BreathSection(inhale: 4, holdIn: 7, exhale: 8, holdOut: 0, rounds: 3),
                                ])
        let tap = FlowStep(cue: .holdOut, seconds: 0, text: nil, say: nil, untilTap: true)
        let expected = FlowSpec(id: id, name: "Halten", look: .breath, sections: [
            FlowSection(steps: [s(.inhale, 4), s(.exhale, 4)], rounds: 2),
            FlowSection(steps: [tap], rounds: 1),
            FlowSection(steps: [s(.inhale, 4), s(.holdIn, 7), s(.exhale, 8)], rounds: 3),
        ])
        XCTAssertEqual(FlowSpec(p), expected)
        XCTAssertEqual(FlowSpec(p).sections[1].steps.count, 1)
        XCTAssertEqual(FlowSpec(p).sections[1].steps[0].untilTap, true)
        XCTAssertEqual(FlowSpec(p).sections[1].steps[0].seconds, 0)
    }

    /// Verhalten (AC-4): Normale Schritte kodieren `untilTap` nicht (Golden-Werte bleiben byte-gleich); Tipp-Schritte schon, mit Rundreise.
    func testAC4_163_UntilTapNurBeiTippSchrittKodiert() throws {
        let plain = s(.inhale, 4)
        XCTAssertNil(plain.untilTap)
        let plainJson = String(decoding: try JSONEncoder().encode(plain), as: UTF8.self)
        XCTAssertFalse(plainJson.contains("untilTap"), plainJson)
        let tap = FlowStep(cue: .holdOut, seconds: 0, text: nil, say: nil, untilTap: true)
        let tapData = try JSONEncoder().encode(tap)
        XCTAssertTrue(String(decoding: tapData, as: UTF8.self).contains("untilTap"))
        XCTAssertEqual(try JSONDecoder().decode(FlowStep.self, from: tapData), tap)
        let spec = FlowSpec(id: UUID(), name: "X", look: .breath, sections: [FlowSection(steps: [s(.inhale, 4), tap], rounds: 1)])
        XCTAssertEqual(try JSONDecoder().decode(FlowSpec.self, from: try JSONEncoder().encode(spec)), spec)
    }

    /// Verhalten (AC-4): Alle sechs eingebauten Vorgaben haben nach der Bruecke keinen Tipp-Schritt.
    func testAC4_163_BestandsVorgabenOhneTippSchritt() {
        for p in MeditationTab.defaultPresets {
            let steps = FlowSpec(p).sections.flatMap(\.steps)
            XCTAssertTrue(steps.allSatisfy { $0.untilTap == nil }, p.name)
        }
    }

    // MARK: - #167 AC-3: Bruecke Meditation mit Intervallglocken

    /// Verhalten: 20 Min mit Glocke alle 5 Min = vier stille Strecken, dazwischen drei Glocken; Summe 20 Min.
    func testMeditationFlowSpecGoldenWithBells() {
        let spec = FlowSpec(meditationMinutes: 20, bellEveryMinutes: 5)
        XCTAssertEqual(spec.look, .meditation)
        XCTAssertEqual(spec.sections, [FlowSection(steps: [
            s(.rest, 300), s(.bell, 0), s(.rest, 300), s(.bell, 0),
            s(.rest, 300), s(.bell, 0), s(.rest, 300),
        ], rounds: 1)])
        XCTAssertEqual(spec.bellOffsets, [300, 600, 900])
        XCTAssertEqual(spec.sections[0].steps.reduce(0) { $0 + $1.seconds }, 1200)
    }

    /// Verhalten: Ohne Glocke (0 oder Abstand >= Dauer) ist die Meditation eine einzige stille Strecke ohne bell-Cue.
    func testMeditationFlowSpecWithoutBells() {
        for every in [0, 20, 30] {
            let spec = FlowSpec(meditationMinutes: 20, bellEveryMinutes: every)
            XCTAssertEqual(spec.look, .meditation, "every \(every)")
            XCTAssertEqual(spec.sections, [FlowSection(steps: [s(.rest, 1200)], rounds: 1)], "every \(every)")
            XCTAssertEqual(spec.bellOffsets, [], "every \(every)")
            XCTAssertFalse(spec.sections.flatMap(\.steps).contains { $0.cue == .bell }, "every \(every)")
        }
    }

    /// Verhalten: Ein bell-Schritt ueberlebt Kodieren/Dekodieren; ein unbekannter Cue wird zu rest statt Fehler.
    func testBellCueCodableRoundtripAndFallback() throws {
        let bell = s(.bell, 0)
        XCTAssertEqual(try JSONDecoder().decode(FlowStep.self, from: try JSONEncoder().encode(bell)), bell)
        let spec = FlowSpec(meditationMinutes: 10, bellEveryMinutes: 5)
        XCTAssertEqual(try JSONDecoder().decode(FlowSpec.self, from: try JSONEncoder().encode(spec)), spec)
        let unknown = try JSONDecoder().decode(FlowStep.self, from: Data(#"{"cue":"gibtsnicht","seconds":5}"#.utf8))
        XCTAssertEqual(unknown.cue, .rest)
        XCTAssertEqual(unknown.seconds, 5)
    }

    // MARK: - #165 AC-6: Bruecke Wiederholungen

    /// Verhalten (AC-6): Wiederholungsphase wird Tipp-Schritt mit reps, Erholung bleibt Zeit.
    func testWorkoutRepsPhaseBridgesToUntilTapStepWithReps() {
        let id = UUID(uuidString: "11111111-2222-3333-4444-666666666666")!
        let set = WorkoutSet(id: id, name: "Wdh", emoji: "💪",
                             phases: [WorkoutPhase(name: "Planke", workDuration: 30, restDuration: 15,
                                                   exerciseId: "builtin.planke", hint: nil, reps: 12)],
                             repetitions: 2, description: nil, claude: nil, modifiedAt: nil)
        let work = FlowStep(cue: .work, seconds: 0, text: "Planke", say: nil, untilTap: true, reps: 12)
        let spec = FlowSpec(set)
        XCTAssertEqual(spec.sections.count, 1)
        let steps = spec.sections[0].steps
        XCTAssertEqual(steps.first, work)
        XCTAssertEqual(steps.first?.seconds, 0)
        XCTAssertEqual(steps.first?.untilTap, true)
        XCTAssertEqual(steps.first?.reps, 12)
        XCTAssertEqual(steps.last?.cue, .rest)
        XCTAssertEqual(steps.last?.seconds, 15)
        XCTAssertNil(steps.last?.reps)
        XCTAssertEqual(spec.totalSeconds, 15 * 2)
    }

    /// Verhalten (AC-6): Zeitbasierte Sets bleiben unveraendert (kein reps, kein untilTap).
    func testTimedWorkoutBridgeUnchanged() throws {
        var steps: [FlowStep] = []
        for _ in 0..<7 { steps += [s(.work, 20, "Burpees"), s(.rest, 10)] }
        steps.append(s(.work, 20, "Burpees"))
        assertWorkout("5a1e8c32-7b4d-4f19-9c60-2d3e8a41b701", name: "Tabata Classic", rounds: 1, steps: steps)
        for w in defaultWorkoutSets {
            let all = FlowSpec(w).sections.flatMap(\.steps)
            XCTAssertTrue(all.allSatisfy { $0.reps == nil && $0.untilTap == nil }, w.name)
        }
    }

    // MARK: - #166 Beide Seiten (AC-6 bis AC-8)

    private func sidesSet(_ phase: WorkoutPhase) -> WorkoutSet {
        WorkoutSet(id: UUID(uuidString: "11111111-2222-3333-4444-777777777777")!, name: "Seiten", emoji: "💪",
                   phases: [phase], repetitions: 1, description: nil, claude: nil, modifiedAt: nil)
    }

    /// AC-6: Beidseitige Zeitphase wird rechts, Wechsel (5 s), links, Pause.
    func testBothSidesPhaseBridgesToTwoWorkStepsAndSwitchStep() {
        var phase = WorkoutPhase(name: "Seitstuetz", workDuration: 30, restDuration: 15,
                                 exerciseId: "builtin.planke", hint: nil)
        phase.bothSides = true
        let spec = FlowSpec(sidesSet(phase))
        XCTAssertEqual(spec.sections.count, 1)
        let steps = spec.sections[0].steps
        XCTAssertEqual(steps.count, 4)
        XCTAssertEqual(steps.map(\.cue), [.work, .rest, .work, .rest])
        XCTAssertEqual(steps.map(\.seconds), [30, 5, 30, 15])
        XCTAssertEqual(steps.map(\.side), [.right, nil, .left, nil])
        XCTAssertNil(steps[0].untilTap)
        XCTAssertNil(steps[1].reps)
        XCTAssertEqual(spec.totalSeconds, 80)
    }

    /// AC-7: Beidseitige Wiederholungsphase: beide Arbeitsschritte Tipp-Schritte mit reps, Wechsel 5 s dazwischen.
    func testBothSidesRepsPhaseBridgesWithSides() {
        var phase = WorkoutPhase(name: "Ausfallschritt", workDuration: 30, restDuration: 15,
                                 exerciseId: "builtin.planke", hint: nil, reps: 12)
        phase.bothSides = true
        let steps = FlowSpec(sidesSet(phase)).sections[0].steps
        XCTAssertEqual(steps.count, 4)
        for (i, side) in [(0, StepSide.right), (2, StepSide.left)] {
            XCTAssertEqual(steps[i].cue, .work)
            XCTAssertEqual(steps[i].seconds, 0)
            XCTAssertEqual(steps[i].untilTap, true)
            XCTAssertEqual(steps[i].reps, 12)
            XCTAssertEqual(steps[i].side, side)
        }
        XCTAssertEqual(steps[1].cue, .rest)
        XCTAssertEqual(steps[1].seconds, 5)
        XCTAssertNil(steps[1].side)
        XCTAssertEqual(steps[3].cue, .rest)
        XCTAssertEqual(steps[3].seconds, 15)
    }

    /// AC-8: Einseitige Phasen (Zeit und reps) bleiben strukturgleich, side ueberall nil.
    func testOneSidedBridgeUnchanged() {
        let timed = FlowSpec(sidesSet(WorkoutPhase(name: "Planke", workDuration: 30, restDuration: 15,
                                                   exerciseId: "builtin.planke", hint: nil))).sections[0].steps
        XCTAssertEqual(timed, [FlowStep(cue: .work, seconds: 30, text: "Planke", say: nil),
                               FlowStep(cue: .rest, seconds: 15, text: nil, say: nil)])
        let reps = FlowSpec(sidesSet(WorkoutPhase(name: "Planke", workDuration: 30, restDuration: 15,
                                                  exerciseId: "builtin.planke", hint: nil, reps: 12))).sections[0].steps
        XCTAssertEqual(reps.count, 2)
        XCTAssertTrue((timed + reps).allSatisfy { $0.side == nil })
        for w in defaultWorkoutSets {
            XCTAssertTrue(FlowSpec(w).sections.flatMap(\.steps).allSatisfy { $0.side == nil }, w.name)
        }
    }

    /// AC-8: side == nil wird nicht kodiert, .right kodiert als "right".
    func testFlowStepSideCodable() throws {
        let plain = FlowStep(cue: .work, seconds: 30, text: "Planke", say: nil)
        let plainJson = String(decoding: try JSONEncoder().encode(plain), as: UTF8.self)
        XCTAssertFalse(plainJson.contains("side"), plainJson)
        let right = FlowStep(cue: .work, seconds: 30, text: "Planke", say: nil, side: .right)
        let rightJson = String(decoding: try JSONEncoder().encode(right), as: UTF8.self)
        XCTAssertTrue(rightJson.contains("\"side\":\"right\""), rightJson)
        XCTAssertEqual(try JSONDecoder().decode(FlowStep.self, from: Data(rightJson.utf8)), right)
        let leftJson = String(decoding: try JSONEncoder().encode(FlowStep(cue: .work, seconds: 1, text: nil, say: nil, side: .left)),
                              as: UTF8.self)
        XCTAssertTrue(leftJson.contains("\"side\":\"left\""), leftJson)
    }
}
