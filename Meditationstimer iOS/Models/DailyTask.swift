//
//  DailyTask.swift
//  Meditationstimer iOS
//
//  #63 Runde 63-4a: Tagesaufgabe in fester Form (Name, Stelle im Zeitraum, Inhalt, Erledigungsart, Zustand)
//  und die Uebersetzung der Impuls-Stufe. Keine sichtbaren Texte; die Karte (63-4b) formuliert sie.
//  Spec: DOCS/specs/features/feature-63-4a-tagesaufgabe.md
//

import Foundation

struct DailyTask: Equatable {
    struct Position: Equatable {
        let day: Int          // 0 vor Start
        let totalDays: Int
        let stageIndex: Int   // 0-basiert
        let stageCount: Int
    }

    enum Content: Equatable {
        case impulse(text: String, moment: ClaudeChallenge.Impulse.Moment, question: String?)
        case goal(text: String)   // vorgesehen (#65), von `impulseTask` nie erzeugt
    }

    enum Completion: Equatable { case manual, automatic }

    enum State: Equatable {
        case upcoming(startsOn: Date)
        case open
        case done(note: String?)
        case over
    }

    let id: String
    let name: String
    let symbol: String
    let description: String?
    let position: Position
    let content: Content?
    let completion: Completion
    let state: State

    /// `entryDays`: Kalendertage (startOfDay) mit Eintrag; `todayNote`: Notiz des Eintrags von heute.
    /// nil bei Verlaengerungstag, fehlendem Impuls oder ungueltigem Rahmen.
    static func impulseTask(from challenge: ClaudeStoredChallenge,
                            decisions: ChallengeProgress.Decisions = .init(),
                            entryDays: Set<Date>, todayNote: String? = nil,
                            today: Date, calendar: Calendar) -> DailyTask? {
        guard let progress = ChallengeProgress.compute(startDate: challenge.startDate,
                                                       stageDays: challenge.stages.map(\.days),
                                                       decisions: decisions, entryDays: entryDays,
                                                       today: today, calendar: calendar) else { return nil }
        func make(_ position: Position, _ content: Content?, _ state: State) -> DailyTask {
            DailyTask(id: challenge.claude.itemId, name: challenge.title, symbol: challenge.symbol,
                      description: challenge.description, position: position, content: content,
                      completion: .manual, state: state)
        }
        let count = challenge.stages.count
        if progress.day == 0 {
            return make(Position(day: 0, totalDays: progress.totalDays, stageIndex: 0, stageCount: count), nil,
                        .upcoming(startsOn: progress.startDay))
        }
        if progress.isFinished {
            return make(Position(day: progress.totalDays, totalDays: progress.totalDays, stageIndex: max(0, count - 1),
                                 stageCount: count), nil, .over)
        }
        guard let stage = progress.stage,
              case .impulses(let list) = challenge.stages[stage.index].content,
              list.indices.contains(stage.dayInStage - 1) else { return nil }
        let impulse = list[stage.dayInStage - 1]
        let done = entryDays.contains { calendar.isDate($0, inSameDayAs: today) }
        return make(Position(day: progress.day, totalDays: progress.totalDays, stageIndex: stage.index, stageCount: count),
                    .impulse(text: impulse.text, moment: impulse.moment, question: impulse.question),
                    done ? .done(note: todayNote) : .open)
    }
}
