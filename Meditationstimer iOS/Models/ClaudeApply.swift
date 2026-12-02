//
//  ClaudeApply.swift
//  Meditationstimer
//
//  Reine Anwende-Logik fuer Lieferungen von Claude, #51 Schnitt 2a-1 (Programme, Atemuebungen, Uebungen 2a-2).
//  Kein Speicher, keine Benachrichtigung, keine Uhr (Zeit nur ueber `now`). Nur Foundation.
//

import Foundation

struct ClaudeOrigin: Codable, Hashable {
    var itemId: String
    var revision: Int
    var why: String
    var packageId: String?
    var packageName: String?
    var deliveredAt: Date
}

enum ClaudeApplyResult: Codable, Equatable {
    case applied
    case noEffect
    case rejected(code: String, reason: String)
}

struct ClaudeApplyLogEntry: Codable, Equatable {
    var deliveryId: String
    var result: ClaudeApplyResult
    var at: Date
}

/// Von Claude gelieferte Uebung (Regel 6, 12); `category` ist der englische Text der Lieferung.
struct ClaudeStoredExercise: Codable, Hashable {
    var id: UUID
    var name: String
    var nameEn: String?
    var category: String
    var effect: String
    var instructions: String
    var notes: String?
    var claude: ClaudeOrigin
}

/// #65: Vorhandene Claude-Gewohnheit (Eingang des Kerns, vom Gateway aus SwiftData gelesen).
struct ClaudeTrackerSnapshot: Codable, Equatable {
    var itemId: String
    var revision: Int
    var packageId: String?
}

/// #65: Auftrag an den Gateway (Ausgang des Kerns): anlegen/anpassen oder Herkunft loesen. Nie loeschen.
enum ClaudeTrackerOp: Codable, Equatable {
    case upsert(ClaudeTracker, origin: ClaudeOrigin)
    case release(itemId: String)
}

/// #63-2: Rahmen einer Challenge von Claude (Ablage `claudeChallenges`); `startDate` bleibt Kalendertag-Text.
struct ClaudeStoredChallenge: Codable, Equatable {
    var title: String
    var symbol: String
    var description: String?
    var startDate: String
    var stages: [ClaudeStoredStage]
    var claude: ClaudeOrigin
}

/// #63-4a: Eine Stufe des Rahmens; Inhalt je Art (heute nur Impulse), JSON `{"type":"impulses","impulses":[...]}`.
struct ClaudeStoredStage: Codable, Equatable {
    enum Content: Codable, Equatable {
        case impulses([ClaudeChallenge.Impulse])

        private enum Keys: String, CodingKey { case type, impulses }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: Keys.self)
            guard try c.decode(String.self, forKey: .type) == "impulses" else {
                throw DecodingError.dataCorruptedError(forKey: .type, in: c, debugDescription: "unbekannte Inhaltsart")
            }
            self = .impulses(try c.decode([ClaudeChallenge.Impulse].self, forKey: .impulses))
        }

        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: Keys.self)
            switch self {
            case .impulses(let list):
                try c.encode("impulses", forKey: .type)
                try c.encode(list, forKey: .impulses)
            }
        }
    }

    var days: Int
    var content: Content
}

/// Liest ein Element oder merkt sich, dass es unlesbar war (`value == nil`).
struct ClaudeLenient<T: Decodable>: Decodable {
    let value: T?
    init(from decoder: Decoder) throws { value = try? T(from: decoder) }
}

extension ClaudeStoredChallenge {
    private enum LegacyKeys: String, CodingKey { case days, impulses }

    /// Fehlt `stages`, gilt das Altformat (`days` + `impulses`) als eine Impuls-Stufe; kodiert wird nur `stages`.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = try c.decode(String.self, forKey: .title)
        symbol = try c.decode(String.self, forKey: .symbol)
        description = try c.decodeIfPresent(String.self, forKey: .description)
        startDate = try c.decode(String.self, forKey: .startDate)
        claude = try c.decode(ClaudeOrigin.self, forKey: .claude)
        if let list = try c.decodeIfPresent([ClaudeStoredStage].self, forKey: .stages) {
            stages = list
        } else {
            let old = try decoder.container(keyedBy: LegacyKeys.self)
            stages = [ClaudeStoredStage(days: try old.decode(Int.self, forKey: .days),
                                        content: .impulses(try old.decode([ClaudeChallenge.Impulse].self, forKey: .impulses)))]
        }
    }
}

