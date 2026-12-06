//
//  ChallengeSourceTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #213 (S8, AC-2 bis AC-4): Welche Tage einer Ziel-Challenge die Quelle schon erfuellt.
//  Spec: DOCS/specs/features/feature-213-karte-quelle.md, Entscheidungen 4 bis 6.
//
//  VERBINDLICHE SIGNATUR (vom QA-Writer festgelegt; reine Funktion, nur Foundation, in Services/ChallengeProgress.swift):
//
//  enum ChallengeSource {
//      /// Minuten eines Kalendertags aus app-eigenen Sitzungen (Summe aller Sitzungen des Tages, dieselbe Quelle wie die Ringe).
//      struct DayMinutes: Equatable {
//          var meditation: Int
//          var workout: Int
//          init(meditation: Int = 0, workout: Int = 0)
//      }
//
//      /// Kalendertage (startOfDay im uebergebenen Kalender) von Start bis einschliesslich `today`, die ihr Ziel erreichen.
//      /// - startDate: "JJJJ-MM-TT" des Rahmens; Tag i (0-basiert) = startDate + i Tage.
//      /// - impulses: Eintraege des Rahmens, Index = Tag. Nur Eintraege mit `kind == .goal` und `goal != nil` koennen erfuellt
//      ///   sein; Impuls-Tage und Tage ausserhalb der Liste (Verlaengerung) nie.
//      /// - minutes: Minuten je Kalendertag (Schluessel startOfDay). Fehlender Tag = 0 Minuten.
//      ///   Quelle .meditation zaehlt nur `meditation`, .workout nur `workout`; erfuellt bei Summe >= goal.minutes.
//      /// - trackerSuccessDays: Tage, an denen die Tagesregel des Trackers den Tag als gelungen bewertet
//      ///   (evaluateDayOutcome == .success), bereits ueber DayAssignment (cutoffHour des Trackers) zugeordnet, startOfDay.
//      ///   Quelle .tracker ist erfuellt, wenn der Kalendertag des Ziel-Eintrags in dieser Menge liegt.
//      /// - Rueckgabe leer bei ungueltigem startDate. Tage nach `today` sind nie erfuellt.
//      static func fulfilledDays(startDate: String, impulses: [ClaudeChallenge.Impulse],
//                                minutes: [Date: DayMinutes], trackerSuccessDays: Set<Date>,
//                                today: Date, calendar: Calendar) -> Set<Date>
//  }
//
//  Dazu: `ClaudeChallenge.Impulse.init(text:moment:question:kind:goal:)` mit `goal: ClaudeChallenge.Impulse.Goal? = nil` am Ende;
//  `Goal.init(source:minutes:trackerId:trackerName:)` mit Vorgabe nil fuer die drei letzten Parameter.
//

import XCTest
@testable import Lean_Health_Timer

