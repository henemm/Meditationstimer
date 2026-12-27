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
    /// #173: Antwortart der Karte (keine, Notiz, Skala 1-5); Karten-Gewohnheiten tragen `trackerID`.
    /// #213: `auto` = Ziel-Tag, fuellt sich aus der Quelle (`goal`), ohne Eintragen.
    enum AnswerKind: Equatable { case none, note, scale, auto }
    typealias Goal = ClaudeChallenge.Impulse.Goal
    var answer: AnswerKind = .none
    var goal: Goal? = nil
    var trackerID: UUID? = nil
    var scaleValue: Int? = nil
    var noteAllowed = true
    /// #175: Stufe und Tag in der Stufe, nur laufend und bei mindestens zwei Stufen.
    var stagePosition: ChallengeStages.Position? = nil
    /// #177: Wochenstand einer Karte mit Rhythmus; nil = taeglich.
    var week: WeekRhythm.Progress? = nil
    /// #379: Zahl der erledigten Tage (`done` oder `madeUp`) fuer den ruhigen Abschluss.
    var doneDays = 0
    /// #380: aeltester ausgelassener, noch nicht gefragter Tag (nur laufend); Nachholen nur bei Impuls-Tagen, nicht bei Ziel-Tagen.
    var missedDay: Date? = nil
    var canMakeUp = false
    var id: String { itemId }
}

enum ChallengeTodayState {
    /// Je Rahmen hoechstens ein Element (vorbereitet, laufend, ruhiger Abschluss), in gespeicherter Reihenfolge.
    static func items(frames: [ClaudeStoredChallenge], entryDaysByItemId: [String: Set<Date>],
                      notesByItemId: [String: [Date: String]], sourceDaysByItemId: [String: Set<Date>] = [:],
                      sourcesLoaded: Bool = true,
                      today: Date, calendar: Calendar, locale: Locale) -> [ChallengeTodayItem] {
        frames.compactMap { frame in
            let id = frame.claude.itemId
            let decisions = frame.decisions(calendar: calendar)   // #380
            guard let p = ChallengeProgress.compute(startDate: frame.startDate, days: frame.days,
                                                    impulseCount: frame.impulses.count, decisions: decisions,
                                                    entryDays: entryDaysByItemId[id] ?? [],
                                                    sourceDays: sourceDaysByItemId[id] ?? [],
                                                    today: today, calendar: calendar) else { return nil }
            let todayKey = calendar.startOfDay(for: today)
            func make(_ phase: ChallengeTodayItem.Phase, isDone: Bool = false, note: String? = nil,
                      dots: [ChallengeTodayItem.Dot] = [], startsOn: String? = nil) -> ChallengeTodayItem {
                let impulse = phase == .running ? p.impulseIndex.map { frame.impulses[$0] } : nil
                return ChallengeTodayItem(itemId: id, title: frame.title, symbol: frame.symbol, startDate: frame.startDate,
                                          description: frame.description, phase: phase, day: p.day,
                                          totalDays: p.totalDays, impulse: impulse, isDone: isDone,
                                          todayNote: note, dots: dots, startsOnText: startsOn,
                                          answer: impulse?.kind == .question ? .note : impulse?.kind == .goal ? .auto : .none,
                                          goal: impulse?.kind == .goal ? impulse?.goal : nil)
            }
            if p.day == 0 {
                return make(.upcoming, startsOn: startsOnText(startDay: p.startDay, calendar: calendar, locale: locale))
            }
            func closing() -> ChallengeTodayItem {   // #379: Abschluss mit Zahl der erledigten Tage
                var item = make(.closing)
                item.doneDays = p.dayList.filter { [.done, .madeUp].contains($0.status) }.count
                return item
            }
            if !p.isFinished {
                let isDone = [.done, .madeUp].contains(p.dayList.last?.status)
                if isDone && p.day == p.totalDays { return closing() }   // #379: letzter Tag erledigt
                let note = notesByItemId[id]?.first { calendar.isDate($0.key, inSameDayAs: todayKey) }?.value
                let position = ChallengeStages.position(stageDays: frame.stageDays, total: p.totalDays, day: p.day)
                var item = make(.running, isDone: isDone, note: isDone ? note : nil, dots: dots(p, stage: position))
                item.stagePosition = position
                // #380: Rahmen mit Ziel-Tagen fragen erst, wenn die Quelle geladen ist (sonst gilt ein erfuellter Ziel-Tag als ausgelassen)
                let waitsForSource = !sourcesLoaded && frame.impulses.contains { $0.kind == .goal }
                if !waitsForSource, let missed = p.oldestUnaskedMissedDay(asked: decisions.asked) {
                    let index = calendar.dateComponents([.day], from: p.startDay, to: missed).day ?? 0
                    item.missedDay = missed
                    item.canMakeUp = !frame.impulses.indices.contains(index) || frame.impulses[index].kind != .goal
                }
                return item
            }
            return calendar.date(byAdding: .day, value: 1, to: p.lastDay) == todayKey ? closing() : nil
        }
    }

