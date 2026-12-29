//
//  ClaudeDelivery.swift
//  Meditationstimer
//
//  Lese-Modell fuer Lieferungen von Claude (Format hhhaven.delivery/1), #51 Schnitt 1.
//  Reines Lesen: kein Mapping auf App-Typen, keine Speicherung. Nur Foundation.
//

import Foundation

struct ClaudePackage: Equatable { let packageId: String; let name: String }

struct ClaudeExercise: Equatable {
    let itemId: String; let revision: Int; let name: String; let nameEn: String?
    let category: String; let effect: String; let instructions: String; let notes: String?
}

/// #193: genau eines von `workSeconds` (Zeit) oder `reps` (Wiederholungen); `bothSides` optional.
struct ClaudeProgramStep: Equatable {
    let exerciseId: String; let workSeconds: Int?; let restSeconds: Int; let hint: String?
    var reps: Int? = nil; var bothSides: Bool? = nil
}

/// #193: Teil eines Programms mit eigener Rundenzahl.
struct ClaudeProgramPart: Equatable { let name: String; let rounds: Int; let steps: [ClaudeProgramStep] }

/// Entweder `rounds` mit `steps` (ohne Teile) oder `parts` (dann `rounds` nil, `steps` leer).
struct ClaudeProgram: Equatable {
    let itemId: String; let revision: Int; let name: String; let symbol: String
    let description: String?; let rounds: Int?; let steps: [ClaudeProgramStep]
    var parts: [ClaudeProgramPart]? = nil
}

/// #180: Abschnitt einer Atemfolge; `untilTap` = Halten bis Tippen (Zeiten 0, eine Runde).
struct ClaudeBreathSection: Equatable {
    let inhaleSeconds: Int; let holdInSeconds: Int; let exhaleSeconds: Int; let holdOutSeconds: Int
    let rounds: Int; var untilTap = false
    /// #211: Stille (`type: silence`) mit Dauer, Glocke am Anfang, Intervallglocke; Titel bei Atem und Stille.
    var silenceSeconds: Int? = nil; var bellAtStart = false; var bellEveryMinutes: Int? = nil; var title: String? = nil
    /// #212: Satz je Abschnitt (1 bis 300 Zeichen, Atem und Stille) und leise Glocke (`bell.soft`, nur Stille).
    var text: String? = nil; var bellSoft = false
}

/// Flach: vier Zeiten und `rounds`. #180: mit `sections` sind die Zeiten nil und `rounds` die Runden der Folge (nil = 1).
struct ClaudeBreath: Equatable {
    let itemId: String; let revision: Int; let name: String; let symbol: String
    let description: String?
    let inhaleSeconds: Int?; let holdInSeconds: Int?; let exhaleSeconds: Int?; let holdOutSeconds: Int?
    let rounds: Int?
    var sections: [ClaudeBreathSection]? = nil
    var display: String? = nil
    /// #211: Schlussgong; nil = ja.
    var endGong: Bool? = nil
}

/// Lesemodell einer Erinnerung (#61); `weekdays` sind geprueft (`monday`...`sunday`), Abbildung auf App-Typen in ClaudeApply.
struct ClaudeReminder: Equatable {
    struct Target: Equatable { let type: String; let targetId: String? }
    let itemId: String; let revision: Int; let title: String; let message: String
    /// #342: ohne `target` (Fassung 3) ungekoppelt; `lookbackHours` gilt dann nicht und ist nil.
    let lookbackHours: Int?; let hour: Int; let minute: Int; let weekdays: [String]; let target: Target?
}

/// Lesemodell einer Gewohnheit (#65); Typ und Modus gepaart geprueft, Abbildung auf `Tracker` im Gateway.
struct ClaudeTracker: Codable, Equatable {
    struct Level: Codable, Equatable { let name: String; let icon: String; let effect: StreakEffect }
    struct Joker: Codable, Equatable { let earnEveryDays: Int; let maxOnHand: Int }
    let itemId: String; let revision: Int; let name: String; let symbol: String
    let type: TrackerType; let mode: TrackingMode; let dailyGoal: Int?
    let levels: [Level]?; let joker: Joker?; let dayStartHour: Int?
    var card: ClaudeCard? = nil   // #173: mit Antwort bestimmt sie Modus und Stufen (die App erzeugt sie)
}

/// Lesemodell einer einstufigen Impuls-Challenge (#63-2); `startDate` bleibt der Kalendertag-Text `JJJJ-MM-TT`.
struct ClaudeChallenge: Equatable {
    struct Impulse: Codable, Equatable {
        enum Moment: String, Codable { case day, evening }
        /// #170: Art des Tages; #213: `goal` = Ziel-Tag (füllt sich aus der Quelle). Unbekannte gespeicherte Werte gelten als Impuls.
        enum Kind: String, Codable { case impulse, question, goal }
        /// #213: Ziel eines Tages: Minuten Meditation/Workout oder Tag gelungen beim Tracker (Name beim Annehmen abgelegt).
        struct Goal: Codable, Hashable {
            enum Source: String, Codable { case meditation, workout, tracker }
            var source: Source; var minutes: Int? = nil; var trackerId: String? = nil; var trackerName: String? = nil
        }
        let text: String; let moment: Moment; let question: String?; let kind: Kind
        var goal: Goal? = nil

