//
//  TranscriptBuilder.swift
//  Meditationstimer iOS
//
//  #57 Schnitt 3: Abschrift Fassung 1 fuer Claude (rein, ohne Versand, ohne Seiteneffekt).
//  Spec: DOCS/specs/features/feature-57-s3-abschrift.md (Regeln R1 bis R14)
//  #59: Fassung 2 mit Verlauf und Serien, DOCS/specs/features/feature-59-abschrift-v2.md (R15 bis R23)
//

import Foundation

/// Was das iPhone zeigt; `unreadable`, wenn ein gespeicherter Wert nicht lesbar war (R14).
struct TranscriptInput {
    var sets: [WorkoutSet] = []
    var presets: [AtemView.Preset] = []
    var claudeExercises: [ClaudeStoredExercise] = []
    var log: [ClaudeApplyLogEntry] = []
    var diary: [SessionDiaryEntry] = []
    var streaks = TranscriptStreaks(meditation: .init(current: 0, longest: 0), workout: .init(current: 0, longest: 0))
    var reminders: [SmartReminder]?   // #262: nil, wenn die Liste nicht lesbar war; blockiert die Abschrift nicht
    var unreadable = false
    var meditationText: [String: String]?   // #396: Satz im Meditations-Tab, nil = kein Satz
}

/// R20: Serien Meditation und Workout, aus dem Tagebuch der letzten 90 Tage gerechnet (#337).
struct TranscriptStreaks: Equatable {
    var meditation: TranscriptStreak
    var workout: TranscriptStreak
}

struct TranscriptStreak: Equatable {
    var current: Int
    var longest: Int
}

enum TranscriptBuilder {
    private typealias Item = [String: Any]

    private static let claudeIdPattern = "^claude\\.[a-z0-9][a-z0-9-]{1,62}\\z"
    private static let anyIdPattern = "^(builtin|own|claude)\\.[a-z0-9][a-z0-9-]{1,62}\\z"
    private static let deliveryPattern = "^[A-Za-z0-9][A-Za-z0-9-]{7,63}\\z"

    // MARK: - Lesen (R14)

    static func readCurrent(defaults: UserDefaults, now: Date = AppClock.now, calendar: Calendar = .current) -> TranscriptInput {
        let sets = readList(ClaudeStore.setsKey, defaults, missing: defaultWorkoutSets) {
            WorkoutSet.migratingPresets($0, presets: defaultWorkoutSets)
        }
        let presets = readList(ClaudeStore.presetsKey, defaults, missing: MeditationTab.defaultPresets) {
            MeditationTab.migratingPresets($0)
        }
        let state = ClaudeStore.readState(from: defaults)
        let diary = HabitSourceLoader.diaryEntries(defaults) ?? []   // R22: unlesbar ergibt 0/0 und blockiert nicht
        let seconds = HabitSourceLoader.diarySeconds(diary, today: now, calendar: calendar)
        let streaks = TranscriptStreaks(meditation: streak(seconds.mapValues(\.meditation), today: now, calendar: calendar),
                                        workout: streak(seconds.mapValues(\.workout), today: now, calendar: calendar))
        return TranscriptInput(sets: sets.list, presets: presets.list, claudeExercises: state.state.exercises,
                               log: state.state.log, diary: diary, streaks: streaks,
                               reminders: readReminders(defaults), unreadable: sets.unreadable || presets.unreadable || state.unreadable,
                               meditationText: meditationText(defaults))
    }

    /// #396: `text` = aktueller Satz; `itemId` nur, solange er unveraendert von Claude stammt.
    static func meditationText(_ defaults: UserDefaults) -> [String: String]? {
        guard let raw = IntroText.normalized(defaults.string(forKey: ClaudeStore.introTextKey) ?? ""),
              let text = sentence(raw) else { return nil }
        var item = ["text": text]
        if let stored = ClaudeStore.loadMeditationText(from: defaults), stored.text == raw { item["itemId"] = stored.itemId }
        return item
    }