    /// #173: Karten der Gewohnheiten von Claude (Frage `card.text`), nach Anzeige-Reihenfolge; Antwort = spaetester Eintrag des Tages.
    /// #177: Mit `rhythm` traegt das Element den Wochenstand; `auto`-Karten zaehlen die Tage aus `sourceDays` (je Claude-itemId).
    static func cardItems(trackers: [Tracker], sourceDays: [String: Set<Date>] = [:], today: Date,
                          calendar: Calendar) -> [ChallengeTodayItem] {
        trackers.filter { $0.isActive && $0.claudeOrigin?.card != nil }
            .sorted(by: TrackerDayEntries.isOrderedBefore).compactMap { t in
                guard let origin = t.claudeOrigin, let card = origin.card else { return nil }
                let latest = t.logs.filter { calendar.isDate($0.timestamp, inSameDayAs: today) }.max { $0.timestamp < $1.timestamp }
                let isScale = card.answer.type == .scale, isAuto = card.answer.type == .auto
                var item = ChallengeTodayItem(
                    itemId: "card-\(origin.itemId)", title: card.text, symbol: t.icon, startDate: "", description: nil,
                    phase: .running, day: 0, totalDays: 0, impulse: nil, isDone: latest != nil,
                    todayNote: ChallengeProgress.normalizedNote(latest?.note), dots: [], startsOnText: nil,
                    answer: isScale ? .scale : isAuto ? .auto : .note, trackerID: t.id, scaleValue: isScale ? latest?.value : nil,
                    noteAllowed: !isScale || card.answer.note != false)
                if let rhythm = card.rhythm {
                    let rule = card.fulfilled?.rule ?? .entered, limit = card.fulfilled?.value
                    let days = isAuto ? sourceDays[origin.itemId] ?? [] : Set(t.logs.filter {
                        WeekRhythm.isFulfilled(rule: rule, value: limit, entryValue: isScale ? $0.value : nil)
                    }.map { calendar.startOfDay(for: $0.timestamp) })
                    item.week = WeekRhythm.progress(fulfilledDays: days, times: rhythm.times, today: today, calendar: calendar)
                }
                return item
            }
    }

    /// #173: Karten-Gewohnheiten stehen unter "Heute", nicht in der Liste.
    static func listTrackers(from trackers: [Tracker]) -> [Tracker] {
        trackers.filter { $0.claudeOrigin?.card == nil }
    }

    /// #170: Entscheidung beim Abschliessen aus der Karte: Feld nur bei erfolgreichem Schreiben leeren.
    static func submitInlineNote(_ text: String, write: (String) -> Bool) -> (clearField: Bool, done: Bool) {
        let ok = write(text)
        return (ok, ok)
    }