        init(text: String, moment: Moment, question: String?, kind: Kind = .impulse, goal: Goal? = nil) {
            self.text = text; self.moment = moment; self.question = question; self.kind = kind; self.goal = goal
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            text = try c.decode(String.self, forKey: .text)
            moment = try c.decode(Moment.self, forKey: .moment)
            question = try c.decodeIfPresent(String.self, forKey: .question)
            kind = (try? c.decodeIfPresent(Kind.self, forKey: .kind)) ?? .impulse
            goal = try? c.decodeIfPresent(Goal.self, forKey: .goal)
        }
    }
    let itemId: String; let revision: Int; let title: String; let symbol: String; let description: String?
    let startDate: String; let days: Int; let impulses: [Impulse]
    /// #175: Dauer je Stufe bei mindestens zwei Stufen (`days` = Summe, `impulses` aneinandergehaengt); sonst nil.
    var stageDays: [Int]? = nil
}

struct ClaudeWithdrawal: Equatable { let itemId: String?; let packageId: String? }

/// #396: Satz fuer die freie Meditation (getrimmt, 1 bis 300 Zeichen).
struct ClaudeMeditationText: Equatable { let itemId: String; let revision: Int; let text: String }

enum ClaudeItem: Equatable {
    case exercise(ClaudeExercise)
    case program(ClaudeProgram)
    case breath(ClaudeBreath)
    case withdrawal(ClaudeWithdrawal)
    case reminder(ClaudeReminder)
    case tracker(ClaudeTracker)
    case challenge(ClaudeChallenge)
    case meditationText(ClaudeMeditationText)   // #396
    case unsupported(kind: String)
}

struct ClaudeDeliveryError: Error, Equatable {
    let code: String
    let reason: String
}

struct ClaudeDelivery: Equatable {
    let format: String
    let deliveryId: String
    let source: String
    let createdAt: Date
    let why: String
    let package: ClaudePackage?
    let items: [ClaudeItem]

    /// Liest Rohdaten. Ist alles lesbar und kommt challenge vor, lehnt die ganze Lieferung ab.
    static func read(_ data: Data) throws(ClaudeDeliveryError) -> ClaudeDelivery {
        guard let any = try? JSONSerialization.jsonObject(with: data), let root = any as? [String: Any] else {
            throw cannotRead("Die Datei ist kein lesbares JSON.")
        }
        var items: [ClaudeItem] = []
        for entry in try Field.array(root, "items") {
            items.append(try readItem(try Field.object(entry, "items")))
        }
        var package: ClaudePackage?
        if let rawPackage = root["package"] {
            let p = try Field.object(rawPackage, "package")
            package = ClaudePackage(packageId: try Field.string(p, "packageId"), name: try Field.string(p, "name"))
        }
        let delivery = ClaudeDelivery(
            format: try Field.string(root, "format"),
            deliveryId: try Field.string(root, "deliveryId"),
            source: try Field.string(root, "source"),
            createdAt: try readDate(try Field.string(root, "createdAt")),
            why: try Field.string(root, "why"),
            package: package, items: items)
        let texts = items.filter { if case .meditationText = $0 { return true } else { return false } }
        if texts.count > 1 { throw cannotRead("Höchstens ein Satz für die Meditation je Lieferung.") }
        for case .unsupported(let kind) in items {
            throw ClaudeDeliveryError(code: "KIND_NOT_SUPPORTED", reason: kind == "challenge"
                                      ? "Stufenpläne und Ziele kann die App noch nicht annehmen."
                                      : "Die Art \"\(kind)\" kann die App noch nicht annehmen.")
        }
        return delivery
    }

    fileprivate static func cannotRead(_ reason: String) -> ClaudeDeliveryError {
        ClaudeDeliveryError(code: "APP_CANNOT_READ", reason: reason)
    }

    private static func readDate(_ text: String) throws(ClaudeDeliveryError) -> Date {
        let formatter = ISO8601DateFormatter()
        for options: ISO8601DateFormatter.Options in [[.withInternetDateTime, .withFractionalSeconds], [.withInternetDateTime]] {
            formatter.formatOptions = options
            if let date = formatter.date(from: text) { return date }
        }
        throw cannotRead("Das Erstellungsdatum ist nicht lesbar.")
    }

