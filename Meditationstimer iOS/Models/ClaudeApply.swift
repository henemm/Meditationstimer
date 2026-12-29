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
    var card: ClaudeCard? = nil   // #173: Karte unter "Heute" (nil = keine Karte; alte Herkunft ohne Feld bleibt lesbar)
}

/// #173: Kartenangaben einer Gewohnheit von Claude: Frage, Antwortart, Erfuellt-Regel (Regel wird in S6 nur gespeichert).
struct ClaudeCard: Codable, Hashable {
    struct Answer: Codable, Hashable {
        enum Kind: String, Codable { case scale, note, auto }   // #177: auto = fuellt sich aus der Quelle (`goal`)
        var type: Kind; var note: Bool?; var min: Int?; var max: Int?
        var goal: ClaudeChallenge.Impulse.Goal? = nil
    }
    /// #177: Wochenrhythmus "times-mal pro Woche" (`unit` nur "week"); nil = taeglich.
    struct Rhythm: Codable, Hashable { var unit: String; var times: Int }
    struct Fulfilled: Codable, Hashable {
        enum Rule: String, Codable { case entered, atLeast, atMost }
        var rule: Rule; var value: Int?
    }
    var text: String; var answer: Answer; var fulfilled: Fulfilled?
    var rhythm: Rhythm? = nil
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
    var hasCard: Bool? = nil   // #178: Karte unter "Heute" (nil/false = keine Karte, Ziel `card` unbekannt)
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
    var days: Int
    var impulses: [ClaudeChallenge.Impulse]
    var claude: ClaudeOrigin
    var stageDays: [Int]? = nil   // #175: Dauer je Stufe (nil bei einer Stufe und in Altdaten)
    var extendedBy: Int? = nil   // #380: Tage verlaengert (nil in Altdaten)
    var madeUpDays: [String]? = nil   // #380: nachgeholte Tage `JJJJ-MM-TT` (Ortszeit)
    var askedDays: [String]? = nil   // #380: schon gefragte ausgelassene Tage `JJJJ-MM-TT` (Ortszeit)

    /// #380: Gespeicherte Entscheidungen fuer den Rechenkern; unlesbare Tage fallen weg.
    func decisions(calendar: Calendar) -> ChallengeProgress.Decisions {
        func days(_ list: [String]?) -> Set<Date> { Set((list ?? []).compactMap { ChallengeProgress.startDay(from: $0, calendar: calendar) }) }
        return ChallengeProgress.Decisions(extendedBy: extendedBy ?? 0, madeUp: days(madeUpDays), asked: days(askedDays))
    }
}