struct ClaudeApplyState: Codable, Equatable {
    var sets: [WorkoutSet]
    var presets: [AtemView.Preset]
    var exercises: [ClaudeStoredExercise]
    var log: [ClaudeApplyLogEntry]   // neueste zuletzt, hoechstens 50
    var reminders: [SmartReminder] = []   // #61: smarte Erinnerungen (Ablage `smartReminders`)
    var trackers: [ClaudeTrackerSnapshot] = []   // #65: Claude-Gewohnheiten (Ablage SwiftData)
    var trackerOps: [ClaudeTrackerOp] = []   // #65: Ergebnis des Kerns fuer den Gateway, nicht gespeichert
    var challenges: [ClaudeStoredChallenge] = []   // #63-2: Challenge-Rahmen (Ablage `claudeChallenges`)
}

/// Wendet eine Lieferung auf eine Kopie des Zustands an: ganz oder gar nicht (Bausteine), jedes Ergebnis wird gemerkt.
func apply(_ delivery: ClaudeDelivery, to state: ClaudeApplyState,
           lastSnapshotAt: Date?, now: Date) -> (ClaudeApplyState, ClaudeApplyResult) {
    if let known = state.log.first(where: { $0.deliveryId == delivery.deliveryId }) {
        return (state, known.result)
    }
    var work = state
    var result = ClaudeApplyResult.noEffect
    for item in delivery.items {
        let one: ClaudeApplyResult
        switch item {
        case .program(let p):
            one = applyProgram(p, from: delivery, to: &work, lastSnapshotAt: lastSnapshotAt, initialSets: state.sets)
        case .exercise(let e): one = applyExercise(e, from: delivery, to: &work)
        case .breath(let b): one = applyBreath(b, from: delivery, to: &work, lastSnapshotAt: lastSnapshotAt)
        case .withdrawal(let w): one = applyWithdrawal(w, to: &work, lastSnapshotAt: lastSnapshotAt)
        case .reminder(let r): one = applyReminder(r, from: delivery, to: &work, lastSnapshotAt: lastSnapshotAt, now: now)
        case .tracker(let t): one = applyTracker(t, from: delivery, to: &work)
        case .challenge(let c): one = applyChallenge(c, from: delivery, to: &work)
        default:
            one = .rejected(code: "KIND_NOT_SUPPORTED", reason: "Diese Art von Baustein kann die App noch nicht annehmen.")
        }
        if case .rejected = one { result = one; break }
        if one == .applied { result = .applied }
    }
    if case .rejected = result {} else if let limit = reminderLimitResult(delivery, work) { result = limit }
    var final = state
    if case .rejected = result {} else {
        final.sets = work.sets; final.presets = work.presets; final.exercises = work.exercises; final.reminders = work.reminders
        final.trackers = work.trackers; final.trackerOps = work.trackerOps; final.challenges = work.challenges
    }
    final.log.append(ClaudeApplyLogEntry(deliveryId: delivery.deliveryId, result: result, at: now))
    if final.log.count > 50 { final.log.removeFirst(final.log.count - 50) }
    return (final, result)
}

private func origin(_ itemId: String, _ revision: Int, _ d: ClaudeDelivery) -> ClaudeOrigin {
    ClaudeOrigin(itemId: itemId, revision: revision, why: d.why, packageId: d.package?.packageId,
                 packageName: d.package?.name, deliveredAt: d.createdAt)
}

/// Regel 8: Hat Henning den Baustein nach der letzten Abschrift geaendert (oder gibt es keine Abschrift)?
func isBlockedByIphone(modifiedAt: Date?, lastSnapshotAt: Date?) -> Bool {
    guard let modifiedAt else { return false }
    guard let lastSnapshotAt else { return true }
    return modifiedAt > lastSnapshotAt
}

private let changedOnIphone = ClaudeApplyResult.rejected(
    code: "CHANGED_ON_IPHONE", reason: "Henning hat den Baustein inzwischen geändert; bitte neu lesen")

/// Regel 12: englische Kategorie der Lieferung ueber den Fallnamen auf `ExerciseCategory`.
func mapCategory(_ english: String) -> ExerciseCategory? {
    ExerciseCategory.allCases.first { "\($0)" == english }
}