    private static func readItem(_ r: [String: Any]) throws(ClaudeDeliveryError) -> ClaudeItem {
        let kind = try Field.string(r, "kind")
        switch kind {
        case "exercise":
            return .exercise(ClaudeExercise(
                itemId: try Field.string(r, "itemId"), revision: try Field.int(r, "revision"),
                name: try Field.string(r, "name"), nameEn: r["nameEn"] as? String,
                category: try Field.string(r, "category"), effect: try Field.string(r, "effect"),
                instructions: try Field.string(r, "instructions"), notes: r["notes"] as? String))
        case "program":
            return .program(try readProgram(r))
        case "breath":
            return .breath(try readBreath(r))
        case "withdrawal":
            return .withdrawal(ClaudeWithdrawal(itemId: r["itemId"] as? String, packageId: r["packageId"] as? String))
        case "reminder":
            return .reminder(try readReminder(r))
        case "challenge":
            return try readChallenge(r)
        case "tracker":
            return .tracker(try readTracker(r))
        case "meditationText":
            let text = try Field.string(r, "text").trimmingCharacters(in: .whitespacesAndNewlines)
            guard (1...IntroText.maxLength).contains(text.count) else {
                throw cannotRead("Der Satz für die Meditation hat 1 bis \(IntroText.maxLength) Zeichen.")
            }
            return .meditationText(ClaudeMeditationText(itemId: try Field.string(r, "itemId"),
                                                        revision: try Field.int(r, "revision"), text: text))
        default:
            throw cannotRead("Unbekannte Art \"\(kind)\" in der Lieferung.")
        }
    }

    /// #193: `parts` oder `rounds` mit `steps`, nie beides; jeder Schritt endet nach Zeit oder nach Wiederholungen.
    private static func readProgram(_ r: [String: Any]) throws(ClaudeDeliveryError) -> ClaudeProgram {
        let hasParts = r["parts"] != nil, hasFlat = r["rounds"] != nil || r["steps"] != nil
        guard hasParts != hasFlat else { throw cannotRead("Das Programm braucht entweder \"parts\" oder \"rounds\" mit \"steps\".") }
        var parts: [ClaudeProgramPart]?
        if hasParts {
            var list: [ClaudeProgramPart] = []
            for entry in try Field.array(r, "parts") {
                let o = try Field.object(entry, "parts")
                let name = try Field.string(o, "name"), rounds = try Field.int(o, "rounds")
                guard (1...40).contains(name.count), (1...99).contains(rounds) else { throw cannotRead("Ein Teil des Programms hat keinen gültigen Namen oder keine gültige Rundenzahl.") }
                list.append(ClaudeProgramPart(name: name, rounds: rounds, steps: try readSteps(o)))
            }
            guard (1...8).contains(list.count) else { throw cannotRead("Das Programm braucht 1 bis 8 Teile.") }
            parts = list
            try checkTotals(list.map { ($0.rounds, $0.steps) })
        }
        let flatRounds = hasParts ? nil : try Field.int(r, "rounds")
        let flatSteps = hasParts ? [] : try readSteps(r)
        if let flatRounds { try checkTotals([(flatRounds, flatSteps)]) }
        return ClaudeProgram(
            itemId: try Field.string(r, "itemId"), revision: try Field.int(r, "revision"),
            name: try Field.string(r, "name"), symbol: try Field.string(r, "symbol"),
            description: r["description"] as? String, rounds: flatRounds,
            steps: flatSteps, parts: parts)
    }

    private static func readSteps(_ r: [String: Any]) throws(ClaudeDeliveryError) -> [ClaudeProgramStep] {
        var steps: [ClaudeProgramStep] = []
        for entry in try Field.array(r, "steps") {
            let o = try Field.object(entry, "steps")
            let work = o["workSeconds"] == nil ? nil : try Field.int(o, "workSeconds")
            let reps = o["reps"] == nil ? nil : try Field.int(o, "reps")
            guard (work == nil) != (reps == nil), reps.map({ WorkoutPhase.repsRange.contains($0) }) ?? true else {
                throw cannotRead("Ein Schritt braucht genau eines von \"workSeconds\" oder \"reps\" (1 bis 99).")
            }
            guard o["bothSides"] == nil || o["bothSides"] is Bool else { throw cannotRead("\"bothSides\" ist kein Wahrheitswert.") }
            let rest = try Field.int(o, "restSeconds")
            guard work.map({ (1...600).contains($0) }) ?? true, (0...600).contains(rest) else {
                throw cannotRead("Ein Schritt hat \"workSeconds\" von 1 bis 600 und \"restSeconds\" von 0 bis 600.")
            }
            guard (o["hint"] as? String).map({ $0.count <= 80 }) ?? true else { throw cannotRead("Ein Hinweis hat höchstens 80 Zeichen.") }
            steps.append(ClaudeProgramStep(
                exerciseId: try Field.string(o, "exerciseId"), workSeconds: work,
                restSeconds: rest, hint: o["hint"] as? String,
                reps: reps, bothSides: o["bothSides"] as? Bool))
        }
        guard (1...40).contains(steps.count) else { throw cannotRead("Ein Programm oder Teil hat 1 bis 40 Schritte.") }
        return steps
    }

