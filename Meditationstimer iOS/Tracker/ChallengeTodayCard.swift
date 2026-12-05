//
//  ChallengeTodayCard.swift — #155 (#63 Runde 63-4): Karte "Heute" fuer Impuls-Challenges im Tracker-Reiter.
//  Reine Zustandsfunktion (Foundation) plus Ansicht, die nur deren Ergebnis rendert.
//

import SwiftUI
import SwiftData

struct ChallengeTodayItem: Equatable, Identifiable {
    enum Phase: Equatable { case upcoming, running, closing }
    enum Dot: Equatable { case done, today, neutral }
    let itemId, title, symbol, startDate: String
    let description: String?
    let phase: Phase
    let day, totalDays: Int
    let impulse: ClaudeChallenge.Impulse?
    let isDone: Bool
    let todayNote: String?
    let dots: [Dot]
    let startsOnText: String?
    var id: String { itemId }
}

enum ChallengeTodayState {
    /// Je Rahmen hoechstens ein Element (vorbereitet, laufend, ruhiger Abschluss), in gespeicherter Reihenfolge.
    static func items(frames: [ClaudeStoredChallenge], entryDaysByItemId: [String: Set<Date>],
                      notesByItemId: [String: [Date: String]], today: Date, calendar: Calendar,
                      locale: Locale) -> [ChallengeTodayItem] {
        frames.compactMap { frame in
            let id = frame.claude.itemId
            guard let p = ChallengeProgress.compute(startDate: frame.startDate, days: frame.days,
                                                    impulseCount: frame.impulses.count,
                                                    entryDays: entryDaysByItemId[id] ?? [],
                                                    today: today, calendar: calendar) else { return nil }
            let todayKey = calendar.startOfDay(for: today)
            func make(_ phase: ChallengeTodayItem.Phase, isDone: Bool = false, note: String? = nil,
                      dots: [ChallengeTodayItem.Dot] = [], startsOn: String? = nil) -> ChallengeTodayItem {
                let impulse = phase == .running ? p.impulseIndex.map { frame.impulses[$0] } : nil
                return ChallengeTodayItem(itemId: id, title: frame.title, symbol: frame.symbol, startDate: frame.startDate,
                                          description: frame.description, phase: phase, day: p.day,
                                          totalDays: p.totalDays, impulse: impulse, isDone: isDone,
                                          todayNote: note, dots: dots, startsOnText: startsOn)
            }
            if p.day == 0 {
                return make(.upcoming, startsOn: startsOnText(startDay: p.startDay, calendar: calendar, locale: locale))
            }
            if !p.isFinished {
                let isDone = [.done, .madeUp].contains(p.dayList.last?.status)
                let note = notesByItemId[id]?.first { calendar.isDate($0.key, inSameDayAs: todayKey) }?.value
                return make(.running, isDone: isDone, note: isDone ? note : nil, dots: dots(p))
            }
            return calendar.date(byAdding: .day, value: 1, to: p.lastDay) == todayKey ? make(.closing) : nil
        }
    }

    /// #170: Entscheidung beim Abschliessen aus der Karte: Feld nur bei erfolgreichem Schreiben leeren.
    static func submitInlineNote(_ text: String, write: (String) -> Bool) -> (clearField: Bool, done: Bool) {
        let ok = write(text)
        return (ok, ok)
    }

    /// Je Tag ein Punkt: erledigt gruen, heute offen blau, sonst (ausgelassen oder kuenftig) neutral.
    private static func dots(_ p: ChallengeProgress) -> [ChallengeTodayItem.Dot] {
        (0..<p.totalDays).map { i in
            guard i < p.dayList.count else { return .neutral }
            let status = p.dayList[i].status
            return status == .open ? .today : status == .skipped ? .neutral : .done
        }
    }

    /// "Startet am Montag, 7. Dezember." in der Sprache von `locale`.
    static func startsOnText(startDay: Date, calendar: Calendar, locale: Locale) -> String {
        let f = DateFormatter()
        f.locale = locale; f.calendar = calendar; f.timeZone = calendar.timeZone
        f.setLocalizedDateFormatFromTemplate("EEEEdMMMM")
        let code = locale.language.languageCode?.identifier ?? "en"
        let bundle = Bundle.main.path(forResource: code, ofType: "lproj").flatMap(Bundle.init(path:)) ?? .main
        return String(format: bundle.localizedString(forKey: "Startet am %@.", value: nil, table: nil),
                      f.string(from: startDay))
    }
}

/// Ueberschrift "Heute" mit einer Karte je Element; ohne Elemente nichts.
struct ChallengeTodaySection: View {
    let items: [ChallengeTodayItem]
    let onOpen: (ChallengeTodayItem) -> Void

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Heute").font(.title3).foregroundStyle(.secondary).padding(.horizontal, 4)
                    .accessibilityIdentifier("challengeTodaySection")
                ForEach(items) { item in ChallengeTodayCard(item: item) { onOpen(item) } }
            }
        }
    }
}