final class ChallengeSourceTests: XCTestCase {

    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        return c
    }()

    private let start = "2026-12-07"

    private func day(_ d: Int) -> Date {
        calendar.startOfDay(for: calendar.date(from: DateComponents(year: 2026, month: 12, day: d))!)
    }

    private func at(_ d: Int, _ hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: d, hour: hour))!
    }

    private func goalDays(_ count: Int, source: ClaudeChallenge.Impulse.Goal.Source, minutes: Int? = nil,
                          trackerId: String? = nil) -> [ClaudeChallenge.Impulse] {
        (0..<count).map { _ in
            ClaudeChallenge.Impulse(text: "", moment: .day, question: nil, kind: .goal,
                                    goal: .init(source: source, minutes: minutes, trackerId: trackerId, trackerName: nil))
        }
    }

    private func fulfilled(_ impulses: [ClaudeChallenge.Impulse], minutes: [Date: ChallengeSource.DayMinutes] = [:],
                           tracker: Set<Date> = [], today: Date) -> Set<Date> {
        ChallengeSource.fulfilledDays(startDate: start, impulses: impulses, minutes: minutes, trackerSuccessDays: tracker,
                                      today: today, calendar: calendar)
    }

    // MARK: - Minuten (AC-2, AC-3)

    /// Verhalten: Genau die Zielminuten erfuellen den Tag (>=).
    func testMinutesExactlyGoalFulfills() {
        let r = fulfilled(goalDays(7, source: .meditation, minutes: 10),
                          minutes: [day(7): .init(meditation: 10)], today: at(7, 20))
        XCTAssertEqual(r, [day(7)])
    }

    /// Verhalten: Neun von zehn Minuten erfuellen den Tag nicht.
    func testNineMinutesDoNotFulfill() {
        let r = fulfilled(goalDays(7, source: .meditation, minutes: 10),
                          minutes: [day(7): .init(meditation: 9)], today: at(7, 20))
        XCTAssertTrue(r.isEmpty)
    }

    /// Verhalten: Mehrere Sitzungen eines Tages zaehlen zusammen (die Tabelle traegt die Tagessumme; 9 + 1 = 10).
    func testSumOfSessionsOfOneDayCounts() {
        let sessions = [4, 6].reduce(0, +)
        let r = fulfilled(goalDays(7, source: .meditation, minutes: 10),
                          minutes: [day(7): .init(meditation: sessions)], today: at(7, 20))
        XCTAssertEqual(r, [day(7)])
        let tooLittle = [4, 5].reduce(0, +)
        XCTAssertTrue(fulfilled(goalDays(7, source: .meditation, minutes: 10),
                                minutes: [day(7): .init(meditation: tooLittle)], today: at(7, 20)).isEmpty)
    }

    /// Verhalten: Minuten von gestern erfuellen den Tag von heute nicht, gestern selbst aber schon.
    func testYesterdayMinutesDoNotFulfillToday() {
        let r = fulfilled(goalDays(7, source: .meditation, minutes: 10),
                          minutes: [day(7): .init(meditation: 25)], today: at(8, 9))
        XCTAssertFalse(r.contains(day(8)))
        XCTAssertEqual(r, [day(7)])
    }

    /// Verhalten: Beim Meditationsziel zaehlt Workout nicht.
    func testMeditationGoalIgnoresWorkoutMinutes() {
        let r = fulfilled(goalDays(7, source: .meditation, minutes: 10),
                          minutes: [day(7): .init(meditation: 0, workout: 60)], today: at(7, 20))
        XCTAssertTrue(r.isEmpty)
    }

    /// Verhalten: Beim Workoutziel zaehlt Meditation nicht.
    func testWorkoutGoalIgnoresMeditationMinutes() {
        let r = fulfilled(goalDays(14, source: .workout, minutes: 20),
                          minutes: [day(7): .init(meditation: 60, workout: 0)], today: at(7, 20))
        XCTAssertTrue(r.isEmpty)
    }

    /// Verhalten: Zwanzig Minuten Workout erfuellen das Workoutziel von 20.
    func testWorkoutTwentyMinutesFulfills() {
        let r = fulfilled(goalDays(14, source: .workout, minutes: 20),
                          minutes: [day(7): .init(workout: 20), day(8): .init(workout: 19)], today: at(8, 20))
        XCTAssertEqual(r, [day(7)])
    }

    // MARK: - Tracker (AC-4)

    /// Verhalten: Ist der Tag beim Tracker gelungen, ist der Ziel-Tag erfuellt.
    func testTrackerGoalFulfilledWhenDayOutcomeSuccess() {
        let r = fulfilled(goalDays(30, source: .tracker, trackerId: "builtin.noalc"),
                          tracker: [day(7), day(9)], today: at(9, 12))
        XCTAssertEqual(r, [day(7), day(9)])
    }

    /// Verhalten: Ohne gelungenen Tag beim Tracker bleibt der Ziel-Tag offen, auch wenn Minuten da sind.
    func testTrackerGoalOpenWhenDayOutcomeNotSuccess() {
        let r = fulfilled(goalDays(30, source: .tracker, trackerId: "builtin.noalc"),
                          minutes: [day(7): .init(meditation: 99, workout: 99)], tracker: [day(8)], today: at(7, 12))
        XCTAssertTrue(r.isEmpty, "Tag 8 liegt nach heute, Tag 7 ist nicht gelungen")
    }

    /// Verhalten: Ein Eintrag am fruehen Morgen zaehlt nach der Tagesregel des Trackers (Stichtag 18 Uhr) fuer den Vortag.
    func testTrackerGoalUsesDayAssignmentCutoff() {
        let assigned = DayAssignment.cutoffHour(18).assignedDay(for: at(8, 7), calendar: calendar)
        XCTAssertEqual(assigned, day(7), "Voraussetzung: Eintrag um 7 Uhr gehoert zum Vortag")
        let r = fulfilled(goalDays(30, source: .tracker, trackerId: "builtin.noalc"),
                          tracker: [assigned], today: at(8, 8))
        XCTAssertEqual(r, [day(7)])
        XCTAssertFalse(r.contains(day(8)), "der Eintrag von 7 Uhr fuellt nicht den Kalendertag der Karte")
    }

    // MARK: - Grenzen

    /// Verhalten: Impuls-Tage werden nie von der Quelle erfuellt; ungueltiges Startdatum liefert nichts.
    func testImpulseDaysAndInvalidStartNeverFulfilled() {
        let impulse = ClaudeChallenge.Impulse(text: "Tag", moment: .day, question: nil)
        let mixed = [impulse] + goalDays(2, source: .meditation, minutes: 5)
        let table: [Date: ChallengeSource.DayMinutes] = [day(7): .init(meditation: 50), day(8): .init(meditation: 50)]
        XCTAssertEqual(fulfilled(mixed, minutes: table, today: at(8, 20)), [day(8)])
        XCTAssertTrue(ChallengeSource.fulfilledDays(startDate: "abc", impulses: mixed, minutes: table, trackerSuccessDays: [],
                                                    today: at(8, 20), calendar: calendar).isEmpty)
    }
}