    /// Grenzen über das ganze Programm: ausgerollt höchstens 120 Schritte, Gesamtzeit höchstens 14 400 s (lieferformat.md).
    private static func checkTotals(_ groups: [(rounds: Int, steps: [ClaudeProgramStep])]) throws(ClaudeDeliveryError) {
        let count = groups.reduce(0) { $0 + $1.rounds * $1.steps.count }
        let seconds = groups.reduce(0) { sum, g in
            sum + g.rounds * g.steps.reduce(0) { acc, s in
                let work = s.workSeconds ?? 0
                return acc + (s.bothSides == true ? 2 * work + 5 : work) + s.restSeconds
            }
        }
        guard count <= 120, seconds <= 14_400 else { throw cannotRead("Das Programm hat ausgerollt höchstens 120 Schritte und höchstens 14 400 Sekunden.") }
    }

    private static let breathTimes = ["inhaleSeconds", "holdInSeconds", "exhaleSeconds", "holdOutSeconds"]

    /// #180: entweder flach (vier Zeiten und `rounds`) oder `sections`, nie beides; `display` nur "circle".
    private static func readBreath(_ r: [String: Any]) throws(ClaudeDeliveryError) -> ClaudeBreath {
        guard r["display"] == nil || r["display"] as? String == "circle" else { throw cannotRead("\"display\" darf nur \"circle\" sein.") }
        guard r["endGong"] == nil || r["endGong"] is Bool else { throw cannotRead("\"endGong\" ist kein Wahrheitswert.") }
        var sections: [ClaudeBreathSection]?
        if r["sections"] != nil {
            guard !breathTimes.contains(where: { r[$0] != nil }) else {
                throw cannotRead("\"sections\" und die flachen Atemzeiten gelten nicht zusammen.")
            }
            sections = try readBreathSections(r)
        }
        let flat = sections == nil
        func time(_ key: String) throws(ClaudeDeliveryError) -> Int? { flat ? try Field.int(r, key) : nil }
        return ClaudeBreath(
            itemId: try Field.string(r, "itemId"), revision: try Field.int(r, "revision"),
            name: try Field.string(r, "name"), symbol: try Field.string(r, "symbol"),
            description: r["description"] as? String,
            inhaleSeconds: try time("inhaleSeconds"), holdInSeconds: try time("holdInSeconds"),
            exhaleSeconds: try time("exhaleSeconds"), holdOutSeconds: try time("holdOutSeconds"),
            rounds: flat || r["rounds"] != nil ? try Field.int(r, "rounds") : nil,
            sections: sections, display: r["display"] as? String, endGong: r["endGong"] as? Bool)
    }

    /// #180/#212: 1 bis 30 Abschnitte, Folgerunden 1 bis 10, ausgerollt höchstens 30, höchstens 3600 s.
    /// #211: mindestens ein Abschnitt mit Atem oder Stille; Stille zählt `seconds`.
    private static func readBreathSections(_ r: [String: Any]) throws(ClaudeDeliveryError) -> [ClaudeBreathSection] {
        let rounds = r["rounds"] == nil ? 1 : try Field.int(r, "rounds")
        var list: [ClaudeBreathSection] = []
        for entry in try Field.array(r, "sections") {
            list.append(try readBreathSection(try Field.object(entry, "sections")))
        }
        let seconds = list.reduce(0) {
            $0 + ($1.silenceSeconds ?? ($1.inhaleSeconds + $1.holdInSeconds + $1.exhaleSeconds + $1.holdOutSeconds) * $1.rounds)
        }
        guard (1...30).contains(list.count), (1...10).contains(rounds), rounds * list.count <= 30,
              list.contains(where: { !$0.untilTap }), rounds * seconds <= 3600 else {
            throw cannotRead("Die Folge braucht 1 bis 30 Abschnitte mit mindestens einem Abschnitt mit Atem oder Stille, 1 bis 10 Runden, ausgerollt höchstens 30 Abschnitte und höchstens 3600 s.")
        }
        return list
    }

    /// Ein Abschnitt: Halten bis Tippen, Stille (#211) oder Atem (`type` fehlt oder `breath`); `title` 1 bis 40 Zeichen.
    private static func readBreathSection(_ o: [String: Any]) throws(ClaudeDeliveryError) -> ClaudeBreathSection {
        if o["untilTap"] != nil {
            guard o.count == 1, o["untilTap"] as? Bool == true else { throw cannotRead("Ein Abschnitt mit \"untilTap\" hat nur \"untilTap\": true.") }
            return ClaudeBreathSection(inhaleSeconds: 0, holdInSeconds: 0, exhaleSeconds: 0, holdOutSeconds: 0, rounds: 1, untilTap: true)
        }
        let type = o["type"] == nil ? "breath" : try Field.string(o, "type")
        let title = o["title"] == nil ? nil : try Field.string(o, "title")
        guard ["breath", "silence"].contains(type), title.map({ (1...40).contains($0.count) }) ?? true else {
            throw cannotRead("Ein Abschnitt hat eine unbekannte Art oder einen Titel außerhalb von 1 bis 40 Zeichen.")
        }
        let text = try readSectionText(o)
        if type == "silence" { return try readSilenceSection(o, title: title, text: text) }
        func value(_ key: String, _ fallback: Int?) throws(ClaudeDeliveryError) -> Int {
            if o[key] == nil, let fallback { return fallback }
            return try Field.int(o, key)
        }
        let s = ClaudeBreathSection(inhaleSeconds: try value("inhaleSeconds", nil), holdInSeconds: try value("holdInSeconds", 0),
                                    exhaleSeconds: try value("exhaleSeconds", nil), holdOutSeconds: try value("holdOutSeconds", 0),
                                    rounds: try value("rounds", 1), title: title, text: text)
        guard Set(o.keys).isSubset(of: breathTimes + ["rounds", "type", "title", "text"]), (1...60).contains(s.inhaleSeconds), (0...60).contains(s.holdInSeconds),
              (1...60).contains(s.exhaleSeconds), (0...60).contains(s.holdOutSeconds), (1...99).contains(s.rounds) else {
            throw cannotRead("Ein Abschnitt der Atemfolge hat unbekannte Felder oder Zeiten außerhalb der Bereiche.")
        }
        return s
    }

