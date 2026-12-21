//
//  ReminderRoute.swift
//  Meditationstimer iOS
//
//  #61 Runde 61-2: Erinnerung antippen zeigt ihr Ziel (Tab, Zeile ins Bild, blauer Rahmen), startet nichts.
//  Spec: docs/specs/features/feature-61-2-erinnerung-antippen.md
//

import SwiftUI
import UserNotifications

extension ReminderTarget {
    /// Gegenstueck zu `userInfo` (R1): liest `userInfo["target"]`; Unlesbares ergibt nil.
    init?(userInfo: [AnyHashable: Any]) {
        guard let t = userInfo["target"] as? [String: String], let type = t["type"] else { return nil }
        let id = t["id"].flatMap { $0.isEmpty ? nil : $0 }
        switch type {
        case "meditation": self = .meditation
        case "noalc": self = .noalc
        case "workout": self = .workout(programId: id)
        case "breath", "card", "challenge":
            guard let id else { return nil }
            self = type == "card" ? .card(itemId: id) : type == "challenge" ? .challenge(itemId: id) : .breath(breathId: id)
        default: return nil
        }
    }
}

/// Zeile mit Rahmen: Tab und Kennung des Ziels (`claude.…` oder `own.<uuid-klein>`).
struct ReminderHighlight: Equatable {
    let tab: AppTab
    let rowId: String
}

enum ReminderPlan: Equatable {
    case ignore
    case open(tab: AppTab, highlight: ReminderHighlight?)
}

enum ReminderRouting {
    /// Nur der Standard-Tipp auf die Mitteilung routet (R7).
    static func shouldRoute(actionIdentifier: String) -> Bool {
        actionIdentifier == UNNotificationDefaultActionIdentifier
    }

    /// Entscheidung (R2, R5): laufende Einheit → nichts; sonst Tab, Rahmen nur fuer vorhandene Zeilen.
    static func plan(for target: ReminderTarget, sessionRunning: Bool,
                     programIds: Set<String>, breathIds: Set<String>, cardIds: Set<String> = []) -> ReminderPlan {
        if sessionRunning { return .ignore }
        switch target {
        case .card(let id):   // #178: Tab "Heute" (Tracker), Rahmen an der Karte `card-<itemId>`
            return .open(tab: .tracker, highlight: cardIds.contains(id) ? ReminderHighlight(tab: .tracker, rowId: "card-\(id)") : nil)
        case .challenge(let id):   // #342: Rahmen an der Plan-Karte (Kennung ohne Vorsatz); ohne Karte erscheint keiner
            return .open(tab: .tracker, highlight: ReminderHighlight(tab: .tracker, rowId: id))
        case .meditation: return .open(tab: .meditation, highlight: nil)
        case .noalc: return .open(tab: .tracker, highlight: nil)
        case .workout(let id):
            let known = id.flatMap { programIds.contains($0) ? $0 : nil }
            return .open(tab: .workout, highlight: known.map { ReminderHighlight(tab: .workout, rowId: $0) })
        case .breath(let id):
            let known = breathIds.contains(id) ? id : nil
            return .open(tab: .meditation, highlight: known.map { ReminderHighlight(tab: .meditation, rowId: $0) })
        }
    }

    /// #178: wie `plan(for:)`, direkt aus `userInfo["target"]`; unlesbar ergibt nil.
    static func plan(userInfo: [AnyHashable: Any], sessionRunning: Bool, programIds: Set<String>,
                     breathIds: Set<String>, cardIds: Set<String>) -> ReminderPlan? {
        ReminderTarget(userInfo: userInfo).map {
            plan(for: $0, sessionRunning: sessionRunning, programIds: programIds, breathIds: breathIds, cardIds: cardIds)
        }
    }

    /// Kennungen wie im Tagebuch (`SessionDiary.programId`).
    static func ids(sets: [WorkoutSet], presets: [AtemView.Preset]) -> (programIds: [String], breathIds: [String]) {
        (sets.map { SessionDiary.programId(claudeItemId: $0.claude?.itemId, uuid: $0.id) },
         presets.map { SessionDiary.programId(claudeItemId: $0.claude?.itemId, uuid: $0.id) })
    }
}

/// Haelt das angetippte Ziel ueber den Kaltstart (`pending`), den Rahmen (`highlight`) und ob eine Einheit laeuft.
@MainActor
final class ReminderRouter: ObservableObject {
    static let shared = ReminderRouter()
    @Published var pending: ReminderTarget?
    @Published var highlight: ReminderHighlight?
    @Published var sessionRunning = false
}

/// Blauer Rahmen ueber der Zeile, solange sie hervorgehoben ist; pulsiert zweimal, faengt keine Tipps ab.
private struct ReminderHighlightModifier: ViewModifier {
    @ObservedObject private var router = ReminderRouter.shared
    let rowId: String
    let tab: AppTab
    @State private var pulse = false

    func body(content: Content) -> some View {
        content.overlay {
            if router.highlight == ReminderHighlight(tab: tab, rowId: rowId) {
                let blue = Color(red: 10 / 255, green: 132 / 255, blue: 1)
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(blue, lineWidth: 3)
                    .shadow(color: blue.opacity(0.6), radius: 6)
                    .scaleEffect(pulse ? 1.03 : 1)
                    .allowsHitTesting(false)
                    .accessibilityElement(children: .ignore)
                    .accessibilityIdentifier("reminder.highlight.\(rowId)")
                    .task {
                        for _ in 0..<4 {
                            withAnimation(.smooth(duration: 0.3)) { pulse.toggle() }
                            try? await Task.sleep(for: .milliseconds(300))
                        }
                    }
            }
        }
    }
}

extension View {
    func reminderHighlight(rowId: String, tab: AppTab) -> some View {
        modifier(ReminderHighlightModifier(rowId: rowId, tab: tab))
    }
}
