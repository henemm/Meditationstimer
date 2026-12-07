//
//  ReminderS10Support.swift
//  LeanHealthTimerTests
//
//  #178 (S10/11, Epic #160): gemeinsame Hilfen der Unit-Tests zu "Erinnerung an jedem Inhalt".
//  Laedt Lieferungen aus `Contracts/deliveries/{valid,invalid,vertrag}/` relativ zu dieser Datei und baut feste
//  Zeitpunkte (eingespeiste Uhr `now`). Spec: DOCS/specs/features/feature-178-erinnerung.md.
//

import XCTest
@testable import Lean_Health_Timer

enum S10 {
    typealias Json = [String: Any]

    /// `Contracts/deliveries` im Repo, relativ zu dieser Datei.
    static let deliveriesDir: URL = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent()
        .appendingPathComponent("../Contracts/deliveries").standardized

    // MARK: - Dateien

    /// Ganze Beispieldatei (z. B. `valid/reminder-zazen-25.json` oder `vertrag/s10-zazen-25-erinnerung.json`).
    static func root(_ relativePath: String) throws -> Json {
        let data = try Data(contentsOf: deliveriesDir.appendingPathComponent(relativePath))
        return try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? Json, "\(relativePath): kein JSON-Objekt")
    }

    /// Der Umschlag `delivery` der Datei.
    static func deliveryJSON(_ relativePath: String) throws -> Json {
        try XCTUnwrap(try root(relativePath)["delivery"] as? Json, "\(relativePath): Feld `delivery` fehlt")
    }

    /// Der Umschlag als Lesemodell der App.
    static func delivery(_ relativePath: String) throws -> ClaudeDelivery {
        try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: try deliveryJSON(relativePath)))
    }

    /// Erstes Item der Art `reminder` im Umschlag (Rohform), um erwartete Werte aus der Lieferung selbst zu lesen.
    static func reminderItemJSON(_ relativePath: String) throws -> Json {
        let items = try XCTUnwrap(try deliveryJSON(relativePath)["items"] as? [Json], "\(relativePath): `items` fehlt")
        return try XCTUnwrap(items.first { $0["kind"] as? String == "reminder" }, "\(relativePath): keine Erinnerung")
    }

    static func reminders(_ d: ClaudeDelivery) -> [ClaudeReminder] {
        d.items.compactMap { if case .reminder(let r) = $0 { return r } else { return nil } }
    }

    // MARK: - Anwenden

    static func empty() -> ClaudeApplyState { ClaudeApplyState(sets: [], presets: [], exercises: [], log: []) }

    /// Wendet die Lieferung der Datei an und erwartet `.applied`.
    static func applied(_ relativePath: String, to state: ClaudeApplyState = empty(), now: Date,
                        file: StaticString = #filePath, line: UInt = #line) throws -> ClaudeApplyState {
        let d = try delivery(relativePath)
        let (next, result) = Lean_Health_Timer.apply(d, to: state, lastSnapshotAt: nil, now: now)
        XCTAssertEqual(result, .applied, "\(relativePath) wird nicht angenommen", file: file, line: line)
        return next
    }

    /// Die Claude-Erinnerung der Datei nach dem Anwenden (einzige Erinnerung im Zustand).
    static func appliedReminder(_ relativePath: String, now: Date,
                                file: StaticString = #filePath, line: UInt = #line) throws -> (ClaudeApplyState, SmartReminder) {
        let state = try applied(relativePath, now: now, file: file, line: line)
        let itemId = try XCTUnwrap(try reminderItemJSON(relativePath)["itemId"] as? String)
        let r = try XCTUnwrap(state.reminders.first { $0.claude?.itemId == itemId }, "\(relativePath): Erinnerung fehlt",
                              file: file, line: line)
        return (state, r)
    }

    // MARK: - Zeit

    static let calendar = Calendar.current

    static func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, _ min: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    /// Montag, 7.12.2026, 12:00 Ortszeit.
    static var monday: Date { date(2026, 12, 7) }

    static func weekday(of date: Date) -> Weekday {
        let n = calendar.component(.weekday, from: date)
        return Weekday.allCases.first { $0.calendarWeekday == n }!
    }

    /// Erster Tag ab `start` (einschliesslich), dessen Wochentag in `days` liegt; Uhrzeit hh:mm.
    static func firstDay(in days: Set<Weekday>, from start: Date = monday, hour: Int, minute: Int = 0) -> Date {
        var day = calendar.startOfDay(for: start)
        for _ in 0..<7 where !days.contains(weekday(of: day)) {
            day = calendar.date(byAdding: .day, value: 1, to: day)!
        }
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day)!
    }

    static func hourMinute(_ date: Date) -> (Int, Int) {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? -1, c.minute ?? -1)
    }

    /// "HH:mm" der Lieferung als (Stunde, Minute).
    static func parseTime(_ text: String) -> (Int, Int) {
        let p = text.split(separator: ":").compactMap { Int($0) }
        return (p.first ?? -1, p.count > 1 ? p[1] : -1)
    }

    static func weekdays(_ raw: Any?) -> Set<Weekday> {
        Set(((raw as? [String]) ?? []).compactMap { Weekday(rawValue: $0) })
    }

    // MARK: - Tagebuch

    static func diaryEntry(_ programId: String?, at startedAt: Date, kind: SessionDiaryEntry.Kind = .breath) -> SessionDiaryEntry {
        SessionDiaryEntry(id: UUID(), startedAt: startedAt, kind: kind, programId: programId,
                          durationSeconds: 1500, completed: true)
    }

    /// Eigene, leere UserDefaults-Ablage fuer ein Tagebuch im Test.
    static func isolatedDefaults(_ name: String = UUID().uuidString) -> UserDefaults {
        let suite = "s10-tests-\(name)"
        let d = UserDefaults(suiteName: suite)!
        d.removePersistentDomain(forName: suite)
        return d
    }
}
