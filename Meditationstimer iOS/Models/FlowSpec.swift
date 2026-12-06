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
    /// #167: Glocke (Dauer 0); unbekannte Rohwerte dekodieren zu `.rest`.
    case bell

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = StepCue(rawValue: raw) ?? .rest
    }
}

/// Darstellungs-Vorgabe eines Ablaufs (feste Liste).
enum FlowLook: String, Codable, Equatable {
    case breath, workout, meditation
}

/// #166: Seite eines beidseitigen Workout-Arbeitsschritts.
enum StepSide: String, Codable, Equatable { case right, left }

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
    /// #166: Seite eines beidseitigen Arbeitsschritts; nil wird nicht kodiert.
    var side: StepSide? = nil
    /// #212: leise Glocke (nur bei `bell`); nil wird nicht kodiert.
    var soft: Bool? = nil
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
            if let total = s.silenceSeconds { return Self.silence(total, s) }
            var steps = [FlowStep(cue: .inhale, seconds: s.inhale)]
            if s.holdIn > 0 { steps.append(FlowStep(cue: .holdIn, seconds: s.holdIn)) }
            steps.append(FlowStep(cue: .exhale, seconds: s.exhale))
            if s.holdOut > 0 { steps.append(FlowStep(cue: .holdOut, seconds: s.holdOut)) }
            return FlowSection(steps: steps, rounds: s.rounds)
        }
        self.init(id: preset.id, name: preset.name, look: .breath, sections: sections)
    }

    /// #211: Stille = [Glocke bei `bellAtStart`] + stille `rest`-Stuecke mit `bell`-Schritten (Dauer 0) dazwischen;
    /// keine Glocke am Abschnittsende (`IntervalBells.offsets`). #212: `bellSoft` macht alle Glocken des Abschnitts leise.
    private static func silence(_ total: Int, _ s: AtemView.BreathSection) -> FlowSection {
        let bell = FlowStep(cue: .bell, seconds: 0, text: nil, say: nil, soft: s.bellSoft == true ? true : nil)
        var steps: [FlowStep] = s.bellAtStart == true ? [bell] : []
        var previous = 0
        for o in IntervalBells.offsets(durationSeconds: total, everySeconds: (s.bellEveryMinutes ?? 0) * 60) {
            steps += [FlowStep(cue: .rest, seconds: o - previous), bell]
            previous = o
        }
        steps.append(FlowStep(cue: .rest, seconds: total - previous))
        return FlowSection(steps: steps, rounds: 1)
    }

    /// Leser-Bruecke Workout: je Phase `work`, danach `rest` nur bei Pause > 0.
    /// Phasen-Kennung, `exerciseId` und `emoji` gehen nicht ein.
    init(_ set: WorkoutSet) {
        var steps: [FlowStep] = []
        func work(_ phase: WorkoutPhase, _ side: StepSide?) -> FlowStep {
            if let reps = phase.reps {
                return FlowStep(cue: .work, seconds: 0, text: phase.name, say: phase.hint, untilTap: true, reps: reps, side: side)
            }
            return FlowStep(cue: .work, seconds: phase.workDuration, text: phase.name, say: phase.hint, side: side)
        }
        for phase in set.phases {
            if phase.isBothSides {
                steps += [work(phase, .right), FlowStep(cue: .rest, seconds: WorkoutPhase.switchSeconds), work(phase, .left)]
            } else {
                steps.append(work(phase, nil))
            }
            if phase.restDuration > 0 { steps.append(FlowStep(cue: .rest, seconds: phase.restDuration)) }
        }
        self.init(id: set.id, name: set.name, look: .workout,
                  sections: [FlowSection(steps: steps, rounds: set.repetitions)])
    }
}

extension FlowSpec {
    /// #167: Leser-Bruecke offene Meditation (Phase "Dauer"): stille Strecken, dazwischen `bell` (Dauer 0).
    init(meditationMinutes: Int, bellEveryMinutes: Int) {
        let total = meditationMinutes * 60
        let offsets = IntervalBells.offsets(durationSeconds: total, everySeconds: bellEveryMinutes * 60)
        var steps: [FlowStep] = []
        var previous = 0
        for o in offsets {
            steps.append(FlowStep(cue: .rest, seconds: o - previous))
            steps.append(FlowStep(cue: .bell, seconds: 0))
            previous = o
        }
        steps.append(FlowStep(cue: .rest, seconds: total - previous))
        self.init(id: UUID(), name: "Meditation", look: .meditation,
                  sections: [FlowSection(steps: steps, rounds: 1)])
    }

    /// Zeitpunkte der `bell`-Schritte in Sekunden seit Beginn.
    var bellOffsets: [Int] {
        var t = 0
        var result: [Int] = []
        for step in sections.flatMap(\.steps) {
            if step.cue == .bell { result.append(t) }
            t += step.seconds
        }
        return result
    }
}

/// #202: Schrittfelder des Atem-Abspielers fuer Sperrbildschirm und Dynamic Island, rein aus dem Ablauf.
extension LiveStepFields {
    struct BreathStep {
        var fields: LiveStepFields
        /// Ende des Abschnitts ueber alle Runden (grosse Zeit).
        var sectionEnd: Date
        /// Ende der Sitzung ohne Halten (kleine Zeit, nur bei `totalOpen` false sichtbar).
        var sessionEnd: Date
    }

    /// `phaseStart` = Beginn des aktuellen Schritts; Glocken (0 s) und Halten bis Tippen zaehlen 0 s.
    static func breath(spec: FlowSpec, cursor: FlowCursor, label: String, phaseStart: Date) -> BreathStep {
        func seconds<S: Sequence>(_ steps: S) -> Int where S.Element == FlowStep {
            steps.reduce(0) { $0 + ($1.untilTap == true ? 0 : $1.seconds) }
        }
        func hasHold<S: Sequence>(_ steps: S) -> Bool where S.Element == FlowStep { steps.contains { $0.untilTap == true } }
        let section = spec.sections[cursor.section]
        let laterRounds = max(max(section.rounds, 1) - cursor.round - 1, 0)
        let later = spec.sections[(cursor.section + 1)...]
        let sectionRest = seconds(section.steps[cursor.step...]) + laterRounds * seconds(section.steps)
        let sessionRest = sectionRest + later.reduce(0) { $0 + max($1.rounds, 1) * seconds($1.steps) }
        let holdAhead = hasHold(section.steps[cursor.step...]) || (laterRounds > 0 && hasHold(section.steps))
            || later.contains { hasHold($0.steps) }
        let isHold = cursor.step(in: spec).untilTap == true
        var fields = LiveStepFields(stepLabel: label, stepKind: isHold ? "hold" : "timed", totalOpen: holdAhead)
        if isHold { fields.stepStartDate = phaseStart }
        return BreathStep(fields: fields, sectionEnd: phaseStart.addingTimeInterval(TimeInterval(sectionRest)),
                          sessionEnd: phaseStart.addingTimeInterval(TimeInterval(sessionRest)))
    }
}

private extension FlowStep {
    init(cue: StepCue, seconds: Int) {
        self.init(cue: cue, seconds: seconds, text: nil, say: nil)
    }
}

#endif // os(iOS)