struct ChallengeTodayCard: View {
    let item: ChallengeTodayItem
    let onOpen: () -> Void
    @Environment(\.modelContext) private var modelContext
    @State private var inlineNote = ""
    @State private var saved = false
    @State private var confirmEnd = false

    private var isQuestion: Bool { item.impulse?.kind == .question }

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                header
                switch item.phase {
                case .upcoming:
                    if let text = item.startsOnText { Text(text).accessibilityIdentifier("challengeStartsOn") }
                    if let text = item.description {
                        Text(text).font(.subheadline).italic().foregroundStyle(.secondary).accessibilityIdentifier("challengeDescription")
                    }
                case .running: runningBody
                case .closing:
                    Text("Die \(item.totalDays) Tage sind vorbei. Deine Notizen findest du an den einzelnen Tagen im Kalender.")
                        .foregroundStyle(.secondary).accessibilityIdentifier("challengeClosingText")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("challengeCard_\(item.itemId)")
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text(item.symbol).font(.title2)
            Text(item.title).font(.headline)
            Spacer()
            if item.phase != .closing {
                Text(item.phase == .upcoming ? LocalizedStringKey("\(item.totalDays) Tage")
                     : isQuestion ? LocalizedStringKey("Frage · Tag \(item.day) von \(item.totalDays)")
                     : LocalizedStringKey("Tag \(item.day) von \(item.totalDays)"))
                    .font(.subheadline).foregroundStyle(.secondary).accessibilityIdentifier("challengeDayLabel")
                endMenu
            }
        }
    }

    /// #210: "…" mit genau einem Eintrag; Beenden erst nach der Rueckfrage.
    private var endMenu: some View {
        Menu {
            Button(role: .destructive) { confirmEnd = true } label: { Label("Challenge beenden", systemImage: "nosign") }
        } label: {
            Image(systemName: "ellipsis").font(.system(size: 20)).foregroundStyle(.secondary)
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .accessibilityIdentifier("challengeMenu_\(item.itemId)")
        .confirmationDialog(Text("„\(item.title)“ beenden?"), isPresented: $confirmEnd, titleVisibility: .visible) {
            Button("End", role: .destructive) { ClaudeStore.endChallenge(itemId: item.itemId) }
        } message: {
            Text("Die Karte verschwindet aus „Heute“. Bisherige Tage bleiben im Kalender.")
        }
    }

    @ViewBuilder private var runningBody: some View {
        HStack(spacing: 6) {
            ForEach(Array(item.dots.enumerated()), id: \.offset) { _, dot in
                Circle().fill(dot == .done ? Color.green : dot == .today ? .blue : .gray.opacity(0.4))
                    .frame(width: 8, height: 8)
            }
        }
        .accessibilityElement(children: .ignore).accessibilityIdentifier("challengeDots")
        if let impulse = item.impulse {
            HStack(spacing: 4) {
                Text(verbatim: impulse.moment == .day ? "☀︎" : "☾")
                Text(impulse.moment == .day ? LocalizedStringKey("Tagsüber") : LocalizedStringKey("Abends"))
            }
            .font(.caption).foregroundStyle(.secondary)
            .accessibilityElement(children: .combine).accessibilityIdentifier("challengeMoment")
            Text(impulse.text).accessibilityIdentifier(isQuestion ? "challengeQuestionText" : "challengeImpulseText")
        }
        if item.isDone {
            Button(action: onOpen) {
                Label("Erledigt", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
            }
            .buttonStyle(.plain).accessibilityIdentifier("challengeDoneState")
            if let note = item.todayNote {
                Text(verbatim: "„\(note)“").font(.subheadline).italic().foregroundStyle(.secondary)
                    .accessibilityIdentifier("challengeDoneNote")
            }
        } else if isQuestion {
            TextField("Notiz …", text: $inlineNote).accessibilityIdentifier("challengeInlineNote")
            Button(action: submitInline) { Text("Abschließen").bold() }.buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule).controlSize(.small).accessibilityIdentifier("challengeCompleteButton")
                .sensoryFeedback(.success, trigger: saved)
        } else {
            Button(action: onOpen) { Text("Abschließen").bold() }.buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule).controlSize(.small).accessibilityIdentifier("challengeCompleteButton")
        }
    }

    private func submitInline() {
        let now = Date()
        let result = ChallengeTodayState.submitInlineNote(inlineNote) { note in
            ChallengeEntryWriter(context: modelContext).complete(
                itemId: item.itemId, title: item.title, symbol: item.symbol, startDate: item.startDate,
                days: item.totalDays, day: now, note: note, today: now, calendar: .current)
        }
        if result.clearField { inlineNote = "" }
        if result.done { saved.toggle() }
    }
}
