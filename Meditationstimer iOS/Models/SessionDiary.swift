//
//  SessionDiary.swift
//  Meditationstimer
//
//  #49: Lokales Tagebuch der Einheiten (90 Tage, hoechstens 1000 Eintraege) und
//  Rueckmeldung "Passte das Programm?". Datenbasis fuer den Rueckblick an Claude (#59).
//  Speicher: Codable-JSON in UserDefaults, Schluessel `sessionDiary`.
//

import Foundation
import SwiftUI

struct SessionDiaryEntry: Codable, Sendable, Equatable, Identifiable {
    enum Kind: String, Codable, Sendable { case meditation, workout, breath }
    enum Rating: String, Codable, Sendable, CaseIterable { case tooEasy = "too_easy", right, tooHard = "too_hard" }
    /// #395: Antwort auf "Hat er dich getragen?" nach einer Meditation mit Satz.
    enum Carried: String, Codable, Sendable, CaseIterable { case yes, partly, barely }

    var id: UUID
    var startedAt: Date
    var kind: Kind
    var programId: String?
    var durationSeconds: Int
    var completed: Bool
    var rating: Rating?
    var note: String?
    /// #163: gehaltene Sekunden je "Halten bis Tippen" in Reihenfolge; nil ohne Halten.
    var holdSeconds: [Int]?
    /// #395: Satz der offenen Meditation (eingefroren beim Start); nil ohne Satz.
    var intention: String?
    /// #395: Rueckblick zum Satz; nil = nicht beantwortet.
    var carried: Carried?
}

struct SessionDiary {
    static let key = "sessionDiary"
    static let didChange = Notification.Name("sessionDiaryDidChange")
    private let defaults: UserDefaults
    private let now: () -> Date

    init(defaults: UserDefaults = .standard, now: @escaping () -> Date = Date.init) {
        self.defaults = defaults
        self.now = now
    }

    /// Alle Eintraege, neueste zuletzt; nicht lesbarer Inhalt ergibt eine leere Liste.
    func entries() -> [SessionDiaryEntry] {
        guard let data = defaults.data(forKey: Self.key),
              let list = try? JSONDecoder().decode([SessionDiaryEntry].self, from: data) else { return [] }
        return list
    }

    /// Haengt eine Einheit an (Dedupe ueber Art und Beginn) und bereinigt nach Alter und Anzahl.
    @discardableResult
    func record(kind: SessionDiaryEntry.Kind, programId: String?, startedAt: Date,
                durationSeconds: Int, completed: Bool, holdSeconds: [Int] = [], intention: String? = nil) -> UUID {
        var list = entries()
        if let existing = list.first(where: { $0.kind == kind && $0.startedAt == startedAt }) { return existing.id }
        let entry = SessionDiaryEntry(id: UUID(), startedAt: startedAt, kind: kind, programId: programId,
                                      durationSeconds: min(max(durationSeconds, 0), 86_400), completed: completed,
                                      holdSeconds: holdSeconds.isEmpty ? nil : holdSeconds.map { max($0, 0) },
                                      intention: kind == .meditation ? IntroText.normalized(intention ?? "") : nil)
        list.append(entry)
        let cutoff = now().addingTimeInterval(-90 * 86_400)
        list = list.filter { $0.startedAt >= cutoff }.sorted { $0.startedAt < $1.startedAt }
        save(Array(list.suffix(1000)))
        return entry.id
    }

    /// #178: Sitzung mit dieser Kennung im Zeitraum (Beginn eingeschlossen, Ende ausgeschlossen)?
    func hasSession(programId: String, in interval: DateInterval) -> Bool {
        Self.contains(entries(), programId: programId, in: interval)
    }

    static func contains(_ list: [SessionDiaryEntry], programId: String, in interval: DateInterval) -> Bool {
        list.contains { $0.programId == programId && $0.startedAt >= interval.start && $0.startedAt < interval.end }
    }

    /// #178 Seed `UITEST_SEED_ITEM`: Sitzung des Inhalts `itemId` ueber denselben Schreibweg wie AtemView/WorkoutProgramsView;
    /// unbekannter Inhalt schreibt nichts.
    @discardableResult
    func recordSeed(itemId: String, presets: [AtemView.Preset], sets: [WorkoutSet], now: Date) -> SessionDiaryEntry? {
        let isBreath = presets.contains { Self.programId(claudeItemId: $0.claude?.itemId, uuid: $0.id) == itemId }
        guard isBreath || sets.contains(where: { Self.programId(claudeItemId: $0.claude?.itemId, uuid: $0.id) == itemId })
        else { return nil }
        let id = record(kind: isBreath ? .breath : .workout, programId: itemId, startedAt: now, durationSeconds: 60, completed: true)
        return entries().first { $0.id == id }
    }

