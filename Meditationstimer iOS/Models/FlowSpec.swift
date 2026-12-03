//
//  FlowSpec.swift
//  Meditationstimer
//
//  #161 (G1, ADR 0001): Grundform „Ablauf aus Schritten“ und reine Leser-Bruecke.
//  Liest Atem-Vorgaben und Workout-Programme als Ablauf; nichts wird gespeichert,
//  Der Atem-Abspieler spielt seit #162 (G2) `FlowSpec(preset)` ab.
//

import Foundation

#if os(iOS)

/// Klang-Vorgabe eines Schritts (feste Liste). Das Klangthema bleibt Nutzereinstellung.
enum StepCue: String, Codable, Equatable {
    case inhale, holdIn, exhale, holdOut, work, rest
}

/// Darstellungs-Vorgabe eines Ablaufs (feste Liste).
enum FlowLook: String, Codable, Equatable {
    case breath, workout
}

/// Ein Schritt ohne eigene Kennung; `text` und `say` sind optional.
struct FlowStep: Codable, Equatable {
    var cue: StepCue
    var seconds: Int
    var text: String?
    var say: String?
    /// #163: Schritt ohne Zeitgrenze, endet per Tipp; nil wird nicht kodiert.
    var untilTap: Bool? = nil
    /// #165: Wiederholungszahl eines Workout-Arbeitsschritts; nil wird nicht kodiert.
    var reps: Int? = nil
}

/// Ein Muster aus Schritten, das `rounds`-mal laeuft.
struct FlowSection: Codable, Equatable {
    var steps: [FlowStep]
    var rounds: Int
}

/// Ein Ablauf mit der Kennung seiner Vorgabe.
struct FlowSpec: Codable, Equatable {
    var id: UUID
    var name: String
    var look: FlowLook
    var sections: [FlowSection]
}

extension FlowSpec {
    /// #165: Gesamtdauer in Sekunden; Tipp-Schritte (seconds 0) zaehlen 0.
    var totalSeconds: Int {
        sections.reduce(0) { $0 + $1.steps.reduce(0) { $0 + $1.seconds } * $1.rounds }
    }

    /// Leser-Bruecke Atem: ein Abschnitt je `resolved`-Element (#162);
    /// Halten bei 0 wird ausgelassen, Ein- und Ausatmen immer.
    init(_ preset: AtemView.Preset) {
        let sections = preset.resolved.map { s -> FlowSection in
            if s.untilTap == true {
                return FlowSection(steps: [FlowStep(cue: .holdOut, seconds: 0, text: nil, say: nil, untilTap: true)], rounds: 1)
            }
            var steps = [FlowStep(cue: .inhale, seconds: s.inhale)]
            if s.holdIn > 0 { steps.append(FlowStep(cue: .holdIn, seconds: s.holdIn)) }
            steps.append(FlowStep(cue: .exhale, seconds: s.exhale))
            if s.holdOut > 0 { steps.append(FlowStep(cue: .holdOut, seconds: s.holdOut)) }
            return FlowSection(steps: steps, rounds: s.rounds)
        }
        self.init(id: preset.id, name: preset.name, look: .breath, sections: sections)
    }

    /// Leser-Bruecke Workout: je Phase `work`, danach `rest` nur bei Pause > 0.
    /// Phasen-Kennung, `exerciseId` und `emoji` gehen nicht ein.
    init(_ set: WorkoutSet) {
        var steps: [FlowStep] = []
        for phase in set.phases {
            if let reps = phase.reps {
                steps.append(FlowStep(cue: .work, seconds: 0, text: phase.name, say: phase.hint, untilTap: true, reps: reps))
            } else {
                steps.append(FlowStep(cue: .work, seconds: phase.workDuration, text: phase.name, say: phase.hint))
            }
            if phase.restDuration > 0 { steps.append(FlowStep(cue: .rest, seconds: phase.restDuration)) }
        }
        self.init(id: set.id, name: set.name, look: .workout,
                  sections: [FlowSection(steps: steps, rounds: set.repetitions)])
    }
}

private extension FlowStep {
    init(cue: StepCue, seconds: Int) {
        self.init(cue: cue, seconds: seconds, text: nil, say: nil)
    }
}

#endif // os(iOS)