    /// #212: optionaler Satz des Abschnitts, 1 bis 300 Zeichen, nicht nur Leerzeichen.
    private static func readSectionText(_ o: [String: Any]) throws(ClaudeDeliveryError) -> String? {
        guard o["text"] != nil else { return nil }
        let text = try Field.string(o, "text")
        guard text.count <= 300, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw cannotRead("Der Satz eines Abschnitts ist leer oder länger als 300 Zeichen.")
        }
        return text
    }

    /// #211: Stille mit `seconds` 1 bis 3600 und optionaler `bell` (`atStart`, `everyMinutes` 1 bis 60, #212 `soft`); sonst nichts.
    private static func readSilenceSection(_ o: [String: Any], title: String?, text: String?) throws(ClaudeDeliveryError) -> ClaudeBreathSection {
        let seconds = try Field.int(o, "seconds")
        var atStart = false, soft = false, every: Int?
        if let raw = o["bell"] {
            let b = try Field.object(raw, "bell")
            guard Set(b.keys).isSubset(of: ["atStart", "everyMinutes", "soft"]), b["atStart"] == nil || b["atStart"] is Bool,
                  b["soft"] == nil || b["soft"] is Bool else {
                throw cannotRead("Die Glocke eines Stille-Abschnitts hat unbekannte Felder.")
            }
            atStart = b["atStart"] as? Bool ?? false
            soft = b["soft"] as? Bool ?? false
            every = b["everyMinutes"] == nil ? nil : try Field.int(b, "everyMinutes")
        }
        guard Set(o.keys).isSubset(of: ["type", "seconds", "bell", "title", "text"]), (1...3600).contains(seconds),
              every.map({ (1...60).contains($0) }) ?? true else {
            throw cannotRead("Ein Stille-Abschnitt hat unbekannte Felder oder Zeiten außerhalb der Bereiche.")
        }
        return ClaudeBreathSection(inhaleSeconds: 0, holdInSeconds: 0, exhaleSeconds: 0, holdOutSeconds: 0, rounds: 1,
                                   silenceSeconds: seconds, bellAtStart: atStart, bellEveryMinutes: every, title: title,
                                   text: text, bellSoft: soft)
    }

    private static let weekdayNames: Set<String> = ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"]

    private static func readReminder(_ r: [String: Any]) throws(ClaudeDeliveryError) -> ClaudeReminder {
        let rawTarget = r["target"]
        let hours = rawTarget == nil ? nil : try Field.int(r, "lookbackHours")
        let time = try Field.string(r, "time").split(separator: ":", omittingEmptySubsequences: false).map { Int($0) }
        guard (hours.map { (1...24).contains($0) } ?? true), time.count == 2, let h = time[0], let m = time[1],
              (0...23).contains(h), (0...59).contains(m) else { throw cannotRead("Die Erinnerung hat keine lesbare Zeit oder Stundenzahl.") }
        var days: [String] = []
        for entry in try Field.array(r, "weekdays") {
            guard let d = entry as? String, weekdayNames.contains(d) else { throw cannotRead("Ein Wochentag der Erinnerung ist nicht lesbar.") }
            if !days.contains(d) { days.append(d) }
        }
        guard !days.isEmpty else { throw cannotRead("Die Erinnerung hat keine Wochentage.") }
        var target: ClaudeReminder.Target?
        if let rawTarget { target = try readReminderTarget(try Field.object(rawTarget, "target")) }
        return ClaudeReminder(itemId: try Field.string(r, "itemId"), revision: try Field.int(r, "revision"),
                              title: try Field.string(r, "title"), message: try Field.string(r, "message"),
                              lookbackHours: hours, hour: h, minute: m, weekdays: days,
                              target: target)
    }

    /// #178: `itemId` zeigt auf genau einen Inhalt: meditation/breath -> Atem-Preset, workout -> Programm, card -> Karte, challenge -> Stufenplan (#342).
    /// Zusammen mit `breathId`/`programId` (Doppelangabe) nicht lesbar.
    private static func readReminderTarget(_ t: [String: Any]) throws(ClaudeDeliveryError) -> ClaudeReminder.Target {
        let type = try Field.string(t, "type")
        if t["itemId"] != nil, ["meditation", "breath", "workout", "card", "challenge"].contains(type) {
            guard t["breathId"] == nil, t["programId"] == nil else { throw cannotRead("Das Ziel der Erinnerung ist doppelt angegeben.") }
            let id = try Field.string(t, "itemId")
            return ClaudeReminder.Target(type: type == "meditation" ? "breath" : type, targetId: id)
        }
        switch type {
        case "meditation", "noalc": return ClaudeReminder.Target(type: type, targetId: nil)
        case "workout": return ClaudeReminder.Target(type: type, targetId: t["programId"] == nil ? nil : try Field.string(t, "programId"))
        case "breath": return ClaudeReminder.Target(type: type, targetId: try Field.string(t, "breathId"))
        default: throw cannotRead("Unbekanntes Ziel \"\(type)\" der Erinnerung.")
        }
    }

    private static let trackerModes: [TrackerType: Set<TrackingMode>] = [
        .good: [.counter, .yesNo, .levels], .saboteur: [.awareness, .avoidance, .levels]]

    /// #65: Prueft nur, was zum sicheren Abbilden noetig ist (Festlegung 1); den Rest prueft der Dienst.
    private static func readTracker(_ r: [String: Any]) throws(ClaudeDeliveryError) -> ClaudeTracker {
        let card = try readCard(r)
        let rawMode = card == nil ? try Field.string(r, "mode") : ""
        guard let type = TrackerType(rawValue: try Field.string(r, "type")),
              let mode = card.map({ $0.answer.type == .scale ? TrackingMode.levels : .yesNo }) ?? TrackingMode(rawValue: rawMode),
              trackerModes[type]?.contains(mode) == true else { throw cannotRead("Typ oder Modus der Gewohnheit ist nicht lesbar.") }
        let goal = r["dailyGoal"] == nil ? nil : try Field.int(r, "dailyGoal")
        let hour = r["dayStartHour"] == nil ? nil : try Field.int(r, "dayStartHour")
        guard goal.map({ (1...100).contains($0) }) ?? true, hour.map({ (0...23).contains($0) }) ?? true else {
            throw cannotRead("Tagesziel oder Tagesbeginn der Gewohnheit liegt außerhalb der Grenzen.")
        }
        var levels: [ClaudeTracker.Level]?
        if mode == .levels, card == nil {
            var list: [ClaudeTracker.Level] = []
            for entry in try Field.array(r, "levels") {
                let o = try Field.object(entry, "levels")
                guard let effect = StreakEffect(rawValue: try Field.string(o, "effect")) else { throw cannotRead("Eine Stufe der Gewohnheit hat keine lesbare Wirkung.") }
                list.append(ClaudeTracker.Level(name: try Field.string(o, "name"), icon: try Field.string(o, "icon"), effect: effect))
            }
            guard (2...5).contains(list.count), list.contains(where: { $0.effect == .success }) else { throw cannotRead("Die Gewohnheit braucht 2 bis 5 Stufen, mindestens eine davon Erfolg.") }
            levels = list
        }
        var joker: ClaudeTracker.Joker?
        if let raw = r["joker"] {
            let j = try Field.object(raw, "joker")
            let every = try Field.int(j, "earnEveryDays"), most = try Field.int(j, "maxOnHand")
            guard every > 0, most > 0 else { throw cannotRead("Der Joker der Gewohnheit ist nicht lesbar.") }
            joker = ClaudeTracker.Joker(earnEveryDays: every, maxOnHand: most)
        }
        return ClaudeTracker(itemId: try Field.string(r, "itemId"), revision: try Field.int(r, "revision"),
                             name: try Field.string(r, "name"), symbol: try Field.string(r, "symbol"), type: type, mode: mode,
                             dailyGoal: goal, levels: levels, joker: joker, dayStartHour: hour, card: card)
    }

    /// #173: `text`, `answer`, `fulfilled` gehoeren zusammen; mit `answer` bestimmt die Antwort den Modus (Stufen erzeugt die App).
    private static func readCard(_ r: [String: Any]) throws(ClaudeDeliveryError) -> ClaudeCard? {
        guard let rawAnswer = r["answer"] else {
            guard r["text"] == nil, r["fulfilled"] == nil, r["rhythm"] == nil else {
                throw cannotRead("\"text\", \"fulfilled\" und \"rhythm\" gehören zu \"answer\".")
            }
            return nil
        }
        guard ["mode", "levels", "dailyGoal", "joker"].allSatisfy({ r[$0] == nil }) else {
            throw cannotRead("Mit \"answer\" sind \"mode\", \"levels\", \"dailyGoal\" und \"joker\" nicht erlaubt.")
        }
        let a = try Field.object(rawAnswer, "answer"), rhythm = try readRhythm(r)
        if a["type"] as? String == "auto" {   // #177: fuellt sich selbst; die Karte traegt den Namen
            guard let rhythm, r["text"] == nil, r["fulfilled"] == nil else {
                throw cannotRead("Antwort \"auto\" braucht \"rhythm\" und hat weder \"text\" noch \"fulfilled\".")
            }
            return ClaudeCard(text: try Field.string(r, "name"), answer: .init(type: .auto, goal: try readGoal(a)), rhythm: rhythm)
        }
        let text = try Field.string(r, "text")
        guard (1...300).contains(text.count), let kind = ClaudeCard.Answer.Kind(rawValue: try Field.string(a, "type")),
              a["note"] == nil || a["note"] is Bool, a["goal"] == nil,
              kind == .scale || a.keys.allSatisfy({ $0 == "type" }) else { throw cannotRead("Die Antwort der Karte ist nicht lesbar.") }
        let low = a["min"] == nil ? nil : try Field.int(a, "min"), high = a["max"] == nil ? nil : try Field.int(a, "max")
        guard low ?? 1 == 1, high ?? 5 == 5 else { throw cannotRead("Die Skala geht genau von 1 bis 5 (answer.min, answer.max).") }
        var fulfilled: ClaudeCard.Fulfilled?
        if let raw = r["fulfilled"] {
            let f = try Field.object(raw, "fulfilled")
            let value = f["value"] == nil ? nil : try Field.int(f, "value")
            guard let rule = ClaudeCard.Fulfilled.Rule(rawValue: try Field.string(f, "rule")),
                  value == nil || (rule != .entered && kind == .scale && (1...5).contains(value!)),
                  rule == .entered || (kind == .scale && rhythm != nil) else {   // #177: atLeast/atMost nur mit Skala und Rhythmus
                throw cannotRead("Die Erfüllt-Regel der Karte ist nicht lesbar (fulfilled).")
            }
            fulfilled = ClaudeCard.Fulfilled(rule: rule, value: value)
        }
        return ClaudeCard(text: text, answer: .init(type: kind, note: a["note"] as? Bool, min: low, max: high),
                          fulfilled: fulfilled, rhythm: rhythm)
    }

    /// #177: `rhythm` nur als `week` mit ganzer Zahl 1 bis 7; fehlt das Feld, ist die Karte taeglich.
    private static func readRhythm(_ r: [String: Any]) throws(ClaudeDeliveryError) -> ClaudeCard.Rhythm? {
        guard let raw = r["rhythm"] else { return nil }
        let o = try Field.object(raw, "rhythm"), unit = try Field.string(o, "unit"), times = try Field.int(o, "times")
        guard unit == "week", (1...7).contains(times) else {
            throw cannotRead("Der Rhythmus der Karte ist nicht lesbar (rhythm: week, 1 bis 7).")
        }
        return ClaudeCard.Rhythm(unit: unit, times: times)
    }

    /// #63-2/#175: Stufen nacheinander; #213: Impuls-Stufen und Ziel-Stufen (je Tag ein Ziel-Eintrag), gemischt erlaubt.
    private static func readChallenge(_ r: [String: Any]) throws(ClaudeDeliveryError) -> ClaudeItem {
        var contents: [(stage: [String: Any], content: [String: Any])] = []
        for entry in try Field.array(r, "stages") {
            let stage = try Field.object(entry, "stages")
            guard let rawContent = stage["content"] else { throw cannotRead("Pflichtfeld \"content\" fehlt.") }
            contents.append((stage, try Field.object(rawContent, "content")))
        }
        guard !contents.isEmpty else { throw cannotRead("Die Challenge hat keine Stufe.") }
        var stageDays: [Int] = []
        var impulses: [ClaudeChallenge.Impulse] = []
        for (stage, content) in contents {
            let type = try Field.string(content, "type")
            let days = try Field.int(stage, "days")
            guard (1...90).contains(days), stageDays.reduce(0, +) + days <= 90 else { // wie CHALLENGE_MAX_DAYS im Dienst
                throw cannotRead("Eine Challenge hat je Stufe mindestens 1 und insgesamt höchstens 90 Tage.")
            }
            var stageImpulses: [ClaudeChallenge.Impulse] = []
            if type == "goal" {
                let goal = try readGoal(content)
                stageImpulses = Array(repeating: .init(text: "", moment: .day, question: nil, kind: .goal, goal: goal), count: days)
            } else {
                guard type == "impulses" else { throw cannotRead("Unbekannter Inhalt \"\(type)\" der Challenge.") }
                for entry in try Field.array(content, "impulses") { stageImpulses.append(try readImpulse(entry)) }
            }
            guard stageImpulses.count == days else { throw cannotRead("Die Challenge braucht genau einen Impuls je Tag.") }
            stageDays.append(days)
            impulses += stageImpulses
        }
        let start = try Field.string(r, "startDate")
        guard isCalendarDay(start) else { throw cannotRead("Das Startdatum der Challenge ist kein Kalendertag.") }
        return .challenge(ClaudeChallenge(
            itemId: try Field.string(r, "itemId"), revision: try Field.int(r, "revision"),
            title: try Field.string(r, "title"), symbol: try Field.string(r, "symbol"),
            description: r["description"] as? String, startDate: start, days: stageDays.reduce(0, +), impulses: impulses,
            stageDays: stageDays.count > 1 ? stageDays : nil))
    }

    /// #213: Ziel einer Stufe (Vertrag): `meditation`/`workout` mit ganzen Minuten > 0, `tracker` mit `trackerId`.
    private static func readGoal(_ content: [String: Any]) throws(ClaudeDeliveryError) -> ClaudeChallenge.Impulse.Goal {
        guard Set(content.keys).isSubset(of: ["type", "goal"]), let g = content["goal"] as? [String: Any],
              let source = ClaudeChallenge.Impulse.Goal.Source(rawValue: try Field.string(g, "type")) else {
            throw cannotRead("Das Ziel einer Stufe der Challenge ist nicht lesbar.")
        }
        if source == .tracker { return .init(source: .tracker, trackerId: try Field.string(g, "trackerId")) }
        let minutes = try Field.int(g, "minutes")
        guard minutes > 0 else { throw cannotRead("Die Minuten des Ziels müssen größer als 0 sein.") }
        return .init(source: source, minutes: minutes)
    }

    /// Ein Tag einer Impuls-Stufe (Impuls oder Frage, #170).
    private static func readImpulse(_ entry: Any) throws(ClaudeDeliveryError) -> ClaudeChallenge.Impulse {
        let o = try Field.object(entry, "impulses")
        guard Set(o.keys).isSubset(of: ["text", "moment", "question", "kind"]),
              let moment = ClaudeChallenge.Impulse.Moment(rawValue: try Field.string(o, "moment")) else {
            throw cannotRead("Ein Impuls der Challenge ist nicht lesbar.")
        }
        let kind = o["kind"] == nil ? ClaudeChallenge.Impulse.Kind.impulse
            : ClaudeChallenge.Impulse.Kind(rawValue: try Field.string(o, "kind"))
        let question = o["question"] == nil ? nil : try Field.string(o, "question")
        let text = try Field.string(o, "text")
        guard let kind, kind != .goal, kind == .impulse || question == nil else {
            throw cannotRead("Ein Tag der Challenge hat eine unbekannte Art oder ein unzulässiges Feld \"question\".")
        }
        guard kind == .impulse || (1...300).contains(text.count) else {
            throw cannotRead("Die Frage eines Tages ist leer oder länger als 300 Zeichen.")
        }
        return ClaudeChallenge.Impulse(text: text, moment: moment, question: question, kind: kind)
    }

    /// `JJJJ-MM-TT` und ein echter Tag im gregorianischen Kalender (zeitzonenfest in UTC geprueft).
    private static func isCalendarDay(_ text: String) -> Bool {
        let chars = Array(text)
        guard chars.count == 10, chars.indices.allSatisfy({ [4, 7].contains($0) ? chars[$0] == "-"
                                                             : ("0"..."9").contains(chars[$0]) }) else { return false }
        let parts = text.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return false }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? calendar.timeZone
        guard let date = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])) else { return false }
        let back = calendar.dateComponents([.year, .month, .day], from: date)
        return back.year == parts[0] && back.month == parts[1] && back.day == parts[2]
    }

    /// Feldzugriffe; jeder Fehler ist APP_CANNOT_READ mit deutschem Grund.
    private enum Field {
        static func string(_ o: [String: Any], _ key: String) throws(ClaudeDeliveryError) -> String {
            guard let v = o[key] as? String else {
                throw ClaudeDelivery.cannotRead("Pflichtfeld \"\(key)\" fehlt oder ist kein Text.")
            }
            return v
        }

        /// Ganze Zahlen auch in der Schreibweise 30.0.
        static func int(_ o: [String: Any], _ key: String) throws(ClaudeDeliveryError) -> Int {
            guard let n = o[key] as? NSNumber, n.doubleValue == n.doubleValue.rounded() else {
                throw ClaudeDelivery.cannotRead("Pflichtfeld \"\(key)\" fehlt oder ist keine ganze Zahl.")
            }
            return n.intValue
        }

        static func array(_ o: [String: Any], _ key: String) throws(ClaudeDeliveryError) -> [Any] {
            guard let v = o[key] as? [Any] else {
                throw ClaudeDelivery.cannotRead("Pflichtfeld \"\(key)\" fehlt oder ist keine Liste.")
            }
            return v
        }

        static func object(_ v: Any, _ key: String) throws(ClaudeDeliveryError) -> [String: Any] {
            guard let o = v as? [String: Any] else {
                throw ClaudeDelivery.cannotRead("Eintrag in \"\(key)\" ist kein Objekt.")
            }
            return o
        }
    }
}
