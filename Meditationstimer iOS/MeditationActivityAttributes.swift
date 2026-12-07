//
//  MeditationActivityAttributes.swift
//  Meditationstimer
//
//  Created by Henning Emmrich on 12.09.25.
//


import ActivityKit
import Foundation

/// Definiert die Attribute und den dynamischen Status einer Meditationstimer Live Activity.
struct MeditationAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        /// Zeitpunkt, an dem die aktuell angezeigte Phase endet.
        /// Die UI zeigt daraus automatisch einen Live-Countdown (Text(..., style: .timer)).
    var endDate: Date
    /// Phase: 1 = Meditation, 2 = Besinnung
    var phase: Int
    /// Optional owner identifier (e.g. "AtemTab", "OffenTab") so widgets can render per-tab styles
    var ownerId: String?
    /// Zeigt an, ob die Aktivität pausiert ist
    var isPaused: Bool
    /// Optional: Ende des aktuellen Workout-Intervalls (Work/Rest).
    /// Wenn gesetzt, zeigt das Widget zwei Timer: Intervall-Countdown + Gesamt-Countdown.
    var phaseEndDate: Date?
    /// #169: Schritt-Felder fuer Workout-Programme (alle optional; nil = heutige Darstellung).
    var stepLabel: String?
    var stepKind: String?
    var stepReps: Int?
    var stepStartDate: Date?
    var stepElapsed: Int?
    var totalOpen: Bool?
    }

    /// Titel oder Bezeichnung der Aktivität
    var title: String
}

// MARK: - #235: Zeit-Texte der Live Activity (App und Widget teilen sie)

extension MeditationAttributes {
    /// Was eine Zeitzeile zeigt: Countdown bis Datum, hochzaehlend ab Datum oder fester Text.
    enum TimeLine: Equatable {
        case countdown(until: Date)
        case countUp(since: Date)
        case text(String)
    }

    /// Sekunden als "mm:ss".
    static func timeString(_ seconds: Int) -> String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    /// Restzeit bis `date` als fester Text, nie negativ.
    static func remainingText(until date: Date, now: Date) -> String {
        timeString(max(Int(date.timeIntervalSince(now)), 0))
    }
}

extension MeditationAttributes.ContentState {
    /// Grosse Zeile: Wiederholungen "N×", Halten zaehlt hoch, sonst Countdown bis Abschnitts- bzw. Sitzungsende.
    func bigLine(now: Date) -> MeditationAttributes.TimeLine {
        switch stepKind {
        case "reps": return .text("\(stepReps ?? 0)×")
        case "hold": return stepElapsedLine
        default: return countdown(until: phaseEndDate ?? endDate, now: now)
        }
    }

    /// Kleine Zeile: bei Wiederholungen Zeit seit Schrittbeginn, sonst Sitzungsende; nil, solange die Sitzungszeit offen ist.
    func smallLine(now: Date) -> MeditationAttributes.TimeLine? {
        if stepKind == "reps" { return stepElapsedLine }
        return totalOpen == true ? nil : countdown(until: endDate, now: now)
    }

    /// Zeit seit Schrittbeginn: laeuft hoch, pausiert (oder ohne Start) fester Text "m:ss".
    var stepElapsedLine: MeditationAttributes.TimeLine {
        if !isPaused, let start = stepStartDate { return .countUp(since: start) }
        let seconds = stepElapsed ?? 0
        return .text(String(format: "%d:%02d", seconds / 60, seconds % 60))
    }

    private func countdown(until date: Date, now: Date) -> MeditationAttributes.TimeLine {
        isPaused ? .text(MeditationAttributes.remainingText(until: date, now: now)) : .countdown(until: date)
    }
}
