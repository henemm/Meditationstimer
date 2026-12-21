//
//  Reminder342NachtragTests.swift
//  LeanHealthTimerTests
//
//  #342 Nachtrag F001: Eine Claude-Erinnerung ohne Ziel faellt nach einer Meditation nicht weg (AC-21) und nennt in der
//  Liste keine Bedingung (AC-22). Eigene ungekoppelte Erinnerungen und Erinnerungen mit Ziel bleiben wie bisher.
//  Spec: DOCS/specs/features/feature-342-1-erinnerung-ohne-ziel.md (AC-21, AC-22).
//

import XCTest
@testable import Lean_Health_Timer

final class Reminder342NachtragTests: XCTestCase {

    private let cal = Calendar.current

    private func at(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    private func origin() -> ClaudeOrigin {
        ClaudeOrigin(itemId: "claude.ohne-ziel", revision: 1, why: "Test", packageId: nil, packageName: nil,
                     deliveredAt: Date(timeIntervalSince1970: 0))
    }

    private func reminder(claude: Bool, target: ReminderTarget? = nil, hour: Int = 7) -> SmartReminder {
        let trigger = cal.date(bySettingHour: hour, minute: 0, second: 0, of: at(2027, 1, 11, 12))!
        var r = SmartReminder(id: UUID(), title: "Titel", message: "Text", hoursInactive: 12, triggerTime: trigger,
                              isEnabled: true, selectedDays: Set(Weekday.allCases), activityType: .mindfulness)
        r.target = target
        if claude { r.claude = origin() }
        return r
    }

    private func makeEngine(_ reminders: [SmartReminder], now: Date) throws -> SmartReminderEngine {
        let suite = "reminder-342-nachtrag-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defaults.set(try JSONEncoder().encode(reminders), forKey: "smartReminders")
        return SmartReminderEngine(nowProvider: { now }, defaults: defaults, notificationCenter: NotificationCenter(),
                                   contextProvider: { ReminderPlanContext() })
    }

    // MARK: - AC-21

    /// Verhalten: Nach einer Meditation (Montag 22:30, naechste Ausloesung Dienstag 07:00 im 24-h-Fenster) bleibt die
    /// Claude-Erinnerung ohne Ziel wiederholend und ungestrichen; die eigene ungekoppelte wird wie bisher gestrichen
    /// (Einmal-Anfrage auf die Folgewoche).
    func test_claudeErinnerungOhneZielBleibtNachMeditationUngestrichen() throws {
        let now = at(2027, 1, 11, 23)
        let claude = reminder(claude: true)
        let eigene = reminder(claude: false)
        let engine = try makeEngine([claude, eigene], now: now)

        engine.cancelMatchingReminders(for: .mindfulness, completedAt: at(2027, 1, 11, 22, 30))

        let claudeDienstag = engine.lastPlannedRequests.filter { $0.reminderId == claude.id && $0.weekday == .tuesday }
        XCTAssertEqual(claudeDienstag.count, 1, "genau eine Anfrage am Dienstag: \(claudeDienstag)")
        XCTAssertNil(claudeDienstag.first?.oneShotDate, "Claude-Erinnerung ohne Ziel bleibt wiederholend, nicht gestrichen")
    }

    /// Verhalten (Gegenprobe): Die eigene ungekoppelte Erinnerung derselben Art wird weiter gestrichen.
    func test_eigeneErinnerungWirdNachMeditationWieBisherGestrichen() throws {
        let now = at(2027, 1, 11, 23)
        let eigene = reminder(claude: false)
        let engine = try makeEngine([eigene], now: now)

        engine.cancelMatchingReminders(for: .mindfulness, completedAt: at(2027, 1, 11, 22, 30))

        let dienstag = engine.lastPlannedRequests.filter { $0.reminderId == eigene.id && $0.weekday == .tuesday }
        XCTAssertEqual(dienstag.count, 1)
        XCTAssertEqual(dienstag.first?.oneShotDate, at(2027, 1, 19, 7), "eigene Erinnerung: Folgewoche statt Dienstag morgen")
    }

    // MARK: - AC-22

    private func erwartetOhneBedingung(_ r: SmartReminder) -> String {
        let f = DateFormatter()
        f.timeStyle = .short
        let zeit = f.string(from: r.triggerTime)
        let tage = NSLocalizedString("Daily", comment: "")
        return String(format: NSLocalizedString("%@ at %@", comment: ""), tage, zeit)
    }

    private var bedingungMeditation12: String {
        String(format: NSLocalizedString("no meditation in the last %d hours", comment: ""), 12)
    }

    /// Verhalten: Der Listentext einer Claude-Erinnerung ohne Ziel nennt Tage und Uhrzeit, aber keine Bedingung.
    func test_claudeErinnerungOhneZielZeigtTextOhneBedingung() {
        let r = reminder(claude: true, hour: 8)
        let text = r.description
        XCTAssertFalse(text.contains(bedingungMeditation12), "keine Bedingung im Text: \(text)")
        XCTAssertEqual(text, erwartetOhneBedingung(r), "Text = Tage und Uhrzeit ohne Bedingung")
    }

    /// Verhalten (Gegenprobe): Eigene ungekoppelte Erinnerung behaelt die Bedingung.
    func test_eigeneErinnerungBehaeltBedingung() {
        let r = reminder(claude: false, hour: 8)
        XCTAssertTrue(r.description.contains(bedingungMeditation12), "Bedingung bleibt: \(r.description)")
    }

    /// Verhalten (Gegenprobe): Claude-Erinnerung mit Ziel behaelt die Bedingung.
    func test_claudeErinnerungMitZielBehaeltBedingung() {
        let r = reminder(claude: true, target: .meditation, hour: 8)
        XCTAssertTrue(r.description.contains(bedingungMeditation12), "Bedingung bleibt: \(r.description)")
    }

    // MARK: - AC-23 (Nachtrag 2): Umstellen im Editor wirkt wieder wie bisher

    private let suiteKey = "smartReminders"

    private func makeEngineMitSpeicher(_ reminders: [SmartReminder], now: Date) throws -> (SmartReminderEngine, UserDefaults) {
        let suite = "reminder-342-nachtrag2-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defaults.set(try JSONEncoder().encode(reminders), forKey: suiteKey)
        let engine = SmartReminderEngine(nowProvider: { now }, defaults: defaults, notificationCenter: NotificationCenter(),
                                         contextProvider: { ReminderPlanContext() })
        return (engine, defaults)
    }

    private func gespeichert(_ id: UUID, _ defaults: UserDefaults) throws -> SmartReminder {
        let data = try XCTUnwrap(defaults.data(forKey: suiteKey), "nichts gespeichert")
        let all = try JSONDecoder().decode([SmartReminder].self, from: data)
        return try XCTUnwrap(all.first { $0.id == id }, "Erinnerung nicht gespeichert")
    }

    /// Bildet den Editor nach: Kopie, Art setzen, Ziel aus `targetAfterEdit`, speichern ueber die Engine.
    private func umstellen(_ engine: SmartReminderEngine, _ defaults: UserDefaults, _ id: UUID, auf art: ActivityType,
                           now: Date) throws -> SmartReminder {
        let original = try gespeichert(id, defaults)
        var kopie = original
        kopie.activityType = art
        kopie.target = SmartReminder.targetAfterEdit(original: original, selectedSource: .activity(art))
        engine.updateReminder(kopie, now: now)
        return try gespeichert(id, defaults)
    }

    private func bedingung(_ art: ActivityType) -> String {
        switch art {
        case .mindfulness: return String(format: NSLocalizedString("no meditation in the last %d hours", comment: ""), 12)
        case .workout: return String(format: NSLocalizedString("no workout in the last %d hours", comment: ""), 12)
        case .noalc: return String(format: NSLocalizedString("no alcohol logged in the last %d hours", comment: ""), 12)
        }
    }

    private func zielTyp(_ art: ActivityType) -> String {
        switch art {
        case .mindfulness: return "meditation"
        case .workout: return "workout"
        case .noalc: return "noalc"
        }
    }

    private func abschrift(_ r: SmartReminder) -> [String: Any]? {
        ReminderTranscript.items([r], known: ReminderTranscript.Known(programs: [], breaths: [], trackers: []),
                                 calendar: cal).first
    }

    /// Streichen, Listentext und Abschrift der Erinnerung fuer die neue Art (Aktivitaet im Rueckblick: Mo 22:30, jetzt 23:00).
    private func pruefeWieBisher(_ engine: SmartReminderEngine, _ r: SmartReminder, art: ActivityType,
                                 file: StaticString = #filePath, line: UInt = #line) {
        engine.cancelMatchingReminders(for: art, completedAt: at(2027, 1, 11, 22, 30))
        let dienstag = engine.lastPlannedRequests.filter { $0.reminderId == r.id && $0.weekday == .tuesday }
        XCTAssertEqual(dienstag.count, 1, "genau eine Anfrage am Dienstag: \(dienstag)", file: file, line: line)
        XCTAssertEqual(dienstag.first?.oneShotDate, at(2027, 1, 19, 7),
                       "gestrichen: Einmal-Anfrage auf die Folgewoche", file: file, line: line)
        XCTAssertTrue(r.description.contains(bedingung(art)), "Listentext nennt Bedingung: \(r.description)", file: file, line: line)
        let item = abschrift(r)
        let ziel = item?["target"] as? [String: Any]
        XCTAssertEqual(ziel?["type"] as? String, zielTyp(art), "Abschrift: target der neuen Art: \(String(describing: item))",
                       file: file, line: line)
        XCTAssertEqual(item?["lookbackHours"] as? Int, 12, "Abschrift: lookbackHours", file: file, line: line)
    }

    private let montagNacht = Calendar.current.date(from: DateComponents(year: 2027, month: 1, day: 11, hour: 23))!

    /// Verhalten: Ungekoppelte Claude-Erinnerung im Editor auf Workout umgestellt: wirkt wie eine Workout-Erinnerung.
    func test_ungekoppeltAufWorkoutUmgestelltWirktWieBisher() throws {
        let start = reminder(claude: true)
        let (engine, d) = try makeEngineMitSpeicher([start], now: montagNacht)
        let r = try umstellen(engine, d, start.id, auf: .workout, now: montagNacht)
        pruefeWieBisher(engine, r, art: .workout)
    }

    /// Verhalten: Claude-Erinnerung mit Ziel (Meditation) im Editor auf Workout umgestellt: Ziel entfaellt, Art-Bedingung gilt.
    func test_mitZielAufWorkoutUmgestelltWirktWieBisher() throws {
        let start = reminder(claude: true, target: .meditation)
        let (engine, d) = try makeEngineMitSpeicher([start], now: montagNacht)
        let r = try umstellen(engine, d, start.id, auf: .workout, now: montagNacht)
        XCTAssertNil(r.target, "Aufbau: Ziel entfaellt beim Artwechsel")
        pruefeWieBisher(engine, r, art: .workout)
    }

    /// Verhalten: Ungekoppelte Claude-Erinnerung auf NoAlc umgestellt.
    func test_ungekoppeltAufNoAlcUmgestelltWirktWieBisher() throws {
        let start = reminder(claude: true)
        let (engine, d) = try makeEngineMitSpeicher([start], now: montagNacht)
        let r = try umstellen(engine, d, start.id, auf: .noalc, now: montagNacht)
        pruefeWieBisher(engine, r, art: .noalc)
    }

    /// Verhalten: Claude-Erinnerung mit Workout-Ziel auf Meditation umgestellt.
    func test_workoutZielAufMeditationUmgestelltWirktWieBisher() throws {
        var start = reminder(claude: true, target: .workout(programId: nil))
        start.activityType = .workout
        let (engine, d) = try makeEngineMitSpeicher([start], now: montagNacht)
        let r = try umstellen(engine, d, start.id, auf: .mindfulness, now: montagNacht)
        XCTAssertEqual(r.target, .meditation, "Wechsel auf Meditation: Ziel Meditation, sonst nicht von ungekoppelt zu unterscheiden")
        pruefeWieBisher(engine, r, art: .mindfulness)
    }

    /// Verhalten: Ungekoppelt -> Workout -> Meditation (zweimal umgestellt): wirkt als Meditations-Erinnerung.
    func test_ungekoppeltUeberWorkoutAufMeditationWirktWieBisher() throws {
        let start = reminder(claude: true)
        let (engine, d) = try makeEngineMitSpeicher([start], now: montagNacht)
        _ = try umstellen(engine, d, start.id, auf: .workout, now: montagNacht)
        let r = try umstellen(engine, d, start.id, auf: .mindfulness, now: montagNacht)
        pruefeWieBisher(engine, r, art: .mindfulness)
    }

    /// Verhalten: Vor dieser Fassung umgestellt (claude, kein Ziel, Art Workout direkt gespeichert): wirkt als Workout-Erinnerung.
    func test_vorDieserFassungUmgestelltWirktAlsWorkoutErinnerung() throws {
        var start = reminder(claude: true)
        start.activityType = .workout
        let (engine, d) = try makeEngineMitSpeicher([start], now: montagNacht)
        let r = try gespeichert(start.id, d)
        XCTAssertNil(r.target, "Aufbau: kein Ziel")
        pruefeWieBisher(engine, r, art: .workout)
    }

    /// Verhalten (Gegenprobe): Ungekoppelt, nur Titel und Uhrzeit geaendert: bleibt ungekoppelt (nicht streichen, kein
    /// Bedingungstext, Abschrift ohne target).
    func test_ungekoppeltNurTitelUndUhrzeitGeaendertBleibtUngekoppelt() throws {
        let start = reminder(claude: true)
        let (engine, d) = try makeEngineMitSpeicher([start], now: montagNacht)
        var kopie = try gespeichert(start.id, d)
        kopie.title = "Neuer Titel"
        kopie.triggerTime = at(2027, 1, 11, 7, 30)
        kopie.target = SmartReminder.targetAfterEdit(original: start, selectedSource: .activity(kopie.activityType))
        engine.updateReminder(kopie, now: montagNacht)
        let r = try gespeichert(start.id, d)

        XCTAssertNil(r.target, "kein Ziel")
        engine.cancelMatchingReminders(for: .mindfulness, completedAt: at(2027, 1, 11, 22, 30))
        let dienstag = engine.lastPlannedRequests.filter { $0.reminderId == r.id && $0.weekday == .tuesday }
        XCTAssertEqual(dienstag.count, 1, "\(dienstag)")
        XCTAssertNil(dienstag.first?.oneShotDate, "kein Streichen")
        XCTAssertEqual(r.description, erwartetOhneBedingung(r), "kein Bedingungstext: \(r.description)")
        let item = abschrift(r)
        XCTAssertNotNil(item, "Abschrift vorhanden")
        XCTAssertNil(item?["target"], "Abschrift ohne target")
        XCTAssertNil(item?["lookbackHours"], "Abschrift ohne lookbackHours")
    }
}
