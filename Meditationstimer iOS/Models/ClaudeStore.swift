//
//  ClaudeStore.swift
//  Meditationstimer iOS
//
//  #51 Schnitt 2b-1: Persistenz um die reine Funktion `apply` (ClaudeApply.swift bleibt rein).
//  Spec: DOCS/specs/features/feature-51-s2b-speichern.md
//

import Foundation

extension Notification.Name {
    static let claudeStoreDidChange = Notification.Name("ClaudeStore.didChange")
}

/// #267 D5: Vorzeitig beendeter Stufenplan mit dem Tag des Beendens (JJJJ-MM-TT Ortszeit); der Reiter zeigt ihn nicht mehr.
struct ClaudeEndedChallenge: Codable, Equatable {
    var challenge: ClaudeStoredChallenge
    var ended: String
}

enum ClaudeListState: Equatable { case missing, stored, unreadable }

/// Inhalt von `claudeState`: nur das Gedaechtnis, nicht die Listen (die liegen unter ihren eigenen Keys).
struct ClaudeStoredState: Codable, Equatable {
    var exercises: [ClaudeStoredExercise] = []
    var log: [ClaudeApplyLogEntry] = []
}

extension AtemView.Preset {
    static let backupKeyPrefix = "atemPresetsBackup."
    static func loadStored(from defaults: UserDefaults, key: String = "atemPresets",
                           now: Date = Date()) -> [AtemView.Preset]? {
        guard let data = defaults.data(forKey: key) else { return nil }
        if let decoded = try? JSONDecoder().decode([AtemView.Preset].self, from: data) { return decoded }
        WorkoutSet.backUpUnreadable(data, prefix: backupKeyPrefix, in: defaults, now: now)
        return nil
    }
}

/// Die reine Funktion `apply`; der Name ist in `ClaudeStore` durch die gleichnamige Methode verdeckt.
private func applyToState(_ d: ClaudeDelivery, _ s: ClaudeApplyState, _ last: Date?, _ now: Date)
    -> (ClaudeApplyState, ClaudeApplyResult) {
    apply(d, to: s, lastSnapshotAt: last, now: now)
}

enum ClaudeStore {
    static let setsKey = "workoutProgramSets"
    static let presetsKey = "atemPresets"
    static let stateKey = "claudeState"
    static let smartRemindersKey = "smartReminders"
    static let challengesKey = "claudeChallenges"
    static let endedChallengesKey = "claudeEndedChallenges"   // #267 D5: beendete Plaene, nur fuer die Abschrift
    static let stateBackupPrefix = "claudeStateBackup."
    static let introTextKey = "introText"   // #396: Satz im Meditations-Tab (gleicher Key wie @AppStorage)
    static let meditationTextKey = "claudeMeditationText"   // #396: Herkunft des Satzes von Claude

    /// #396: Herkunft des gelieferten Satzes; fehlend oder unlesbar -> nil.
    static func loadMeditationText(from defaults: UserDefaults) -> ClaudeStoredMeditationText? {
        defaults.data(forKey: meditationTextKey).flatMap { try? JSONDecoder().decode(ClaudeStoredMeditationText.self, from: $0) }
    }

    private static func storeMeditationText(_ new: ClaudeApplyState, in defaults: UserDefaults) {
        defaults.set(new.introText, forKey: introTextKey)
        if let stored = new.meditationText, let data = try? JSONEncoder().encode(stored) {
            defaults.set(data, forKey: meditationTextKey)
        } else {
            defaults.removeObject(forKey: meditationTextKey)
        }
    }

    /// #51 2b-2: Unveraendert -> nil (nichts schreiben), ausser `isNew` (ueber die Neu-Karte angelegt, AC-14). Sonst `modifiedAt = now`, per id ersetzen, sonst anhaengen.
    static func savingEdit<T: Identifiable & Equatable>(_ edited: T, original: T, in list: [T],
                                                        modifiedAt: WritableKeyPath<T, Date?>, now: Date, isNew: Bool = false) -> [T]? {
        if edited == original && !isNew { return nil }
        var stamped = edited
        stamped[keyPath: modifiedAt] = now
        var result = list
        if let i = result.firstIndex(where: { $0.id == stamped.id }) { result[i] = stamped } else { result.append(stamped) }
        return result
    }

    static let unreadableResult = ClaudeApplyResult.rejected(
        code: "LIST_UNREADABLE",
        reason: "Die gespeicherten Programme oder Atemübungen sind nicht lesbar; bitte später neu lesen.")

