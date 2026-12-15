//
//  ReminderKartenTextTests.swift
//  LeanHealthTimerTests
//
//  #287: Eine Erinnerung an eine Karte nennt in der Erinnerungsliste ihre echte Bedingung ("an diesem Tag noch kein
//  Eintrag da ist"), nicht "keine Meditation". Alle uebrigen Erinnerungsarten behalten ihren Text (Gegenprobe).
//  Spec: DOCS/specs/bugfix/fix-287-karten-erinnerung-text.md (AC-2, AC-3, AC-4).
//

import XCTest
@testable import Lean_Health_Timer

final class ReminderKartenTextTests: XCTestCase {

    private static let missing = "§fehlt§"
    private static let cardKey = "there is no entry for that day yet"

    // MARK: - Hilfen

    private var appBundle: Bundle { Bundle(for: Tracker.self) }

    /// Text zu `key` in der laufenden Sprache der App; fehlt der Eintrag, kommt ein Merker statt des Schluessels.
    private func appText(_ key: String) -> String {
        appBundle.localizedString(forKey: key, value: Self.missing, table: nil)
    }

    private func langBundle(_ code: String) throws -> Bundle {
        let path = try XCTUnwrap(appBundle.path(forResource: code, ofType: "lproj"), "Sprach-Bundle \(code) fehlt")
        return try XCTUnwrap(Bundle(path: path))
    }

    private let triggerTime = Calendar.current.date(bySettingHour: 21, minute: 30, second: 0, of: Date()) ?? Date()

    private func reminder(hours: Int, days: Set<Weekday>, target: ReminderTarget?, activity: ActivityType = .mindfulness,
                          trackerID: UUID? = nil, trackerName: String? = nil) -> SmartReminder {
        SmartReminder(id: UUID(), title: "Titel", message: "Text", hoursInactive: hours, triggerTime: triggerTime,
                      isEnabled: true, selectedDays: days, activityType: activity, trackerID: trackerID,
                      trackerName: trackerName, target: target)
    }

    private var timeString: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: triggerTime)
    }

    private func expected(days: String, condition: String) -> String {
        String(format: appText("%@ at %@ if %@"), days, timeString, condition)
    }

    private let allDays = Set(Weekday.allCases)

    // MARK: - AC-2: Karte nennt die Karten-Bedingung

    /// Verhalten (AC-2): Taegliche Karten-Erinnerung zeigt die Karten-Bedingung ohne Stundenangabe, bei 1 und 12 Stunden.
    func testKartenErinnerungTaeglichNenntKartenBedingung() {
        let condition = appText(Self.cardKey)
        XCTAssertNotEqual(condition, Self.missing, "Katalogeintrag '\(Self.cardKey)' fehlt")
        for hours in [1, 12] {
            let r = reminder(hours: hours, days: allDays, target: .card(itemId: "claude.schlaf-check"))
            XCTAssertEqual(r.description, expected(days: appText("Daily"), condition: condition), "Rueckblick \(hours) h")
        }
    }

    /// Verhalten (AC-2): Mit einzelnen Wochentagen (Mo, Mi) bleiben Tage und Uhrzeit richtig, die Bedingung ist die der Karte.
    func testKartenErinnerungMitWochentagenNenntKartenBedingung() {
        let condition = appText(Self.cardKey)
        XCTAssertNotEqual(condition, Self.missing, "Katalogeintrag '\(Self.cardKey)' fehlt")
        let days = [appText("Mon"), appText("Wed")].joined(separator: ", ")
        for hours in [1, 12] {
            let r = reminder(hours: hours, days: [.monday, .wednesday], target: .card(itemId: "claude.schlaf-check"))
            XCTAssertEqual(r.description, expected(days: days, condition: condition), "Rueckblick \(hours) h")
        }
    }

    // MARK: - AC-3: Gegenprobe, alle anderen Arten wortgleich wie bisher

    /// Verhalten (AC-3): Meditation, Atemuebung, Workout (mit und ohne Programm), NoAlc und Erinnerung ohne Ziel behalten
    /// ihre Bedingung mit Stundenangabe.
    func testAndereZieleBehaltenIhrenText() {
        let daily = appText("Daily")
        let hourKeys: [(ReminderTarget?, ActivityType, String, String)] = [
            (.meditation, .mindfulness, "no meditation in the last hour", "no meditation in the last %d hours"),
            (.breath(breathId: "claude.zazen-25"), .mindfulness, "no meditation in the last hour", "no meditation in the last %d hours"),
            (.workout(programId: nil), .workout, "no workout in the last hour", "no workout in the last %d hours"),
            (.workout(programId: "claude.kraft-a"), .workout, "no workout in the last hour", "no workout in the last %d hours"),
            (.noalc, .noalc, "no alcohol logged in the last hour", "no alcohol logged in the last %d hours"),
            (nil, .mindfulness, "no meditation in the last hour", "no meditation in the last %d hours")
        ]
        for (target, activity, singular, plural) in hourKeys {
            XCTAssertNotEqual(appText(singular), Self.missing, "Katalogeintrag '\(singular)' fehlt")
            XCTAssertNotEqual(appText(plural), Self.missing, "Katalogeintrag '\(plural)' fehlt")
            let one = reminder(hours: 1, days: allDays, target: target, activity: activity)
            XCTAssertEqual(one.description, expected(days: daily, condition: appText(singular)), "\(String(describing: target)) 1 h")
            let twelve = reminder(hours: 12, days: allDays, target: target, activity: activity)
            XCTAssertEqual(twelve.description, expected(days: daily, condition: String(format: appText(plural), 12)),
                           "\(String(describing: target)) 12 h")
        }
    }

    /// Verhalten (AC-3): Eine Tracker-Erinnerung nennt den Namen des Trackers mit Stundenangabe.
    func testTrackerErinnerungBehaeltIhrenText() {
        let daily = appText("Daily")
        // Der Mehrzahl-Schluessel hat keine deutsche Uebersetzung (bekannt, nicht Teil von #287): Dann zeigt die App den Schluessel.
        let singular = appBundle.localizedString(forKey: "no %@ logged in the last hour", value: nil, table: nil)
        let plural = appBundle.localizedString(forKey: "no %@ logged in the last %d hours", value: nil, table: nil)
        let one = reminder(hours: 1, days: allDays, target: nil, trackerID: UUID(), trackerName: "Wasser")
        XCTAssertEqual(one.description, expected(days: daily, condition: String(format: singular, "Wasser")))
        let twelve = reminder(hours: 12, days: allDays, target: nil, trackerID: UUID(), trackerName: "Wasser")
        XCTAssertEqual(twelve.description, expected(days: daily, condition: String(format: plural, "Wasser", 12)))
    }

    // MARK: - AC-4: Wortlaut je Sprache

    /// Verhalten (AC-4): Die neue Bedingung lautet auf Deutsch "an diesem Tag noch kein Eintrag da ist", auf Englisch
    /// "there is no entry for that day yet".
    func testKartenBedingungWortlautJeSprache() throws {
        let expectedTexts = [("de", "an diesem Tag noch kein Eintrag da ist"), ("en", "there is no entry for that day yet")]
        for (code, expectedText) in expectedTexts {
            let value = try langBundle(code).localizedString(forKey: Self.cardKey, value: Self.missing, table: nil)
            XCTAssertEqual(value, expectedText, "\(code): '\(Self.cardKey)'")
        }
    }
}