/// #396: Satz von Claude samt dem Satz von vorher ("" = kein Satz), fuer die Ruecknahme (Ablage `claudeMeditationText`).
struct ClaudeStoredMeditationText: Codable, Equatable {
    var itemId: String
    var revision: Int
    var text: String
    var previous: String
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
    var knownTrackers: [String: String] = [:]   // #213: eigene Tracker `own.<uuid>` -> Name, fuer Ziel-Stufen
    var introText: String = ""   // #396: Satz im Meditations-Tab (Ablage `introText`, "" = kein Satz)
    var meditationText: ClaudeStoredMeditationText? = nil   // #396: Herkunft des Satzes von Claude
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
        case .withdrawal(let w):
            let text = withdrawMeditationText(w, from: &work)   // #396
            let rest = applyWithdrawal(w, to: &work, lastSnapshotAt: lastSnapshotAt)
            if case .rejected = rest { one = rest } else { one = text == .applied ? .applied : rest }
        case .reminder(let r): one = applyReminder(r, from: delivery, to: &work, lastSnapshotAt: lastSnapshotAt, now: now)
        case .tracker(let t): one = applyTracker(t, from: delivery, to: &work)
        case .challenge(let c): one = applyChallenge(c, from: delivery, to: &work)
        case .meditationText(let t): one = applyMeditationText(t, to: &work)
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
        final.introText = work.introText; final.meditationText = work.meditationText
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
    // #193: Teile x Runden x Schritte ausrollen, Marken je Phase; ohne Teile ein Durchgang wie bisher
    for part in p.parts ?? [ClaudeProgramPart(name: "", rounds: 1, steps: p.steps)] {
        for round in 1...max(1, part.rounds) {
            for step in part.steps {
                guard let name = resolveStepName(step.exerciseId, delivery: d, exercises: state.exercises,
                                                 initialSets: initialSets) else {
                    return .rejected(code: "EXERCISE_UNKNOWN",
                                     reason: "Die Übung \"\(step.exerciseId)\" kennt die App nicht; bitte neu lesen.")
                }
                var phase = WorkoutPhase(name: name, workDuration: step.workSeconds ?? 30, restDuration: step.restSeconds,
                                         exerciseId: step.exerciseId, hint: step.hint, reps: step.reps)
                phase.bothSides = step.bothSides == true ? true : nil
                if p.parts != nil { (phase.partName, phase.partRound, phase.partRounds) = (part.name, round, part.rounds) }
                phases.append(phase)
            }
        }
    }
    var set = WorkoutSet(id: index.map { state.sets[$0].id } ?? UUID(), name: p.name, emoji: p.symbol,
                         phases: phases, repetitions: p.rounds ?? 1, description: p.description)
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
                                 inhale: b.inhaleSeconds ?? 0, holdIn: b.holdInSeconds ?? 0, exhale: b.exhaleSeconds ?? 0,
                                 holdOut: b.holdOutSeconds ?? 0, repetitions: b.rounds ?? 1, description: b.description)
    if let sections = b.sections {
        // #180: Folgerunden x Abschnitte ausrollen; ein Atem-Abschnitt bei Folgerunde 1 bleibt flach (withSections)
        let round = sections.map {
            AtemView.BreathSection(inhale: $0.inhaleSeconds, holdIn: $0.holdInSeconds, exhale: $0.exhaleSeconds,
                                   holdOut: $0.holdOutSeconds, rounds: $0.rounds, untilTap: $0.untilTap ? true : nil,
                                   silenceSeconds: $0.silenceSeconds, bellAtStart: $0.bellAtStart ? true : nil,
                                   bellEveryMinutes: $0.bellEveryMinutes, title: $0.title,  // #211: Stille, Glocken, Titel
                                   text: $0.text, bellSoft: $0.bellSoft ? true : nil)  // #212: Satz, leise Glocke
        }
        preset = preset.withSections((0..<(b.rounds ?? 1)).flatMap { _ in round })
    }
    preset.endGong = b.endGong   // #211: nil = Schlussgong
    preset.claude = origin(b.itemId, b.revision, d)
    // #180: geliefertes "circle" gilt; fehlt display, bleibt die lokale Darstellung (#164)
    preset.display = b.display == "circle" ? .circle : index.map { state.presets[$0].display } ?? nil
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

// MARK: - Satz fuer die freie Meditation (#396)

/// Ersetzt den Satz; merkt den Satz von vorher (bei gleicher `itemId` bleibt der von vor der ersten Fassung).
func applyMeditationText(_ t: ClaudeMeditationText, to state: inout ClaudeApplyState) -> ClaudeApplyResult {
    let same = state.meditationText?.itemId == t.itemId ? state.meditationText : nil
    if let same, t.revision <= same.revision { return .noEffect }
    let previous = same?.previous ?? state.introText
    state.meditationText = ClaudeStoredMeditationText(itemId: t.itemId, revision: t.revision, text: t.text, previous: previous)
    state.introText = t.text
    return .applied
}

/// Ruecknahme per `itemId`: Satz von vorher zurueck, ausser Henning hat ihn inzwischen geaendert (dann ohne Wirkung).
func withdrawMeditationText(_ w: ClaudeWithdrawal, from state: inout ClaudeApplyState) -> ClaudeApplyResult {
    guard let stored = state.meditationText, w.itemId == stored.itemId else { return .noEffect }
    state.meditationText = nil
    guard IntroText.normalized(state.introText) == stored.text else { return .noEffect }
    state.introText = stored.previous
    return .applied
}

// MARK: - Erinnerungen (#61)

private let reminderWeekdays = Dictionary(uniqueKeysWithValues: Weekday.allCases.map { ($0.rawValue, $0) })

