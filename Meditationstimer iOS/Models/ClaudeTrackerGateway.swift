//
//  ClaudeTrackerGateway.swift
//  Meditationstimer iOS
//
//  #65: Bruecke zwischen dem reinen Kern (ClaudeApply.swift) und SwiftData. Liest Snapshots der Claude-Gewohnheiten
//  und wendet die Operationen des Kerns an. Ruecknahme loest nur die Herkunft, der Gateway loescht nie.
//  Spec: docs/specs/features/feature-65-gewohnheiten-von-claude.md
//

import Foundation
import SwiftData

extension Tracker {
    /// Herkunft einer von Claude angelegten Gewohnheit (JSON in `claudeOriginData`); nil = eigene Gewohnheit.
    var claudeOrigin: ClaudeOrigin? {
        get { claudeOriginData.flatMap { try? JSONDecoder().decode(ClaudeOrigin.self, from: $0) } }
        set { claudeOriginData = newValue.flatMap { try? JSONEncoder().encode($0) } }
    }
}

/// Arbeitet mit dem Kontext des Aufrufers; in der App ist das `modelContainer.mainContext` auf dem Hauptakteur.
struct ClaudeTrackerGateway {
    let context: ModelContext
    let save: (ModelContext) throws -> Void

    init(context: ModelContext, save: @escaping (ModelContext) throws -> Void = { try $0.save() }) {
        self.context = context
        self.save = save
    }

    private func claudeTrackers() throws -> [Tracker] {
        try context.fetch(FetchDescriptor<Tracker>()).filter { $0.claudeOriginData != nil }
    }

    func snapshots() throws -> [ClaudeTrackerSnapshot] {
        try claudeTrackers().compactMap { t in
            t.claudeOrigin.map { ClaudeTrackerSnapshot(itemId: $0.itemId, revision: $0.revision, packageId: $0.packageId,
                                                     hasCard: $0.card != nil) }
        }
    }

    /// #213: eigene Tracker (ohne Claude-Herkunft) als `own.<uuid-klein>` -> Name, fuer Ziel-Stufen.
    func ownTrackerNames() throws -> [String: String] {
        try context.fetch(FetchDescriptor<Tracker>()).filter { $0.claudeOriginData == nil }
            .reduce(into: [:]) { $0["own.\($1.id.uuidString.lowercased())"] = $1.name }
    }

    /// Wendet alle Operationen an und speichert; bei jedem Fehler `rollback()` und `false` (nichts halb angenommen).
    func perform(_ ops: [ClaudeTrackerOp]) -> Bool { performReportingFailure(ops) == nil }

    /// #229: wie `perform`, meldet aber den Grund (nil = gespeichert), damit der Aufrufer ihn an Claude weitergibt.
    func performReportingFailure(_ ops: [ClaudeTrackerOp]) -> Failure? {
        do {
            for op in ops { try perform(op) }
            try save(context)
            return nil
        } catch {
            context.rollback()
            if let changed = error as? AnswerTypeChanged { return .answerTypeChanged(name: changed.name) }
            return .saveFailed
        }
    }

    /// #229: Grund, aus dem `perform` scheitert (Wechsel der Antwortart oder echter Speicherfehler).
    enum Failure: Equatable {
        case answerTypeChanged(name: String)
        case saveFailed
    }

    private struct AnswerTypeChanged: Error { let name: String }

    private func perform(_ op: ClaudeTrackerOp) throws {
        switch op {
        case .release(let itemId):
            for t in try claudeTrackers() where t.claudeOrigin?.itemId == itemId { t.claudeOriginData = nil }
        case .upsert(let c, let origin):
            guard let t = try claudeTrackers().first(where: { $0.claudeOrigin?.itemId == c.itemId }) else {
                return TrackerManager.shared.createTracker(Self.makeTracker(c, origin), in: context, save: false)
            }
            guard t.claudeOrigin?.card?.answer.type == c.card?.answer.type else { throw AnswerTypeChanged(name: t.name) }   // #173
            t.name = c.name   // Festlegung 3: nur Name, Symbol, Tagesziel; Typ und Modus bleiben
            t.icon = c.symbol
            if t.trackingMode == .counter, let goal = c.dailyGoal { t.dailyGoal = goal }
            t.claudeOrigin = origin
        }
    }

    /// Festlegung 7: Abbildung wie `CustomTrackerSheet.createTracker()`.
    private static func makeTracker(_ c: ClaudeTracker, _ origin: ClaudeOrigin) -> Tracker {
        let t = Tracker(name: c.name, icon: c.symbol, type: c.type, trackingMode: c.mode,
                        dailyGoal: c.mode == .counter ? c.dailyGoal : nil)
        if c.card?.answer.type == .scale {   // #173: Skala 1 bis 5, die App erzeugt die Stufen
            t.levels = (1...5).map { TrackerLevel(id: $0, key: "scale\($0)", icon: "\($0)", labelKey: "\($0)", streakEffect: .success) }
        } else if c.mode == .levels, let levels = c.levels {
            t.levels = levels.enumerated().map { index, level in
                TrackerLevel(id: index, key: level.name.lowercased().replacingOccurrences(of: " ", with: "_"),
                             icon: level.icon, labelKey: level.name, streakEffect: level.effect)
            }
        }
        if let j = c.joker { t.rewardConfig = RewardConfig(earnEveryDays: j.earnEveryDays, maxOnHand: j.maxOnHand, canHealGrace: true) }
        if let hour = c.dayStartHour { t.dayAssignmentRaw = "cutoffHour:\(hour)" }
        t.claudeOrigin = origin
        return t
    }
}