    /// #262: fehlend oder leer ergibt `[]` (wie `SmartReminderEngine`), unlesbar nil.
    private static func readReminders(_ defaults: UserDefaults) -> [SmartReminder]? {
        guard let data = defaults.data(forKey: ClaudeStore.smartRemindersKey), !data.isEmpty else { return [] }
        return try? JSONDecoder().decode([SmartReminder].self, from: data)
    }

    /// #337: Serie nach der Regel der App (ab 2 Minuten, Joker), Minuten ungerundet.
    private static func streak(_ seconds: [Date: Int], today: Date, calendar: Calendar) -> TranscriptStreak {
        let result = StreakManager.calculateStreakAndRewards(dailyMinutes: seconds.mapValues { Double($0) / 60 }, minMinutes: 2,
                                                             calendar: calendar, today: today)
        return TranscriptStreak(current: result.streak, longest: result.longest)
    }

    private static func readList<T: Decodable>(_ key: String, _ defaults: UserDefaults, missing: [T],
                                               migrate: ([T]) -> [T]) -> (list: [T], unreadable: Bool) {
        guard let data = defaults.data(forKey: key) else { return (missing, false) }
        guard let stored = try? JSONDecoder().decode([T].self, from: data) else { return ([], true) }
        return (migrate(stored), false)
    }

    // MARK: - Bauen (R1)

    static func build(sets: [WorkoutSet], presets: [AtemView.Preset], claudeExercises: [ClaudeStoredExercise],
                      log: [ClaudeApplyLogEntry], diary: [SessionDiaryEntry], streaks: TranscriptStreaks,
                      trackers: [Tracker]? = nil, challenges: [ClaudeStoredChallenge]? = nil, ended: [ClaudeEndedChallenge] = [],
                      minutes: HabitSourceLoader.Minutes? = nil, withoutHabits: Bool = false, reminders: [SmartReminder]? = nil,
                      meditationText: [String: String]? = nil, calendar: Calendar = .current, now: Date) -> Data {
        let catalog = ExerciseDatabase.catalog.map {
            ["id": $0.id, "name": $0.name, "category": "\($0.category)", "origin": "builtin"] as Item
        }
        let claude = claudeExercises
            .sorted { ($0.claude.deliveredAt, $0.claude.itemId) < ($1.claude.deliveredAt, $1.claude.itemId) }
            .compactMap(claudeExercise)
        let programs = Array(unique(sets.compactMap(program)).prefix(200))
        let breaths = Array(unique(presets.compactMap(breath)).prefix(200))
        var root: Item = [
            "version": 2,
            "generatedAt": iso(now),
            "exercises": Array(unique(catalog + claude).prefix(500)),
            "programs": programs,
            "breaths": breaths,
            "deliveries": deliveries(log),
            "history": ["sessions": sessions(diary, programs: ids(programs), breaths: ids(breaths), now: now),
                        "streaks": ["meditation": streak(streaks.meditation), "workout": streak(streaks.workout)]],
        ]
        // #262: Erinnerungen haengen nicht an den Gewohnheiten; diese sagen nur, wie die Karte heisst, an die erinnert wird.
        let known = ReminderTranscript.Known(programs: ids(programs), breaths: ids(breaths), trackers: trackers ?? [])
        root["meditationText"] = meditationText   // #396
        root["reminders"] = reminders.map { ReminderTranscript.items($0, known: known, calendar: calendar) }
        guard let trackers else { return encodeLast(root) }   // #267: ohne Zugang zu den Gewohnheiten fehlt der Schluessel
        let plans = HabitTranscript.reportable(challenges ?? [], now: now, calendar: calendar)
        let listed = HabitTranscript.challenges(plans, ended: ended, trackers: trackers, minutes: minutes, now: now, calendar: calendar)
        func items(_ window: Int) -> [Item] {
            HabitTranscript.items(trackers, plans: plans, minutes: minutes, now: now, calendar: calendar, window: window)
        }
        // AC-12: Das Tagefenster der Gewohnheiten schrumpft, dann fehlen die Plaene (Fenster wieder ab 90); die Sitzungen bleiben immer.
        let attempts = (listed.isEmpty ? [[]] : [listed, []]).flatMap { sent in [90, 30, 7, 0].map { (sent: sent, window: $0) } }
        for (sent, window) in attempts where !withoutHabits {
            let first = calendar.date(byAdding: .day, value: 1 - window, to: now).map { HabitTranscript.dayText($0, calendar) }
            root["trackers"] = items(window)
            root["challenges"] = sent.isEmpty ? nil : sent
            root["shortened"] = shortened(from: [30, 7].contains(window) ? first : nil, window == 0 ? "trackerDays" : nil,
                                          sent.count < listed.count ? "challenges" : nil)
            let data = encode(root)
            if data.count < maxBytes { return data }
        }
        root["trackers"] = nil   // passt es auch ohne Tage nicht, gehen Meditation und Workout allein hinaus
        root["challenges"] = nil
        root["shortened"] = shortened(items(0).isEmpty ? nil : "trackers", listed.isEmpty ? nil : "challenges")
        return encodeLast(root)
    }