    /// Gespeichert (mit Vorgaben ergaenzt) oder Vorgaben; unlesbar wird gesichert und zeigt Vorgaben.
    static func loadSets(from defaults: UserDefaults, now: Date = Date()) -> (list: [WorkoutSet], state: ClaudeListState) {
        guard defaults.data(forKey: setsKey) != nil else { return (defaultWorkoutSets, .missing) }
        guard let stored = WorkoutSet.loadStored(from: defaults, key: setsKey, now: now) else {
            return (defaultWorkoutSets, .unreadable)
        }
        return (WorkoutSet.migratingPresets(stored, presets: defaultWorkoutSets), .stored)
    }

    static func loadPresets(from defaults: UserDefaults, now: Date = Date()) -> (list: [AtemView.Preset], state: ClaudeListState) {
        guard defaults.data(forKey: presetsKey) != nil else { return (MeditationTab.defaultPresets, .missing) }
        guard let stored = AtemView.Preset.loadStored(from: defaults, key: presetsKey, now: now) else {
            return (MeditationTab.defaultPresets, .unreadable)
        }
        return (MeditationTab.migratingPresets(stored), .stored)
    }

    private static func loadState(from defaults: UserDefaults, now: Date) -> ClaudeStoredState {
        guard let data = defaults.data(forKey: stateKey) else { return ClaudeStoredState() }
        if let decoded = try? JSONDecoder().decode(ClaudeStoredState.self, from: data) { return decoded }
        WorkoutSet.backUpUnreadable(data, prefix: stateBackupPrefix, in: defaults, now: now)
        return ClaudeStoredState()
    }

    /// #57 S3: Liest `claudeState` ohne Sicherung und ohne Schreiben; unlesbar -> leer und `unreadable`.
    static func readState(from defaults: UserDefaults) -> (state: ClaudeStoredState, unreadable: Bool) {
        guard let data = defaults.data(forKey: stateKey) else { return (ClaudeStoredState(), false) }
        guard let state = try? JSONDecoder().decode(ClaudeStoredState.self, from: data) else { return (ClaudeStoredState(), true) }
        return (state, false)
    }

    /// #51 S3: Gelieferte Uebung (`claude.*`) aus dem Zustand; Katalog bleibt Sache von `ExerciseDatabase`.
    private static func storedExerciseEntry(id: String, defaults: UserDefaults) -> ClaudeStoredExercise? {
        guard id.hasPrefix("claude.") else { return nil }
        return loadState(from: defaults, now: Date()).exercises.first { $0.claude.itemId == id }
    }

    static func storedExercise(id: String, defaults: UserDefaults = .standard) -> ExerciseInfo? {
        guard let e = storedExerciseEntry(id: id, defaults: defaults) else { return nil }
        return ExerciseInfo(id: id, name: e.name, category: mapCategory(e.category) ?? .fullBody,
                            effect: e.effect, instructions: e.instructions, notes: e.notes)
    }

    /// #141: Gelieferte Uebungen (Kennung, Name) fuer die Uebungsauswahl, nach Name und Kennung sortiert.
    static func deliveredExercises(defaults: UserDefaults = .standard) -> [(id: String, name: String)] {
        let read = readState(from: defaults)
        guard !read.unreadable else { return [] }
        return read.state.exercises.map { (id: $0.claude.itemId, name: $0.name) }.sorted {
            let order = $0.name.localizedCompare($1.name)
            return order == .orderedSame ? $0.id < $1.id : order == .orderedAscending
        }
    }

