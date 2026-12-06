//
//  ChallengeStages.swift — #175 (S7): Position in einer Stufenfolge einer Challenge (reine Funktion).
//

import Foundation

enum ChallengeStages {
    struct Position: Equatable {
        let stage, count, dayInStage, stageLength: Int
    }

    /// Stufe (ab 1) und Tag in der Stufe (ab 1) fuer `day` (ab 1); `nil` ohne mindestens zwei Stufen,
    /// wenn die Summe nicht `total` ist oder `day < 1`. Ein Tag ueber der Summe zaehlt als letzter Tag.
    static func position(stageDays: [Int]?, total: Int, day: Int) -> Position? {
        guard let stageDays, stageDays.count > 1, stageDays.reduce(0, +) == total, day >= 1 else { return nil }
        var remaining = min(day, total)
        for (index, length) in stageDays.enumerated() {
            if remaining <= length {
                return Position(stage: index + 1, count: stageDays.count, dayInStage: remaining, stageLength: length)
            }
            remaining -= length
        }
        return nil
    }
}