    /// Bewertung und Notiz setzen; nur fuer Workouts, unbekannte `id` bleibt wirkungslos.
    func setFeedback(id: UUID, rating: SessionDiaryEntry.Rating?, note: String?) {
        var list = entries()
        guard let i = list.firstIndex(where: { $0.id == id }), list[i].kind == .workout else { return }
        list[i].rating = rating
        list[i].note = Self.cleanNote(note)
        save(list)
    }

    /// #395: Rueckblick zum Satz (Antwort und Notiz, Notiz bereinigt wie beim Workout); nur fuer Meditationen,
    /// unbekannte `id` bleibt wirkungslos.
    func setReflection(id: UUID, carried: SessionDiaryEntry.Carried?, note: String?) {
        var list = entries()
        guard let i = list.firstIndex(where: { $0.id == id }), list[i].kind == .meditation else { return }
        list[i].carried = carried
        list[i].note = Self.cleanNote(note)
        save(list)
    }

    /// Speichern im Anstrengungs-Blatt: ohne Bewertung wird keine Rueckmeldung gespeichert.
    static func saveFeedback(id: UUID?, rating: SessionDiaryEntry.Rating?, note: String) {
        guard let id, let rating else { return }
        SessionDiary().setFeedback(id: id, rating: rating, note: note)
    }

    /// Kennung wie `TranscriptBuilder.meta`: Claude-Kennung, sonst `own.` plus UUID klein.
    static func programId(claudeItemId: String?, uuid: UUID) -> String {
        claudeItemId ?? "own." + uuid.uuidString.lowercased()
    }

    static func cleanNote(_ note: String?) -> String? {
        guard let note else { return nil }
        let oneLine = String(note.map { $0.isNewline || $0 == "\t" ? " " : $0 })
        let trimmed = String(oneLine.trimmingCharacters(in: .whitespaces).prefix(200))
        return trimmed.isEmpty ? nil : trimmed
    }

    private func save(_ list: [SessionDiaryEntry]) {
        guard let data = try? JSONEncoder().encode(list) else { return }
        defaults.set(data, forKey: Self.key)
        NotificationCenter.default.post(name: Self.didChange, object: nil)
    }
}

/// Rueckmeldeblock unter dem Anstrengungs-Regler (Workout-Wege, #49).
struct SessionFeedbackSection: View {
    @Binding var rating: SessionDiaryEntry.Rating?
    @Binding var note: String

    var body: some View {
        VStack(spacing: 12) {
            Divider().padding(.horizontal, 32)
            Text(NSLocalizedString("Did the workout fit?", comment: "Workout feedback prompt"))
                .font(.headline)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("feedback.fitQuestion")  // #253
            HStack(spacing: 8) {
                ForEach(SessionDiaryEntry.Rating.allCases, id: \.self) { option in
                    Button { rating = rating == option ? nil : option } label: {
                        Text(Self.title(option))
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(rating == option ? Color.orange : Color.secondary.opacity(0.15))
                            .foregroundStyle(rating == option ? Color.white : Color.primary)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("feedbackRating.\(option.rawValue)")
                    .accessibilityAddTraits(rating == option ? .isSelected : [])
                }
            }
            .padding(.horizontal, 32)
            TextField(NSLocalizedString("One sentence (optional)", comment: "Workout feedback note"), text: $note)
                .textFieldStyle(.roundedBorder)
                .onChange(of: note) { _, value in if value.count > 200 { note = String(value.prefix(200)) } }
                .accessibilityIdentifier("feedbackNote")
                .padding(.horizontal, 32)
        }
    }

    private static func title(_ rating: SessionDiaryEntry.Rating) -> String {
        switch rating {
        case .tooEasy: return NSLocalizedString("Too easy", comment: "Workout feedback option")
        case .right: return NSLocalizedString("Just right", comment: "Workout feedback option")
        case .tooHard: return NSLocalizedString("Too hard", comment: "Workout feedback option")
        }
    }
}

#if DEBUG
/// UI-Test-Anzeige (nur DEBUG, Startargument `uitest-diary-readout`): juengster Eintrag in einer Zeile.
struct SessionDiaryReadout: View {
    @State private var text = SessionDiaryReadout.line()

    var body: some View {
        Text(text)
            .font(.system(size: 2))
            .opacity(0.02)
            .accessibilityIdentifier("diaryReadout")
            .accessibilityLabel(text)
            .onReceive(NotificationCenter.default.publisher(for: SessionDiary.didChange)) { _ in text = Self.line() }
    }

    static func line() -> String {
        let list = SessionDiary().entries()
        guard let e = list.last else { return "count=0;kind=-;programId=-;completed=-;rating=-;note=-;intention=-;carried=-" }
        return "count=\(list.count);kind=\(e.kind.rawValue);programId=\(e.programId ?? "-");"
            + "completed=\(e.completed ? 1 : 0);rating=\(e.rating?.rawValue ?? "-");note=\(e.note ?? "-");"
            + "intention=\(e.intention ?? "-");carried=\(e.carried?.rawValue ?? "-")"
    }
}
#endif