    /// Letzte Stufe (#262): Ist es auch ohne Gewohnheiten und Plaene zu gross, entfallen die Erinnerungen.
    private static func encodeLast(_ root: Item) -> Data {
        let data = encode(root)
        return data.count < maxBytes ? data : encode(root.filter { $0.key != "reminders" })
    }

    /// #267 AC-19: Vermerk, der genau das Fehlende nennt; nil = ungekuerzt.
    private static func shortened(from: String? = nil, _ omitted: String?...) -> Item? {
        let names = omitted.compactMap { $0 }
        let note = compact(["trackersFrom": from, "omitted": names.isEmpty ? nil : names])
        return note.isEmpty ? nil : note
    }

    /// Grenze des Dienstes fuer eine Abschrift (256 KiB).
    private static let maxBytes = 262_144

    private static func encode(_ root: Item) -> Data {
        let options: JSONSerialization.WritingOptions = [.sortedKeys, .prettyPrinted, .withoutEscapingSlashes]
        let json = (try? JSONSerialization.data(withJSONObject: root, options: options)) ?? Data()
        return json + Data("\n".utf8)
    }

    // MARK: - Bausteine (R3 bis R7, R10)

    private static func claudeExercise(_ e: ClaudeStoredExercise) -> Item? {
        guard let name = clean(e.name, 40), let category = mapCategory(e.category),
              let effect = clean(e.effect, 600, lines: true), let how = clean(e.instructions, 1500, lines: true),
              var item = meta(e.id, e.claude, adapted: false) else { return nil }
        item.merge(compact(["name": name, "nameEn": clean(e.nameEn, 40), "category": "\(category)", "effect": effect,
                            "instructions": how, "notes": clean(e.notes, 600, lines: true)])) { $1 }
        return item
    }

    private static func program(_ s: WorkoutSet) -> Item? {
        let steps = Array(s.phases.compactMap(step).prefix(40))
        guard let name = clean(s.name, 40), validSymbol(s.emoji), !steps.isEmpty,
              var item = meta(s.id, s.claude, adapted: s.modifiedAt != nil) else { return nil }
        item.merge(compact(["name": name, "symbol": s.emoji, "description": clean(s.description, 500, lines: true),
                            "rounds": clamp(s.repetitions, 1, 99), "steps": steps])) { $1 }
        return item
    }

    private static func step(_ p: WorkoutPhase) -> Item? {
        guard let id = p.exerciseId?.lowercased(), matches(id, anyIdPattern) else { return nil }
        return compact(["exerciseId": id, "workSeconds": clamp(p.workDuration, 1, 600),
                        "restSeconds": clamp(p.restDuration, 0, 600), "hint": clean(p.hint, 80)])
    }

