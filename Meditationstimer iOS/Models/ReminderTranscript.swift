//
//  ReminderTranscript.swift
//  Meditationstimer iOS
//
//  #262: Smarte Erinnerungen in der Abschrift fuer Claude (rein, ohne Uhr, ohne Seiteneffekt).
//  Form: openspec/specs/integrations/claude-erinnerung.md Abschnitt 3
//

import Foundation

enum ReminderTranscript {
    private typealias Rules = TranscriptBuilder

    private static let maxItems = 50
    private static let week: [Weekday] = [.monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday]

    /// Was Ziel sein darf: Programme und Atemuebungen, die selbst in der Abschrift stehen (sonst lehnt der Dienst alles ab), und Gewohnheiten.
    struct Known {
        var programs: Set<String>
        var breaths: Set<String>
        var trackers: [Tracker]
    }

    /// Hoechstens 50 Erinnerungen, von Claude zuerst, sonst in gespeicherter Reihenfolge; ein unpassender Eintrag entfaellt allein.
    static func items(_ reminders: [SmartReminder], known: Known, calendar: Calendar) -> [[String: Any]] {
        let sorted = reminders.filter { $0.claude != nil } + reminders.filter { $0.claude == nil }
        return Array(Rules.unique(sorted.compactMap { item($0, known, calendar) }).prefix(maxItems))
    }

    private static func item(_ r: SmartReminder, _ known: Known, _ calendar: Calendar) -> [String: Any]? {
        let days = week.filter(r.selectedDays.contains)
        guard let title = Rules.clean(r.title, 40), let message = Rules.clean(r.message, 200, lines: true), !days.isEmpty,
              let target = target(r, known), var item = Rules.meta(r.id, r.claude, adapted: r.modifiedAt != nil) else { return nil }
        // #342: ungekoppelte Erinnerung von Claude ohne `target` und ohne Rueckblick
        let fields: [String: Any] = target.isEmpty ? [:] : ["lookbackHours": Rules.clamp(r.lookbackHours, 1, 24), "target": target]
        let time = calendar.dateComponents([.hour, .minute], from: r.triggerTime)
        item.merge(["title": title, "message": message, "time": String(format: "%02d:%02d", time.hour ?? 0, time.minute ?? 0),
                    "weekdays": days.map(\.rawValue), "enabled": r.isEnabled].merging(fields) { $1 }) { $1 }
        return item
    }

    /// nil, wenn das Ziel unbekannt ist; leer bei ungekoppelter Erinnerung von Claude (#342). Gewohnheiten nennen nur
    /// ihren Namen; bei allen anderen ohne `target` (eigene vor #61, im Editor umgestellte von Claude) entscheidet die Art.
    private static func target(_ r: SmartReminder, _ known: Known) -> [String: Any]? {
        func habit(_ name: String?) -> [String: Any]? { Rules.clean(name, 40).map { ["type": "tracker", "name": $0] } }
        switch r.target {
        case .meditation: return ["type": "meditation"]
        case .noalc: return ["type": "noalc"]
        case .workout(nil): return ["type": "workout"]
        case .workout(let id?): return known.programs.contains(id) ? ["type": "workout", "programId": id] : nil
        case .breath(let id): return known.breaths.contains(id) ? ["type": "breath", "breathId": id] : nil
        case .card(let id): return habit(known.trackers.first { $0.claudeOrigin?.itemId == id }?.name)
        case .challenge(let id): return ["type": "challenge", "itemId": id]   // #342: ohne Nachschlagen, auch beendet
        case nil: if r.isUncoupled { return [:] }
        }
        if r.isTrackerReminder { return habit(r.trackerName) }
        switch r.activityType {
        case .mindfulness: return ["type": "meditation"]
        case .workout: return ["type": "workout"]
        case .noalc: return ["type": "noalc"]
        }
    }
}