    /// Je Tag ein Punkt: erledigt gruen, heute offen blau, sonst (ausgelassen oder kuenftig) neutral.
    /// #175: Mit Stufe nur die Tage der laufenden Stufe.
    private static func dots(_ p: ChallengeProgress, stage: ChallengeStages.Position?) -> [ChallengeTodayItem.Dot] {
        let first = stage.map { min(p.day, p.totalDays) - $0.dayInStage } ?? 0
        return (first..<(first + (stage?.stageLength ?? p.totalDays))).map { i in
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

/// #173: Schreibt die Antwort einer Karten-Gewohnheit: ein Eintrag je Kalendertag, eine neue Antwort ersetzt die alte.
@MainActor
struct CardAnswerWriter {
    let context: ModelContext
    let save: (ModelContext) throws -> Void

    init(context: ModelContext, save: @escaping (ModelContext) throws -> Void = { try $0.save() }) {
        self.context = context
        self.save = save
    }

    /// Skala: `level` 1...5, sonst (auch nil) `false` und nichts geschrieben.
    func answer(tracker: Tracker, level: Int?, note: String?, now: Date, calendar: Calendar = .current) -> Bool {
        guard let level, (1...5).contains(level) else { return false }
        return write(tracker, value: level, note: note, now: now, calendar: calendar)
    }

    func answerNote(tracker: Tracker, note: String?, now: Date, calendar: Calendar = .current) -> Bool {
        write(tracker, value: nil, note: note, now: now, calendar: calendar)
    }

    private func write(_ tracker: Tracker, value: Int?, note: String?, now: Date, calendar: Calendar) -> Bool {
        for log in tracker.logs where calendar.isDate(log.timestamp, inSameDayAs: now) { context.delete(log) }
        _ = TrackerManager.shared.logEntry(for: tracker, value: value, note: ChallengeProgress.normalizedNote(note),
                                           timestamp: now, save: false, in: context)
        do {
            try save(context)
            SmartReminderEngine.shared.scheduleNotifications()   // #178: Karte heute erledigt -> heutige Erinnerung entfaellt
            return true
        } catch {
            context.rollback()
            return false
        }
    }
}

/// #173: Zahlenreihe 1 bis 5; Tippen waehlt nur aus.
private struct CardScaleRow: View {
    @Binding var selection: Int?

    var body: some View {
        HStack(spacing: 8) {
            ForEach(1...5, id: \.self) { n in
                Button { selection = n } label: {
                    Text(verbatim: "\(n)").font(.headline).frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(selection == n ? Color.white : .primary)
                        .background(selection == n ? Color.blue : Color.gray.opacity(0.2), in: Capsule())
                }
                .buttonStyle(.plain).accessibilityIdentifier("checkinScale_\(n)")
                .accessibilityAddTraits(selection == n ? .isSelected : [])
            }
        }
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
    @State private var confirmDelete = false
    @State private var editing = false
    @State private var scaleChoice: Int?

    private var isCard: Bool { item.trackerID != nil }
    private var isQuestion: Bool { item.impulse?.kind == .question }

    /// #213: Ziel-Zeile aus der Quelle des Ziels.
    private func goalLine(_ goal: ChallengeTodayItem.Goal) -> LocalizedStringKey {
        switch goal.source {
        case .meditation: return "\(goal.minutes ?? 0) Minuten Meditation"
        case .workout: return "\(goal.minutes ?? 0) Minuten Workout"
        case .tracker: return "\(goal.trackerName ?? ""): Tag gelungen"
        }
    }

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                header
                switch item.phase {
                case .upcoming:
                    if let text = item.startsOnText { Text(text).accessibilityIdentifier("challengeStartsOn").testProbe(item.startDate) }
                    if let text = item.description {
                        Text(text).font(.subheadline).italic().foregroundStyle(.secondary).accessibilityIdentifier("challengeDescription")
                    }
                case .running: if isCard { cardBody } else { runningBody }
                case .closing: closingBody
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .reminderHighlight(rowId: item.itemId, tab: .tracker)   // #178: Erinnerung an diese Karte rahmt sie
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("challengeCard_\(item.itemId)")
    }

    /// #379: Ruhiger Abschluss "x von y Tagen" (bei allen Tagen mit "– geschafft"), ohne Wertung, ohne Knopf.
    @ViewBuilder private var closingBody: some View {
        Text(item.doneDays == item.totalDays ? LocalizedStringKey("\(item.doneDays) von \(item.totalDays) Tagen – geschafft")
             : LocalizedStringKey("\(item.doneDays) von \(item.totalDays) Tagen"))
            .font(.title2.weight(.semibold)).accessibilityIdentifier("challengeClosingText")
            .testProbe("\(item.doneDays)/\(item.totalDays)")
        Text("Deine Notizen findest du an den einzelnen Tagen im Kalender.")
            .font(.subheadline).foregroundStyle(.secondary)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text(item.symbol).font(.title2).accessibilityIdentifier("challengeSymbol")
            Text(verbatim: item.title).font(.headline).accessibilityIdentifier(isCard ? "challengeQuestionText" : "challengeTitle")
            Spacer()
            if item.phase != .closing {
                if item.week == nil {   // #177: Wochenkarten ohne "täglich"
                    Text(isCard ? LocalizedStringKey("täglich") : item.phase == .upcoming ? LocalizedStringKey("\(item.totalDays) Tage")
                         : dayLabel)
                        .font(.subheadline).foregroundStyle(.secondary).accessibilityIdentifier("challengeDayLabel")
                        .testProbe(dayValue)
                }
                endMenu
            }
        }
    }

    /// "Tag x von y"; #175 mit Stufe "Stufe s von n · Tag d von D" (D = Laenge der laufenden Stufe); an Frage-Tagen mit "Frage · ".
    private var dayLabel: LocalizedStringKey {
        guard let s = item.stagePosition else {
            return isQuestion ? "Frage · Tag \(item.day) von \(item.totalDays)" : "Tag \(item.day) von \(item.totalDays)"
        }
        return isQuestion ? "Frage · Stufe \(s.stage) von \(s.count) · Tag \(s.dayInStage) von \(s.stageLength)"
            : "Stufe \(s.stage) von \(s.count) · Tag \(s.dayInStage) von \(s.stageLength)"
    }

    /// #233: Zahlen von `dayLabel` als Wert der Kennung (nur fuer Tests): "stage/count dayInStage/stageLength", sonst "day/totalDays".
    private var dayValue: String {
        guard let s = item.stagePosition else { return "\(item.day)/\(item.totalDays)" }
        return "\(s.stage)/\(s.count) \(s.dayInStage)/\(s.stageLength)"
    }

    /// #233: Quelle des Ziels als Wert der Ziel-Zeile (nur fuer Tests): "meditation:<Min>", "workout:<Min>", "tracker:<Name>".
    private var goalValue: String {
        guard let g = item.goal else { return "" }
        return g.source == .tracker ? "tracker:\(g.trackerName ?? "")" : "\(g.source.rawValue):\(g.minutes ?? 0)"
    }

    /// #210: "…" mit genau einem Eintrag; Beenden erst nach der Rueckfrage.
    private var endMenu: some View {
        Menu {
            if isCard {   // #173 (PO 2026-12-06): Karten-Gewohnheit loeschen, nicht beenden
                Button(role: .destructive) { confirmDelete = true } label: { Label("Delete", systemImage: "trash") }
                    .accessibilityIdentifier("challengeMenuDelete_\(item.itemId)")   // #229: Kennung statt Text
            } else {
                Button(role: .destructive) { confirmEnd = true } label: { Label("Challenge beenden", systemImage: "nosign") }.accessibilityIdentifier("challengeMenuEnd_\(item.itemId)")
            }
        } label: {
            Image(systemName: "ellipsis").font(.system(size: 20)).foregroundStyle(.secondary)
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)   // #229 AC-13: grau wie der Knopf in TrackerRow, nicht in Akzentfarbe
        .accessibilityIdentifier("challengeMenu_\(item.itemId)")
        .confirmationDialog(Text("„\(item.title)“ beenden?"), isPresented: $confirmEnd, titleVisibility: .visible) {
            Button("End", role: .destructive) { ClaudeStore.endChallenge(itemId: item.itemId) }.accessibilityIdentifier("challengeEndConfirm_\(item.itemId)")
        } message: {
            Text("Die Karte verschwindet aus „Heute“. Bisherige Tage bleiben im Kalender.")
        }
        .confirmationDialog("Delete Tracker?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive, action: deleteCard)
                .accessibilityIdentifier("challengeDeleteConfirm_\(item.itemId)")
            Button("Cancel", role: .cancel) {}
        }
    }

    private func deleteCard() {
        guard let id = item.trackerID,
              let tracker = (try? modelContext.fetch(FetchDescriptor<Tracker>(predicate: #Predicate { $0.id == id })))?.first else { return }
        TrackerManager.shared.deleteTracker(tracker, from: modelContext)
        try? modelContext.save()
        SmartReminderEngine.shared.scheduleNotifications()   // #178: Karte weg -> neu planen
    }

    /// #173: Karte einer Gewohnheit von Claude; Zustand "erledigt" oder Eingabe (Zahl, Notiz, Abschliessen).
    @ViewBuilder private var cardBody: some View {
        if let week = item.week { weekRow(week) }
        if item.week?.reached == true || item.answer == .auto {
            EmptyView()   // #177: Soll erreicht oder fuellt sich selbst: keine Eingabe
        } else if item.isDone && !editing {
            Button(action: beginEditing) {
                if item.answer == .scale {
                    Text("✓ \(item.scaleValue ?? 0) von 5").foregroundStyle(.green)
                } else {
                    Label("Erledigt", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                }
            }
            .buttonStyle(.plain).accessibilityIdentifier("challengeDoneState").testProbe(item.answer == .scale ? "\(item.scaleValue ?? 0)" : "")
            if let note = item.todayNote {
                Text(verbatim: "„\(note)“").font(.subheadline).italic().foregroundStyle(.secondary)
                    .accessibilityIdentifier("challengeDoneNote")
            }
        } else {
            if item.answer == .scale { CardScaleRow(selection: $scaleChoice) }
            if item.noteAllowed { TextField("Notiz …", text: $inlineNote).accessibilityIdentifier("challengeInlineNote") }
            Button(action: submitCard) { Text("Abschließen").bold() }.buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule).controlSize(.small).accessibilityIdentifier("challengeCompleteButton")
                .disabled(item.answer == .scale && scaleChoice == nil).sensoryFeedback(.success, trigger: saved)
        }
    }

    /// #177: sieben Tagespunkte der Woche (gruen erfuellt, blau heute offen, grau ohne Wertung) und "x von y diese Woche".
    private func weekRow(_ week: WeekRhythm.Progress) -> some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                ForEach(Array(week.marks.enumerated()), id: \.offset) { _, mark in
                    Circle().fill(mark == .fulfilled ? Color.green : mark == .todayOpen ? .blue : .gray.opacity(0.4))
                        .frame(width: 8, height: 8)
                }
            }
            .accessibilityElement(children: .ignore).accessibilityIdentifier("challengeWeekDots_\(item.itemId)")
            .testProbe(String(week.marks.map { $0 == .fulfilled ? "x" : $0 == .todayOpen ? "o" : "-" })).probeOnly()
            Text(week.reached ? LocalizedStringKey("✓ \(week.done) von \(week.times) diese Woche")
                 : LocalizedStringKey("\(week.done) von \(week.times) diese Woche"))
                .font(.subheadline).foregroundStyle(week.reached ? Color.green : Color.secondary)
                .accessibilityIdentifier("challengeWeekLine_\(item.itemId)")
                .testProbe("\(week.done)/\(week.times)")
        }
    }

    private func beginEditing() {
        scaleChoice = item.scaleValue
        inlineNote = item.todayNote ?? ""
        editing = true
    }

    private func submitCard() {
        guard let id = item.trackerID,
              let tracker = (try? modelContext.fetch(FetchDescriptor<Tracker>(predicate: #Predicate { $0.id == id })))?.first else { return }
        let writer = CardAnswerWriter(context: modelContext), now = AppClock.now
        let result = ChallengeTodayState.submitInlineNote(inlineNote) { note in
            item.answer == .scale ? writer.answer(tracker: tracker, level: scaleChoice, note: note, now: now)
                : writer.answerNote(tracker: tracker, note: note, now: now)
        }
        if result.clearField { inlineNote = ""; scaleChoice = nil; editing = false }
        if result.done { saved.toggle() }
    }

    /// Tagespunkte ab `start`, hoechstens `count`, in einer Zeile; einzige Stelle fuer Farbe, Groesse und Abstand.
    private func dotLine(from start: Int, count: Int) -> some View {
        let line: [ChallengeTodayItem.Dot] = Array(item.dots.dropFirst(start).prefix(count))
        return HStack(spacing: 6) {
            ForEach(Array(line.enumerated()), id: \.offset) { _, dot in
                Circle().fill(dot == .done ? Color.green : dot == .today ? .blue : .gray.opacity(0.4))
                    .frame(width: 8, height: 8)
            }
        }
    }

    /// #286: Passt der Plan nicht in eine Zeile, stehen die Tage linksbuendig in Zeilen zu 15.
    private var dotLines: some View {
        let starts: [Int] = Array(stride(from: 0, to: item.dots.count, by: 15))
        return VStack(alignment: .leading, spacing: 6) {
            ForEach(starts, id: \.self) { start in dotLine(from: start, count: 15) }
        }
    }

    @ViewBuilder private var runningBody: some View {
        ViewThatFits(in: .horizontal) {
            dotLine(from: 0, count: item.dots.count)
            dotLines
        }
        .accessibilityElement(children: .ignore).accessibilityIdentifier("challengeDots")   // #233: Wert je Tag x/o/-
        .testProbe(String(item.dots.map { $0 == .done ? "x" : $0 == .today ? "o" : "-" })).probeOnly()
        if let missed = item.missedDay { missedQuestion(missed) }
        if let goal = item.goal {
            Text(goalLine(goal)).accessibilityIdentifier("challengeGoalLine_\(item.itemId)").testProbe(goalValue)
            Text("füllt sich von selbst").font(.subheadline).foregroundStyle(.secondary)
                .accessibilityIdentifier("challengeAutoLabel_\(item.itemId)")
        } else if let impulse = item.impulse {
            HStack(spacing: 4) {
                Text(verbatim: impulse.moment == .day ? "☀︎" : "☾").accessibilityHidden(true)
                Text(impulse.moment == .day ? LocalizedStringKey("Tagsüber") : LocalizedStringKey("Abends"))
            }
            .font(.caption).foregroundStyle(.secondary)
            .accessibilityElement(children: .combine).accessibilityIdentifier("challengeMoment")
            .testProbe(impulse.moment == .day ? "day" : "evening")
            Text(impulse.text).accessibilityIdentifier(isQuestion ? "challengeQuestionText" : "challengeImpulseText")
        }
        if item.isDone {
            Button(action: item.answer == .auto ? {} : onOpen) {   // #213: Ziel-Tag ohne Eintragen
                Label("Erledigt", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
            }
            .buttonStyle(.plain).accessibilityIdentifier("challengeDoneState")
            if let note = item.todayNote {
                Text(verbatim: "„\(note)“").font(.subheadline).italic().foregroundStyle(.secondary)
                    .accessibilityIdentifier("challengeDoneNote")
            }
        } else if item.answer == .auto {
            EmptyView()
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

    /// #380 (Variante A): Frage zum aeltesten ausgelassenen Tag mit drei Antworten, bis zur Antwort.
    private func missedQuestion(_ missed: Date) -> some View {
        let cal = Calendar.current
        let number = ChallengeProgress.startDay(from: item.startDate, calendar: cal)
            .map { (cal.dateComponents([.day], from: $0, to: missed).day ?? 0) + 1 } ?? 0
        return VStack(alignment: .leading, spacing: 8) {
            Text("Tag \(number) ist ausgefallen. Was möchtest du tun?").font(.subheadline)
            if item.canMakeUp { missedButton("Nachholen", .makeUp, "makeUp", missed) }
            missedButton("Um einen Tag verlängern", .extend, "extend", missed)
            missedButton("So lassen", .leave, "leave", missed)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("challengeMissed_\(item.itemId)")
    }

    private func missedButton(_ title: LocalizedStringKey, _ answer: ClaudeStore.MissedDayAnswer, _ key: String,
                              _ missed: Date) -> some View {
        Button(title) {
            ClaudeStore.answerMissedDay(itemId: item.itemId, day: missed, answer: answer,
                                        writer: ChallengeEntryWriter(context: modelContext))
        }
        .buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.small)
        .accessibilityIdentifier("challengeMissed.\(key)_\(item.itemId)")
    }

    private func submitInline() {
        let now = AppClock.now
        let result = ChallengeTodayState.submitInlineNote(inlineNote) { note in
            ChallengeEntryWriter(context: modelContext).complete(
                itemId: item.itemId, title: item.title, symbol: item.symbol, startDate: item.startDate,
                days: item.totalDays, day: now, note: note, today: now, calendar: .current)
        }
        if result.clearField { inlineNote = "" }
        if result.done { saved.toggle() }
    }
}
