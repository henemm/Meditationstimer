//
//  IntervalBells.swift
//  Meditationstimer
//
//  #167 (G7): Intervallglocken der offenen Meditation, reine Logik (nur Foundation).
//

import Foundation

enum IntervalBells {
    /// #340: Klang der Glocke zwischendurch, ein einzelner Schlag aus `gong-dreimal`. Einzige Quelle fuer den Klangnamen.
    static let sound = "glocke"

    /// Zeitpunkte k·Abstand (k >= 1), strikt vor dem Ende der Dauer; Abstand <= 0 oder >= Dauer: keine.
    static func offsets(durationSeconds: Int, everySeconds: Int) -> [Int] {
        guard everySeconds > 0, everySeconds < durationSeconds else { return [] }
        return Array(stride(from: everySeconds, to: durationSeconds, by: everySeconds))
    }

    /// Hoechstens die juengste faellige Glocke nach `lastIndex`; liegt sie mehr als `tolerance` zurueck,
    /// wird sie verworfen. Der Zaehler springt immer ueber alle versaeumten Glocken.
    static func bellToPlay(elapsed: TimeInterval, offsets: [Int], lastIndex: Int?,
                           tolerance: TimeInterval = 3) -> (play: Int?, lastIndex: Int?) {
        guard let due = offsets.lastIndex(where: { TimeInterval($0) <= elapsed }),
              due > (lastIndex ?? -1) else { return (nil, lastIndex) }
        let age = elapsed - TimeInterval(offsets[due])
        return (age <= tolerance ? due : nil, due)
    }

    /// Glocken nur in der Phase "Dauer" und nie im Durchlauf eines Start-, Phasen- oder End-Gongs.
    static func shouldCheckBell(inPhase1: Bool, gongPlayedThisPass: Bool) -> Bool {
        inPhase1 && !gongPlayedThisPass
    }
}