/// R5: Kennung des Ziels muss auf Programm, Atemuebung, Karte bzw. Stufenplan (Zustand oder Lieferung) zeigen; `nil` = unbekannt.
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
    case "card":   // #178: Tracker mit Karte aus dieser Lieferung oder Claude-Gewohnheit im Bestand
        guard let id = t.targetId else { return nil }
        let known = state.trackers.contains { $0.itemId == id && $0.hasCard == true }
            || d.items.contains { if case .tracker(let c) = $0 { return c.itemId == id && c.card != nil } else { return false } }
        return known ? .card(itemId: id) : nil
    case "challenge":   // #342: laufender Stufenplan im Bestand oder aus dieser Lieferung (gleich an welcher Stelle)
        guard let id = t.targetId else { return nil }
        let known = state.challenges.contains { $0.claude.itemId == id }
            || d.items.contains { if case .challenge(let c) = $0 { return c.itemId == id } else { return false } }
        return known ? .challenge(itemId: id) : nil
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
    let target = r.target.map { resolveReminderTarget($0, delivery: d, state: state) }
    if case .some(.none) = target {
        return .rejected(code: "TARGET_UNKNOWN", reason: "Das Ziel der Erinnerung „\(r.title)“ gibt es in der App nicht.")
    }
    let index = state.reminders.firstIndex { $0.claude?.itemId == r.itemId }
    if let i = index {
        let old = state.reminders[i]
        if r.revision <= (old.claude?.revision ?? 0) { return .noEffect }
        if isBlockedByIphone(modifiedAt: old.modifiedAt, lastSnapshotAt: lastSnapshotAt) { return changedOnIphone }
    }
    // #342: ohne Ziel neutral wie eine eigene ungekoppelte Erinnerung (Art mindfulness, Standardrueckblick 12 h)
    let type: ActivityType
    switch target ?? nil {
    case .workout: type = .workout
    case .noalc: type = .noalc
    case .meditation, .breath, .card, .challenge, nil: type = .mindfulness
    }
    var reminder = SmartReminder(id: index.map { state.reminders[$0].id } ?? UUID(), title: r.title, message: r.message,
                                 hoursInactive: r.lookbackHours ?? 12,
                                 triggerTime: reminderTriggerTime(hour: r.hour, minute: r.minute, now: now),
                                 isEnabled: index.map { state.reminders[$0].isEnabled } ?? true,
                                 selectedDays: Set(r.weekdays.compactMap { reminderWeekdays[$0] }), activityType: type)
    reminder.target = target ?? nil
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
    if let goal = t.card?.answer.goal, goal.source == .tracker,   // #177: Quelle Tracker muss bekannt sein
       challengeTrackerName(goal.trackerId ?? "", d, state) == nil {
        return .rejected(code: "TARGET_UNKNOWN", reason: "Den Tracker der Gewohnheit „\(t.name)“ gibt es in der App nicht.")
    }
    let snapshot = ClaudeTrackerSnapshot(itemId: t.itemId, revision: t.revision, packageId: d.package?.packageId,
                                         hasCard: t.card != nil)
    if let i = state.trackers.firstIndex(where: { $0.itemId == t.itemId }) {
        if t.revision <= state.trackers[i].revision { return .noEffect }
        state.trackers[i] = snapshot
    } else {
        state.trackers.append(snapshot)
    }
    var stored = origin(t.itemId, t.revision, d)
    stored.card = t.card
    state.trackerOps.append(.upsert(t, origin: stored))
    return .applied
}

// MARK: - Challenges (#63-2)

/// Neue `itemId` anhaengen, hoehere Revision ersetzt den Rahmen an derselben Stelle, sonst ohne Wirkung.
func applyChallenge(_ c: ClaudeChallenge, from d: ClaudeDelivery, to state: inout ClaudeApplyState) -> ClaudeApplyResult {
    var impulses = c.impulses
    for i in impulses.indices where impulses[i].goal?.source == .tracker {
        guard let name = challengeTrackerName(impulses[i].goal?.trackerId ?? "", d, state) else {
            return .rejected(code: "TARGET_UNKNOWN", reason: "Den Tracker der Challenge „\(c.title)“ gibt es in der App nicht.")
        }
        impulses[i].goal?.trackerName = name
    }
    let stored = ClaudeStoredChallenge(title: c.title, symbol: c.symbol, description: c.description, startDate: c.startDate,
                                       days: c.days, impulses: impulses, claude: origin(c.itemId, c.revision, d),
                                       stageDays: c.stageDays)
    if let i = state.challenges.firstIndex(where: { $0.claude.itemId == c.itemId }) {
        if c.revision <= state.challenges[i].claude.revision { return .noEffect }
        state.challenges[i] = stored
    } else {
        state.challenges.append(stored)
    }
    return .applied
}

/// #213: Name des Ziel-Trackers; nil = unbekannt. `builtin.noalc` immer, `own.<uuid>` ueber `knownTrackers`,
/// `claude.<id>` im Bestand oder in derselben Lieferung, gleich an welcher Stelle (Name aus dieser Lieferung, sonst leer und in der Anzeige nachgeschlagen).
private func challengeTrackerName(_ id: String, _ d: ClaudeDelivery, _ state: ClaudeApplyState) -> String? {
    if id == "builtin.noalc" { return "NoAlc" }
    if let name = state.knownTrackers[id] { return name }
    guard id.hasPrefix("claude.") else { return nil }
    for case .tracker(let t) in d.items where t.itemId == id { return t.name }   // Runde 7: auch nach der Karte geliefert
    guard state.trackers.contains(where: { $0.itemId == id }) else { return nil }
    for case .upsert(let t, _) in state.trackerOps where t.itemId == id { return t.name }
    return ""
}