/// Regel 10: `builtin.*` aus der Datenbank; `claude.*` aus der Lieferung, dann aus dem Zustand;
/// `own.*` aus einer Phase der Programme im Eingangszustand.
func resolveStepName(_ id: String, delivery d: ClaudeDelivery, exercises: [ClaudeStoredExercise],
                     initialSets: [WorkoutSet]) -> String? {
    if id.hasPrefix("builtin.") { return ExerciseDatabase.info(forId: id)?.name }
    if id.hasPrefix("claude.") {
        for case .exercise(let e) in d.items where e.itemId == id { return e.name }
        return exercises.first { $0.claude.itemId == id }?.name
    }
    if id.hasPrefix("own.") {
        return initialSets.lazy.flatMap(\.phases).first { $0.exerciseId == id }?.name
    }
    return nil
}

/// Regel 12 vor Regel 7: Kategorie wird vor der Revision geprueft. Uebungen haben kein `modifiedAt` (Regel 8).
func applyExercise(_ e: ClaudeExercise, from d: ClaudeDelivery, to state: inout ClaudeApplyState) -> ClaudeApplyResult {
    guard mapCategory(e.category) != nil else {
        return .rejected(code: "CATEGORY_UNKNOWN", reason: "Die Kategorie \"\(e.category)\" kennt die App nicht; bitte neu lesen.")
    }
    let index = state.exercises.firstIndex { $0.claude.itemId == e.itemId }
    if let i = index, e.revision <= state.exercises[i].claude.revision { return .noEffect }
    let stored = ClaudeStoredExercise(id: index.map { state.exercises[$0].id } ?? UUID(), name: e.name, nameEn: e.nameEn,
                                      category: e.category, effect: e.effect, instructions: e.instructions,
                                      notes: e.notes, claude: origin(e.itemId, e.revision, d))
    if let i = index { state.exercises[i] = stored } else { state.exercises.append(stored) }
    return .applied
}

func applyProgram(_ p: ClaudeProgram, from d: ClaudeDelivery, to state: inout ClaudeApplyState,
                  lastSnapshotAt: Date?, initialSets: [WorkoutSet]) -> ClaudeApplyResult {
    let index = state.sets.firstIndex { $0.claude?.itemId == p.itemId }
    if let i = index {
        let old = state.sets[i]
        if p.revision <= (old.claude?.revision ?? 0) { return .noEffect }
        if isBlockedByIphone(modifiedAt: old.modifiedAt, lastSnapshotAt: lastSnapshotAt) { return changedOnIphone }
    }
    var phases: [WorkoutPhase] = []
    for step in p.steps {
        guard let name = resolveStepName(step.exerciseId, delivery: d, exercises: state.exercises,
                                         initialSets: initialSets) else {
            return .rejected(code: "EXERCISE_UNKNOWN",
                             reason: "Die Übung \"\(step.exerciseId)\" kennt die App nicht; bitte neu lesen.")
        }
        phases.append(WorkoutPhase(name: name, workDuration: step.workSeconds, restDuration: step.restSeconds,
                                   exerciseId: step.exerciseId, hint: step.hint))
    }
    var set = WorkoutSet(id: index.map { state.sets[$0].id } ?? UUID(), name: p.name, emoji: p.symbol,
                         phases: phases, repetitions: p.rounds, description: p.description)
    set.claude = origin(p.itemId, p.revision, d)
    if let i = index { state.sets[i] = set } else { state.sets.append(set) }
    return .applied
}

func applyBreath(_ b: ClaudeBreath, from d: ClaudeDelivery, to state: inout ClaudeApplyState,
                 lastSnapshotAt: Date?) -> ClaudeApplyResult {
    let index = state.presets.firstIndex { $0.claude?.itemId == b.itemId }
    if let i = index {
        let old = state.presets[i]
        if b.revision <= (old.claude?.revision ?? 0) { return .noEffect }
        if isBlockedByIphone(modifiedAt: old.modifiedAt, lastSnapshotAt: lastSnapshotAt) { return changedOnIphone }
    }
    var preset = AtemView.Preset(id: index.map { state.presets[$0].id } ?? UUID(), name: b.name, emoji: b.symbol,
                                 inhale: b.inhaleSeconds, holdIn: b.holdInSeconds, exhale: b.exhaleSeconds,
                                 holdOut: b.holdOutSeconds, repetitions: b.rounds, description: b.description)
    preset.claude = origin(b.itemId, b.revision, d)
    if let i = index { state.presets[i] = preset } else { state.presets.append(preset) }
    return .applied
}