    private static func breath(_ p: AtemView.Preset) -> Item? {
        guard let name = clean(p.name, 40), validSymbol(p.emoji),
              var item = meta(p.id, p.claude, adapted: p.modifiedAt != nil) else { return nil }
        item.merge(compact(["name": name, "symbol": p.emoji, "description": clean(p.description, 500, lines: true),
                            "inhaleSeconds": clamp(p.inhale, 1, 60), "holdInSeconds": clamp(p.holdIn, 0, 60),
                            "exhaleSeconds": clamp(p.exhale, 1, 60), "holdOutSeconds": clamp(p.holdOut, 0, 60),
                            "rounds": clamp(p.repetitions, 1, 99)])) { $1 }
        return item
    }

    /// R6: Kennung und Herkunftsfelder; nil, wenn die Claude-Kennung ungueltig ist.
    static func meta(_ id: UUID, _ c: ClaudeOrigin?, adapted: Bool) -> [String: Any]? {
        guard let c else { return ["id": "own." + id.uuidString.lowercased(), "origin": "own"] }
        guard matches(c.itemId, claudeIdPattern) else { return nil }
        let package = c.packageId.flatMap { matches($0, claudeIdPattern) ? $0 : nil }
        return compact(["id": c.itemId, "origin": "claude", "revision": clamp(c.revision, 1, 1_000_000),
                        "state": adapted ? "adapted" : "active", "packageId": package,
                        "packageName": clean(c.packageName, 40), "why": clean(c.why, 300),
                        "deliveredAt": iso(c.deliveredAt)])
    }

    // MARK: - Lieferergebnisse (R13)

    private static func deliveries(_ log: [ClaudeApplyLogEntry]) -> [Item] {
        var seen = Set<String>()
        let valid = log.filter { matches($0.deliveryId, deliveryPattern) && seen.insert($0.deliveryId).inserted }
        return valid.suffix(50).map { entry in
            var outcome = "accepted"
            if case .rejected = entry.result { outcome = "rejected" }
            return ["deliveryId": entry.deliveryId, "outcome": outcome]
        }
    }

    // MARK: - Verlauf und Serien (R16 bis R20)

    private static let kindRank: [SessionDiaryEntry.Kind: Int] = [.meditation: 0, .workout: 1, .breath: 2]

    /// R16 Zeitfenster auf ganzen Sekunden, R18 Referenz auf ausgegebene Bausteine, R19 aufsteigend, die neuesten 1000.
    private static func sessions(_ diary: [SessionDiaryEntry], programs: Set<String>, breaths: Set<String>,
                                 now: Date) -> [Item] {
        let upper = now.timeIntervalSince1970.rounded(.down), lower = upper - 90 * 86_400
        let kept = diary.filter { e in
            let s = e.startedAt.timeIntervalSince1970.rounded(.down)
            guard s >= lower, s <= upper else { return false }
            switch e.kind {
            case .meditation: return true
            case .workout: return e.programId.map(programs.contains) ?? false
            case .breath: return e.programId.map(breaths.contains) ?? false
            }
        }
        let sorted = kept.sorted { ($0.startedAt, kindRank[$0.kind] ?? 0) < ($1.startedAt, kindRank[$1.kind] ?? 0) }
        return sorted.suffix(1000).map(session)
    }

    /// R17: nur erlaubte Felder je Art; Rueckmeldung nur bei Workout mit Bewertung.
    private static func session(_ e: SessionDiaryEntry) -> Item {
        var item: Item = ["startedAt": iso(e.startedAt), "kind": e.kind.rawValue,
                          "durationSeconds": clamp(e.durationSeconds, 0, 86_400), "completed": e.completed]
        if e.kind != .meditation { item["programId"] = e.programId }
        if e.kind == .workout, let rating = e.rating {
            item["feedback"] = compact(["rating": rating.rawValue, "note": clean(e.note, 200)])
        }
        // #191: Thema der Meditation (Notiz ohne Bewertung; Notiz mit Bewertung ist Altlast und bleibt draussen)
        if e.kind == .meditation, e.rating == nil {
            if let intention = intention(e) { item["intention"] = intention } else { item["topic"] = clean(e.note, 200) }
        }
        return item
    }