    /// #149: Claudes Begruendung als Info-Text, bei leerem Text der Standardtext.
    static func infoText(why: String?, standard: String) -> String {
        guard let why, !why.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return standard }
        return why
    }

    /// #61: Fehlend oder leer -> `[]`, nicht lesbar -> nil.
    private static func loadReminders(from defaults: UserDefaults) -> [SmartReminder]? {
        guard let data = defaults.data(forKey: smartRemindersKey), !data.isEmpty else { return [] }
        return try? JSONDecoder().decode([SmartReminder].self, from: data)
    }

    /// #63-2: Fehlend oder leer -> `[]`, nicht lesbar -> nil.
    private static func readChallenges(from defaults: UserDefaults) -> [ClaudeStoredChallenge]? {
        guard let data = defaults.data(forKey: challengesKey), !data.isEmpty else { return [] }
        return try? JSONDecoder().decode([ClaudeStoredChallenge].self, from: data)
    }

    /// #63-2: Challenge-Rahmen fuer die Folgerunden; fehlend oder unlesbar -> leere Liste, ohne Schreiben.
    static func loadChallenges(from defaults: UserDefaults) -> [ClaudeStoredChallenge] {
        readChallenges(from: defaults) ?? []
    }

    /// #210: Beendet eine Challenge: entfernt nur ihren Rahmen; Tracker und Eintraege bleiben (Kalender unveraendert).
    /// #267 D5: legt den Rahmen mit dem Tag des Beendens (Ortszeit) zusaetzlich in die Liste der beendeten Plaene (nur fuer die Abschrift).
    /// Unlesbarer Speicher oder unbekannte Kennung: nichts schreiben, nichts melden.
    static func endChallenge(itemId: String, in defaults: UserDefaults = .standard,
                             center: NotificationCenter? = .default, now: Date = AppClock.now, calendar: Calendar = .current) {
        guard let challenges = readChallenges(from: defaults) else { return }
        let remaining = challenges.filter { $0.claude.itemId != itemId }
        guard remaining.count != challenges.count, let data = try? JSONEncoder().encode(remaining) else { return }
        defaults.set(data, forKey: challengesKey)
        let ended = HabitTranscript.dayText(now, calendar)
        if let plan = challenges.last(where: { $0.claude.itemId == itemId }), ended >= plan.startDate {   // nie begonnen: nichts zu berichten
            storeEnded(ClaudeEndedChallenge(challenge: plan, ended: ended), in: defaults, now: now, calendar: calendar)
        }
        center?.post(name: .claudeStoreDidChange, object: nil)
    }

    /// #380: Antwort auf die Frage zu einem ausgelassenen Tag.
    enum MissedDayAnswer { case makeUp, extend, leave }

    /// #380: Nachholen schreibt einen Eintrag ohne Notiz und merkt den Tag als nachgeholt; Verlaengern zaehlt `extendedBy` hoch;
    /// jede Antwort merkt den Tag als gefragt und meldet `claudeStoreDidChange`. Unlesbarer Speicher, unbekannte Kennung,
    /// schon gefragter Tag oder Schreibfehler: nichts merken, nichts melden, false.
    @MainActor @discardableResult
    static func answerMissedDay(itemId: String, day: Date, answer: MissedDayAnswer, writer: ChallengeEntryWriter,
                                in defaults: UserDefaults = .standard, center: NotificationCenter? = .default,
                                now: Date = AppClock.now, calendar: Calendar = .current) -> Bool {
        guard var challenges = readChallenges(from: defaults),
              let index = challenges.lastIndex(where: { $0.claude.itemId == itemId }) else { return false }
        var plan = challenges[index]
        let key = HabitTranscript.dayText(day, calendar)
        guard !(plan.askedDays ?? []).contains(key) else { return false }
        switch answer {
        case .makeUp:
            guard writer.complete(itemId: itemId, title: plan.title, symbol: plan.symbol, startDate: plan.startDate,
                                  days: plan.days, decisions: plan.decisions(calendar: calendar), day: day, note: nil,
                                  today: now, calendar: calendar) else { return false }
            plan.madeUpDays = (plan.madeUpDays ?? []) + [key]
        case .extend: plan.extendedBy = (plan.extendedBy ?? 0) + 1
        case .leave: break
        }
        plan.askedDays = (plan.askedDays ?? []) + [key]
        challenges[index] = plan
        guard let data = try? JSONEncoder().encode(challenges) else { return false }
        defaults.set(data, forKey: challengesKey)
        center?.post(name: .claudeStoreDidChange, object: nil)
        return true
    }

    /// #267 D5: Beendete Plaene; fehlend oder unlesbar -> leere Liste, ohne Schreiben.
    static func loadEndedChallenges(from defaults: UserDefaults) -> [ClaudeEndedChallenge] {
        guard let data = defaults.data(forKey: endedChallengesKey) else { return [] }
        return (try? JSONDecoder().decode([ClaudeEndedChallenge].self, from: data)) ?? []
    }

    /// Ruecknahme durch Claude entfernt auch beendete Plaene (Kennung oder Paket); true = Liste geaendert.
    private static func withdrawEnded(_ delivery: ClaudeDelivery, in defaults: UserDefaults) -> Bool {
        let withdrawals = delivery.items.compactMap { if case .withdrawal(let w) = $0 { return w } else { return nil } }
        let all = loadEndedChallenges(from: defaults)
        let kept = all.filter { e in
            !withdrawals.contains { ($0.itemId != nil && $0.itemId == e.challenge.claude.itemId) || ($0.packageId != nil && $0.packageId == e.challenge.claude.packageId) }
        }
        guard kept.count != all.count, let data = try? JSONEncoder().encode(kept) else { return false }
        defaults.set(data, forKey: endedChallengesKey)
        return true
    }

    /// Gleiche Kennung ersetzt den alten Eintrag; abgelaufene (letzter Tag + 90 Tage vor heute) fallen weg; hoechstens 20, der neue bleibt.
    private static func storeEnded(_ entry: ClaudeEndedChallenge, in defaults: UserDefaults, now: Date, calendar: Calendar) {
        let today = calendar.startOfDay(for: now)
        let kept = loadEndedChallenges(from: defaults).filter { old in
            guard old.challenge.claude.itemId != entry.challenge.claude.itemId,
                  let start = ChallengeProgress.startDay(from: old.challenge.startDate, calendar: calendar),
                  let limit = calendar.date(byAdding: .day, value: old.challenge.impulses.count - 1 + 90, to: start) else { return false }
            return limit >= today
        }
        guard let data = try? JSONEncoder().encode(Array((kept + [entry]).suffix(20))) else { return }
        defaults.set(data, forKey: endedChallengesKey)
    }

    static let trackerStoreUnavailable = ClaudeApplyResult.rejected(
        code: "TRACKER_STORE_UNAVAILABLE", reason: "Die Gewohnheiten sind gerade nicht erreichbar; bitte später neu liefern.")
    static let trackerSaveFailed = ClaudeApplyResult.rejected(
        code: "TRACKER_SAVE_FAILED", reason: "Die Gewohnheit ließ sich nicht speichern; bitte später neu liefern.")

    /// #65: Snapshots der Claude-Gewohnheiten; nil, wenn eine `tracker`-Lieferung keinen lesbaren Speicher hat.
    private static func trackerSnapshots(_ delivery: ClaudeDelivery, _ gateway: ClaudeTrackerGateway?) -> [ClaudeTrackerSnapshot]? {
        if let gateway { return try? gateway.snapshots() }
        return delivery.items.contains { if case .tracker = $0 { return true } else { return false } } ? nil : []
    }

    /// Liest, wendet an, schreibt (Gewohnheiten in SwiftData zuerst, dann Listen, `claudeState` zuletzt) und meldet danach.
    static func apply(_ delivery: ClaudeDelivery, in defaults: UserDefaults = .standard, lastSnapshotAt: Date?,
                      now: Date = Date(), center: NotificationCenter? = .default,
                      trackerGateway: ClaudeTrackerGateway? = nil) -> ClaudeApplyResult {
        let sets = loadSets(from: defaults, now: now), presets = loadPresets(from: defaults, now: now)
        if sets.state == .unreadable || presets.state == .unreadable { return unreadableResult }
        guard let reminders = loadReminders(from: defaults) else { return unreadableResult }
        guard let challenges = readChallenges(from: defaults) else { return unreadableResult }
        guard let trackers = trackerSnapshots(delivery, trackerGateway) else { return trackerStoreUnavailable }
        let old = loadState(from: defaults, now: now)
        let isNew = !old.log.contains { $0.deliveryId == delivery.deliveryId }
        let input = ClaudeApplyState(sets: sets.list, presets: presets.list, exercises: old.exercises, log: old.log,
                                   reminders: reminders, trackers: trackers, challenges: challenges,
                                   knownTrackers: (try? trackerGateway?.ownTrackerNames()) ?? [:],
                                   introText: defaults.string(forKey: introTextKey) ?? "",
                                   meditationText: loadMeditationText(from: defaults))
        let (new, result) = applyToState(delivery, input, lastSnapshotAt, now)

        let wroteLists = isNew && result == .applied
        if wroteLists, !new.trackerOps.isEmpty {
            guard let trackerGateway else { return trackerSaveFailed }
            switch trackerGateway.performReportingFailure(new.trackerOps) {
            case .answerTypeChanged(let name)?:   // #229: eigener Grund statt Speicherfehler
                return .rejected(code: "ANSWER_TYPE_CHANGED", reason: "Die Antwortart der Gewohnheit „\(name)“ lässt sich nicht ändern (answer.type); liefere sie unter einer neuen itemId neu.")
            case .saveFailed?: return trackerSaveFailed
            case nil: break
            }
        }
        if wroteLists {
            if let data = try? JSONEncoder().encode(new.sets) { defaults.set(data, forKey: setsKey) }
            if let data = try? JSONEncoder().encode(new.presets) { defaults.set(data, forKey: presetsKey) }
            if new.reminders != reminders, let data = try? JSONEncoder().encode(new.reminders) {
                defaults.set(data, forKey: smartRemindersKey)
            }
            if new.challenges != challenges, let data = try? JSONEncoder().encode(new.challenges) {
                defaults.set(data, forKey: challengesKey)
            }
        }
        let textChanged = isNew && [.applied, .noEffect].contains(result)
            && (new.introText != input.introText || new.meditationText != input.meditationText)
        if textChanged { storeMeditationText(new, in: defaults) }   // #396: auch die stille Ruecknahme loest die Herkunft
        let newStored = ClaudeStoredState(exercises: new.exercises, log: new.log)
        if newStored != old, let data = try? JSONEncoder().encode(newStored) { defaults.set(data, forKey: stateKey) }
        let droppedEnded = isNew && [.applied, .noEffect].contains(result) && withdrawEnded(delivery, in: defaults)   // #267 D5
        if wroteLists || droppedEnded { center?.post(name: .claudeStoreDidChange, object: nil) }
        return result
    }
}