/// Regel 8 und 9: Treffer nur ueber `claude` (itemId und/oder packageId); erst Treffermenge, dann Sperrpruefung, dann entfernen.
func applyWithdrawal(_ w: ClaudeWithdrawal, to state: inout ClaudeApplyState, lastSnapshotAt: Date?) -> ClaudeApplyResult {
    func hit(_ o: ClaudeOrigin?) -> Bool {
        guard let o else { return false }
        return (w.itemId != nil && o.itemId == w.itemId) || (w.packageId != nil && o.packageId == w.packageId)
    }
    let sets = state.sets.filter { hit($0.claude) }
    let presets = state.presets.filter { hit($0.claude) }
    let exercises = state.exercises.filter { hit($0.claude) }
    let reminders = state.reminders.filter { hit($0.claude) }
    let trackers = state.trackers.filter {   // #65: keine Sperrpruefung, Ruecknahme loest nur die Herkunft
        (w.itemId != nil && $0.itemId == w.itemId) || (w.packageId != nil && $0.packageId == w.packageId)
    }
    let challenges = state.challenges.filter { hit($0.claude) }   // #63-2: ohne Sperrpruefung (kein `modifiedAt`)
    if sets.isEmpty && presets.isEmpty && exercises.isEmpty && reminders.isEmpty && trackers.isEmpty
        && challenges.isEmpty { return .noEffect }
    let blocked = sets.contains { isBlockedByIphone(modifiedAt: $0.modifiedAt, lastSnapshotAt: lastSnapshotAt) }
        || presets.contains { isBlockedByIphone(modifiedAt: $0.modifiedAt, lastSnapshotAt: lastSnapshotAt) }
        || reminders.contains { isBlockedByIphone(modifiedAt: $0.modifiedAt, lastSnapshotAt: lastSnapshotAt) }
    if blocked { return changedOnIphone }
    state.sets.removeAll { hit($0.claude) }
    state.presets.removeAll { hit($0.claude) }
    state.exercises.removeAll { hit($0.claude) }
    state.reminders.removeAll { hit($0.claude) }
    state.challenges.removeAll { hit($0.claude) }
    state.trackers.removeAll { trackers.contains($0) }
    state.trackerOps += trackers.map { .release(itemId: $0.itemId) }
    return .applied
}

// MARK: - Erinnerungen (#61)

private let reminderWeekdays = Dictionary(uniqueKeysWithValues: Weekday.allCases.map { ($0.rawValue, $0) })

/// R5: Kennung des Ziels muss auf Programm bzw. Atemuebung (Zustand oder Lieferung) zeigen; `nil` = unbekannt.
private func resolveReminderTarget(_ t: ClaudeReminder.Target, delivery d: ClaudeDelivery,
                                   state: ClaudeApplyState) -> ReminderTarget? {
    switch t.type {
    case "meditation": return .meditation
    case "noalc": return .noalc
    case "workout":
        guard let id = t.targetId else { return .workout(programId: nil) }
        let known = state.sets.contains { SessionDiary.programId(claudeItemId: $0.claude?.itemId, uuid: $0.id) == id }
            || d.items.contains { if case .program(let p) = $0 { return p.itemId == id } else { return false } }
        return known ? .workout(programId: id) : nil
    default:
        guard let id = t.targetId else { return nil }
        let known = state.presets.contains { SessionDiary.programId(claudeItemId: $0.claude?.itemId, uuid: $0.id) == id }
            || d.items.contains { if case .breath(let b) = $0 { return b.itemId == id } else { return false } }
        return known ? .breath(breathId: id) : nil
    }
}

/// R2: Uhrzeit des Tages `now`; faellt sie in eine Zeitumstellung, am Folgetag.
private func reminderTriggerTime(hour: Int, minute: Int, now: Date) -> Date {
    let cal = Calendar.current
    if let t = cal.date(bySettingHour: hour, minute: minute, second: 0, of: now) { return t }
    let next = cal.date(byAdding: .day, value: 1, to: now) ?? now
    return cal.date(bySettingHour: hour, minute: minute, second: 0, of: next) ?? now
}