    /// #395: Satz (einzeilig, hoechstens 300 Zeichen) mit Antwort und Notiz; nil ohne Satz.
    private static func intention(_ e: SessionDiaryEntry) -> Item? {
        guard let text = sentence(e.intention) else { return nil }
        return compact(["text": text, "carried": e.carried?.rawValue, "note": clean(e.note, 200)])
    }

    /// #395/#396: Satz der offenen Meditation in der Abschrift, gleich fuer `meditationText` und `intention`:
    /// einzeilig, ohne Steuer- und Richtungszeichen, hoechstens 300 Zeichen; nil, wenn nichts bleibt.
    static func sentence(_ raw: String?) -> String? {
        clean(raw.map { String($0.map { $0.isNewline ? " " : $0 }) }, IntroText.maxLength)
    }

    /// R20: geklemmt auf 0 bis 10000, `current` hoechstens `longest`.
    private static func streak(_ s: TranscriptStreak) -> Item {
        let current = clamp(s.current, 0, 10_000)
        let longest = clamp(max(s.longest, s.current), 0, 10_000)
        return ["current": current, "longest": max(longest, current)]
    }

    private static func ids(_ items: [Item]) -> Set<String> { Set(items.compactMap { $0["id"] as? String }) }

    // MARK: - Hilfen (R2, R8, R9, R11), auch fuer `HabitTranscript` (#267)

    static func compact(_ d: [String: Any?]) -> [String: Any] { d.compactMapValues { $0 } }

    static func clamp(_ v: Int, _ lo: Int, _ hi: Int) -> Int { min(max(v, lo), hi) }

    private static func matches(_ s: String, _ pattern: String) -> Bool { s.range(of: pattern, options: .regularExpression) != nil }
    static func validId(_ s: String) -> String? { matches(s.lowercased(), anyIdPattern) ? s.lowercased() : nil }

    static func unique(_ items: [[String: Any]]) -> [[String: Any]] {
        var seen = Set<String>()
        return items.filter { seen.insert($0["id"] as? String ?? "").inserted }
    }

    /// Ganze Sekunden (abgerundet), UTC, `Z`, unabhaengig von Zeitzone und Sprache.
    static func iso(_ date: Date) -> String {
        Date.ISO8601FormatStyle().format(Date(timeIntervalSince1970: date.timeIntervalSince1970.rounded(.down)))
    }

    private static func forbidden(_ v: UInt32, lines: Bool) -> Bool {
        (v < 0x20 && !(lines && v == 0x0A)) || (0x7F...0x9F).contains(v) || v == 0x2028 || v == 0x2029
            || (0x202A...0x202E).contains(v) || (0x2066...0x2069).contains(v)
    }

    /// Erst bereinigen, dann auf `max` Unicode-Skalare kuerzen; nur Leerraum gilt als leer (nil).
    static func clean(_ text: String?, _ max: Int, lines: Bool = false) -> String? {
        guard let text else { return nil }
        let kept = text.unicodeScalars.filter { !forbidden($0.value, lines: lines) }.prefix(max)
        guard kept.contains(where: { $0 != " " && $0 != "\u{A0}" && $0 != "\n" }) else { return nil }
        var view = String.UnicodeScalarView()
        view.append(contentsOf: kept)
        return String(view)
    }

    /// R10: Symbol unveraendert pruefen (1 bis 16 Skalare, keine verbotenen Zeichen, kein Leerraum, kein ASCII-Buchstabe oder -Ziffer).
    static func validSymbol(_ s: String) -> Bool {
        let scalars = s.unicodeScalars
        return (1...16).contains(scalars.count) && !scalars.contains {
            forbidden($0.value, lines: false) || $0 == " " || $0.value == 0xA0
                || ($0.isASCII && (Character($0).isLetter || Character($0).isNumber))
        }
    }
}