func applyReminder(_ r: ClaudeReminder, from d: ClaudeDelivery, to state: inout ClaudeApplyState,
                   lastSnapshotAt: Date?, now: Date) -> ClaudeApplyResult {
    guard let target = resolveReminderTarget(r.target, delivery: d, state: state) else {
        return .rejected(code: "TARGET_UNKNOWN", reason: "Das Ziel der Erinnerung „\(r.title)“ gibt es in der App nicht.")
    }
    let index = state.reminders.firstIndex { $0.claude?.itemId == r.itemId }
    if let i = index {
        let old = state.reminders[i]
        if r.revision <= (old.claude?.revision ?? 0) { return .noEffect }
        if isBlockedByIphone(modifiedAt: old.modifiedAt, lastSnapshotAt: lastSnapshotAt) { return changedOnIphone }
    }
    let type: ActivityType
    switch target {
    case .workout: type = .workout
    case .noalc: type = .noalc
    case .meditation, .breath: type = .mindfulness
    }
    var reminder = SmartReminder(id: index.map { state.reminders[$0].id } ?? UUID(), title: r.title, message: r.message,
                                 hoursInactive: r.lookbackHours,
                                 triggerTime: reminderTriggerTime(hour: r.hour, minute: r.minute, now: now),
                                 isEnabled: index.map { state.reminders[$0].isEnabled } ?? true,
                                 selectedDays: Set(r.weekdays.compactMap { reminderWeekdays[$0] }), activityType: type)
    reminder.target = target
    reminder.claude = origin(r.itemId, r.revision, d)
    if let i = index { state.reminders[i] = reminder } else { state.reminders.append(reminder) }
    return .applied
}

/// R6: Nur bei Lieferungen mit `reminder`; mehr als sechs aktive Claude-Erinnerungen lehnen alles ab.
private func reminderLimitResult(_ d: ClaudeDelivery, _ work: ClaudeApplyState) -> ClaudeApplyResult? {
    guard d.items.contains(where: { if case .reminder = $0 { return true } else { return false } }) else { return nil }
    let n = work.reminders.filter { $0.claude != nil && $0.isEnabled }.count
    guard n > 6 else { return nil }
    return .rejected(code: "REMINDER_LIMIT", reason: "Höchstens sechs Erinnerungen von Claude gleichzeitig; diese Lieferung ergäbe \(n).")
}

// MARK: - Gewohnheiten (#65)

/// Festlegung 3: Treffer ueber den Snapshot; gleiche oder aeltere Revision ohne Wirkung. Tracker haben kein `modifiedAt`.
func applyTracker(_ t: ClaudeTracker, from d: ClaudeDelivery, to state: inout ClaudeApplyState) -> ClaudeApplyResult {
    let snapshot = ClaudeTrackerSnapshot(itemId: t.itemId, revision: t.revision, packageId: d.package?.packageId)
    if let i = state.trackers.firstIndex(where: { $0.itemId == t.itemId }) {
        if t.revision <= state.trackers[i].revision { return .noEffect }
        state.trackers[i] = snapshot
    } else {
        state.trackers.append(snapshot)
    }
    state.trackerOps.append(.upsert(t, origin: origin(t.itemId, t.revision, d)))
    return .applied
}

// MARK: - Challenges (#63-2)

/// Neue `itemId` anhaengen, hoehere Revision ersetzt den Rahmen an derselben Stelle, sonst ohne Wirkung.
func applyChallenge(_ c: ClaudeChallenge, from d: ClaudeDelivery, to state: inout ClaudeApplyState) -> ClaudeApplyResult {
    let stored = ClaudeStoredChallenge(title: c.title, symbol: c.symbol, description: c.description, startDate: c.startDate,
                                       stages: [ClaudeStoredStage(days: c.days, content: .impulses(c.impulses))],
                                       claude: origin(c.itemId, c.revision, d))
    if let i = state.challenges.firstIndex(where: { $0.claude.itemId == c.itemId }) {
        if c.revision <= state.challenges[i].claude.revision { return .noEffect }
        state.challenges[i] = stored
    } else {
        state.challenges.append(stored)
    }
    return .applied
}
