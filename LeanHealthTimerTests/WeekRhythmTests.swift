//
//  WeekRhythmTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #177 (S9, Karte "einige Male pro Woche"): Rechenkern des Wochenrhythmus.
//  Spec: DOCS/specs/features/feature-177-karte-woche.md, "Rechenkern" und "Angabe -> Wirkungstest".
//
//  VOM TEST VORAUSGESETZTE API (Namen laut Spec, in Services/ChallengeProgress.swift):
//    WeekRhythm.progress(fulfilledDays: Set<Date>, times: Int, today: Date, calendar: Calendar) -> WeekRhythm.Progress
//      Progress { done: Int, times: Int, reached: Bool, marks: [WeekRhythm.Mark] }   (Mark: .fulfilled, .todayOpen, .neutral; Equatable)
//    WeekRhythm.isFulfilled(rule: ClaudeCard.Fulfilled.Rule, value: Int?, entryValue: Int?) -> Bool
//    WeekRhythm.sourceDays(goal: ClaudeChallenge.Impulse.Goal, minutes: [Date: ChallengeSource.DayMinutes],
//                          trackerSuccessDays: Set<Date>, today: Date, calendar: Calendar) -> Set<Date>
//  Tage sind startOfDay-Schluessel des uebergebenen Kalenders. Feste Daten, kein Systemkalender, keine Uhr.
//  Dezember 2026: Montag 7., Sonntag 13., Montag 14.
//

import XCTest
@testable import Lean_Health_Timer

final class WeekRhythmTests: XCTestCase {

    private func makeCalendar(firstWeekday: Int) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        c.firstWeekday = firstWeekday
        return c
    }

    private lazy var monday = makeCalendar(firstWeekday: 2)
    private lazy var sunday = makeCalendar(firstWeekday: 1)

    private func day(_ d: Int, _ cal: Calendar? = nil) -> Date {
        let c = cal ?? monday
        return c.startOfDay(for: c.date(from: DateComponents(year: 2026, month: 12, day: d, hour: 12))!)
    }

    private func at(_ d: Int, _ hour: Int = 20, _ cal: Calendar? = nil) -> Date {
        let c = cal ?? monday
        return c.date(from: DateComponents(year: 2026, month: 12, day: d, hour: hour))!
    }

    private func progress(_ days: [Int], times: Int = 3, today: Int, cal: Calendar? = nil) -> WeekRhythm.Progress {
        let c = cal ?? monday
        return WeekRhythm.progress(fulfilledDays: Set(days.map { day($0, c) }), times: times, today: at(today, 20, c), calendar: c)
    }

    private func goal(_ source: ClaudeChallenge.Impulse.Goal.Source, minutes: Int? = nil,
                      trackerId: String? = nil) -> ClaudeChallenge.Impulse.Goal {
        ClaudeChallenge.Impulse.Goal(source: source, minutes: minutes, trackerId: trackerId, trackerName: nil)
    }

    private func sourceDays(_ g: ClaudeChallenge.Impulse.Goal, minutes: [Int: ChallengeSource.DayMinutes] = [:],
                            trackerDays: [Int] = [], today: Int) -> Set<Date> {
        WeekRhythm.sourceDays(goal: g, minutes: Dictionary(uniqueKeysWithValues: minutes.map { (day($0.key), $0.value) }),
                              trackerSuccessDays: Set(trackerDays.map { day($0) }), today: at(today), calendar: monday)
    }

    // MARK: - Quelle: Minuten (Entscheidung 4)

    /// Verhalten: 15 Minuten Workout erfuellen den Tag bei Soll 15.
    func testFifteenMinutesFulfillDay() {
        let days = sourceDays(goal(.workout, minutes: 15), minutes: [8: .init(workout: 15)], today: 9)
        XCTAssertEqual(days, [day(8)])
    }

    /// Verhalten: 14 Minuten Workout erfuellen den Tag bei Soll 15 nicht.
    func testFourteenMinutesDoNotFulfillDay() {
        XCTAssertTrue(sourceDays(goal(.workout, minutes: 15), minutes: [8: .init(workout: 14)], today: 9).isEmpty)
    }

    /// Verhalten: 15 Minuten erfuellen ein Soll von 20 nicht (Wirkung von goal.minutes 15 gegen 20).
    func testFifteenMinutesDoNotFulfillTwenty() {
        let m: [Int: ChallengeSource.DayMinutes] = [8: .init(workout: 15)]
        XCTAssertEqual(sourceDays(goal(.workout, minutes: 15), minutes: m, today: 9), [day(8)])
        XCTAssertTrue(sourceDays(goal(.workout, minutes: 20), minutes: m, today: 9).isEmpty)
    }

    /// Verhalten: Mehrere Sitzungen eines Tages zaehlen als Summe (8 + 7 Minuten = 15 erfuellt, 8 + 6 = 14 nicht).
    func testSumOfSessionsOfOneDayCounts() {
        let fifteen = ChallengeSource.DayMinutes(workout: ChallengeSource.wholeMinutes(8 + 7))
        let fourteen = ChallengeSource.DayMinutes(workout: ChallengeSource.wholeMinutes(8 + 6))
        XCTAssertEqual(sourceDays(goal(.workout, minutes: 15), minutes: [8: fifteen], today: 9), [day(8)])
        XCTAssertTrue(sourceDays(goal(.workout, minutes: 15), minutes: [8: fourteen], today: 9).isEmpty)
    }

    /// Verhalten: Die andere Art zaehlt nicht (Meditation bei Soll Meditation, nur Workout-Minuten vorhanden).
    func testOtherKindDoesNotCount() {
        XCTAssertTrue(sourceDays(goal(.meditation, minutes: 15), minutes: [8: .init(meditation: 0, workout: 60)], today: 9).isEmpty)
    }

    /// Verhalten: Quelle Workout ignoriert Meditationsminuten (Wirkung workout gegen meditation, Seite A).
    func testWorkoutSourceIgnoresMeditationMinutes() {
        let m: [Int: ChallengeSource.DayMinutes] = [8: .init(meditation: 30, workout: 0), 9: .init(meditation: 0, workout: 15)]
        XCTAssertEqual(sourceDays(goal(.workout, minutes: 15), minutes: m, today: 9), [day(9)])
    }

    /// Verhalten: Quelle Meditation ignoriert Workout-Minuten (Seite B).
    func testMeditationSourceIgnoresWorkoutMinutes() {
        let m: [Int: ChallengeSource.DayMinutes] = [8: .init(meditation: 30, workout: 0), 9: .init(meditation: 0, workout: 15)]
        XCTAssertEqual(sourceDays(goal(.meditation, minutes: 15), minutes: m, today: 9), [day(8)])
    }

    // MARK: - Quelle: Tracker

    /// Verhalten: Bei Quelle Tracker zaehlen die vom Tracker als gelungen gefuehrten Tage der Woche, nicht die der Vorwoche.
    func testTrackerSourceCountsSuccessDays() {
        let days = sourceDays(goal(.tracker, trackerId: "builtin.noalc"), trackerDays: [6, 8, 9], today: 9)
        XCTAssertEqual(days, [day(8), day(9)])
    }

    /// Verhalten: Bei Quelle Tracker zaehlen Sitzungsminuten nichts.
    func testTrackerSourceIgnoresMinutes() {
        let m: [Int: ChallengeSource.DayMinutes] = [8: .init(meditation: 60, workout: 60)]
        XCTAssertTrue(sourceDays(goal(.tracker, trackerId: "builtin.noalc"), minutes: m, today: 9).isEmpty)
    }

    /// Verhalten: Sieben Tage aus einer Minutentabelle ergeben ueber sourceDays und progress den Wochenstand.
    func testWeekFromSevenDayMinuteTable() {
        // Mo 15, Di 0, Mi 20, Do 14, Fr 15, Sa 5, So 30 (Soll 15)
        let table = [7: 15, 8: 0, 9: 20, 10: 14, 11: 15, 12: 5, 13: 30]
        let m = table.mapValues { ChallengeSource.DayMinutes(workout: $0) }
        let days = sourceDays(goal(.workout, minutes: 15), minutes: m, today: 13)
        XCTAssertEqual(days, [day(7), day(9), day(11), day(13)])
        let p = WeekRhythm.progress(fulfilledDays: days, times: 3, today: at(13), calendar: monday)
        XCTAssertEqual(p.done, 3)
        XCTAssertTrue(p.reached)
        let five = WeekRhythm.progress(fulfilledDays: days, times: 5, today: at(13), calendar: monday)
        XCTAssertEqual(five.done, 4)
        XCTAssertFalse(five.reached)
        XCTAssertEqual(p.marks, [.fulfilled, .neutral, .fulfilled, .neutral, .fulfilled, .neutral, .fulfilled])
    }

    // MARK: - Erfuellt-Regel (Entscheidung 5)

    /// Verhalten: "entered" zaehlt jeden Eintrag, mit oder ohne Skalenwert.
    func testEnteredCountsAnyEntry() {
        XCTAssertTrue(WeekRhythm.isFulfilled(rule: .entered, value: nil, entryValue: 1))
        XCTAssertTrue(WeekRhythm.isFulfilled(rule: .entered, value: nil, entryValue: 5))
        XCTAssertTrue(WeekRhythm.isFulfilled(rule: .entered, value: nil, entryValue: nil))
    }

    /// Verhalten: "mindestens 3" zaehlt ab Skalenwert 3.
    func testScaleAtLeastThreeRule() {
        XCTAssertFalse(WeekRhythm.isFulfilled(rule: .atLeast, value: 3, entryValue: 2))
        XCTAssertTrue(WeekRhythm.isFulfilled(rule: .atLeast, value: 3, entryValue: 3))
        XCTAssertTrue(WeekRhythm.isFulfilled(rule: .atLeast, value: 3, entryValue: 5))
    }

    /// Verhalten: "hoechstens 2" zaehlt bis Skalenwert 2.
    func testScaleAtMostRule() {
        XCTAssertFalse(WeekRhythm.isFulfilled(rule: .atMost, value: 2, entryValue: 3))
        XCTAssertTrue(WeekRhythm.isFulfilled(rule: .atMost, value: 2, entryValue: 2))
        XCTAssertTrue(WeekRhythm.isFulfilled(rule: .atMost, value: 2, entryValue: 1))
    }

    /// Verhalten: Ein Wert gleich der Grenze zaehlt, einer knapp daneben nicht (atLeast 4, atMost 2).
    func testAtLeastAtMostBoundary() {
        XCTAssertTrue(WeekRhythm.isFulfilled(rule: .atLeast, value: 4, entryValue: 4))
        XCTAssertFalse(WeekRhythm.isFulfilled(rule: .atLeast, value: 4, entryValue: 3))
        XCTAssertTrue(WeekRhythm.isFulfilled(rule: .atMost, value: 2, entryValue: 2))
        XCTAssertFalse(WeekRhythm.isFulfilled(rule: .atMost, value: 2, entryValue: 3))
        // Dieselbe Antwort 3: entered zaehlt, atLeast 4 und atMost 2 nicht (Wirkungspaar der Spec).
        XCTAssertTrue(WeekRhythm.isFulfilled(rule: .entered, value: nil, entryValue: 3))
        XCTAssertFalse(WeekRhythm.isFulfilled(rule: .atLeast, value: 4, entryValue: 3))
        XCTAssertFalse(WeekRhythm.isFulfilled(rule: .atMost, value: 2, entryValue: 3))
    }

    /// Verhalten: Eine Notiz ohne Skalenwert zaehlt bei atLeast/atMost nie.
    func testNoteWithAtLeastNeverCounts() {
        XCTAssertFalse(WeekRhythm.isFulfilled(rule: .atLeast, value: 3, entryValue: nil))
        XCTAssertFalse(WeekRhythm.isFulfilled(rule: .atMost, value: 3, entryValue: nil))
    }

    // MARK: - Woche, Zaehlung, neutral (AC-3, AC-4)

    /// Verhalten: Drei erfuellte Tage bei Soll 3: Woche erreicht, done 3.
    func testWeekWithThreeFulfilledDaysIsReached() {
        let p = progress([7, 9, 11], today: 13)
        XCTAssertEqual(p.done, 3)
        XCTAssertEqual(p.times, 3)
        XCTAssertTrue(p.reached)
    }

    /// Verhalten: Tage ohne Erfuellung sind neutral (grau), nie "verfehlt"; Tage nach heute ebenfalls.
    func testUnfulfilledDaysAreNeutralMarks() {
        let p = progress([7, 9, 11], today: 11)   // Freitag heute und erfuellt
        XCTAssertEqual(p.marks.count, 7)
        XCTAssertEqual(p.marks, [.fulfilled, .neutral, .fulfilled, .neutral, .fulfilled, .neutral, .neutral])
        XCTAssertEqual(p.marks.filter { $0 == .neutral }.count, 4)
    }

    /// Verhalten: Luecken zwischen erfuellten Tagen aendern den Stand nicht.
    func testMissedDaysDoNotBreakAnything() {
        let gap = progress([7, 11], today: 13)
        let consecutive = progress([7, 8], today: 13)
        XCTAssertEqual(gap.done, 2)
        XCTAssertEqual(gap.done, consecutive.done)
        XCTAssertEqual(gap.reached, consecutive.reached)
    }

    /// Verhalten: Fuenf erfuellte Tage bei Soll 3 zaehlen hoechstens 3.
    func testDoneNeverExceedsTimes() {
        let p = progress([7, 8, 9, 10, 11], today: 13)
        XCTAssertEqual(p.done, 3)
        XCTAssertTrue(p.reached)
    }

    /// Verhalten: Eine neue Woche beginnt bei 0, mit Wochenbeginn Montag und mit Wochenbeginn Sonntag.
    func testNewWeekStartsAtZero() {
        // Montag als Wochenbeginn: Mo 7. und Di 8. erfuellt
        XCTAssertEqual(progress([7, 8], today: 13).done, 2)
        XCTAssertFalse(progress([7, 8], today: 13).reached)
        let mondayNew = progress([7, 8], today: 14)
        XCTAssertEqual(mondayNew.done, 0)
        XCTAssertFalse(mondayNew.marks.contains(.fulfilled))
        // Sonntag als Wochenbeginn: So 6. und Mo 7. erfuellt, Woche bis Sa 12.
        XCTAssertEqual(progress([6, 7], today: 12, cal: sunday).done, 2)
        let sundayNew = progress([6, 7], today: 13, cal: sunday)
        XCTAssertEqual(sundayNew.done, 0)
        XCTAssertFalse(sundayNew.marks.contains(.fulfilled))
    }

    /// Verhalten: Die sieben Punkte folgen dem Wochenbeginn des Kalenders, heute offen ist blau markiert.
    func testMarksFollowFirstWeekday() {
        let m = progress([7], today: 9)   // Mi 9., Mo 7. erfuellt
        XCTAssertEqual(m.marks, [.fulfilled, .neutral, .todayOpen, .neutral, .neutral, .neutral, .neutral])
        let s = progress([7], today: 9, cal: sunday)   // Woche So 6. bis Sa 12.
        XCTAssertEqual(s.marks, [.neutral, .fulfilled, .neutral, .todayOpen, .neutral, .neutral, .neutral])
    }

    /// Verhalten: Ein erfuellter Tag der Vorwoche zaehlt nicht.
    func testFulfilledDayOfLastWeekDoesNotCount() {
        let p = progress([6], today: 9)   // So 6. ist bei Montag-Beginn noch die Vorwoche
        XCTAssertEqual(p.done, 0)
        XCTAssertFalse(p.marks.contains(.fulfilled))
    }

    /// Verhalten: Eine erreichte Woche ist in der neuen Woche wieder offen.
    func testReachedResetsInNewWeek() {
        XCTAssertTrue(progress([7, 8], times: 2, today: 8).reached)
        XCTAssertFalse(progress([7, 8], times: 2, today: 14).reached)
        XCTAssertEqual(progress([7, 8], times: 2, today: 14).done, 0)
    }

    /// Verhalten: Zwei erfuellte Tage erfuellen "2 pro Woche", nicht "3 pro Woche" (Wirkung von times).
    func testTimesTwoReachedAfterTwoDaysThreeNot() {
        let two = progress([7, 8], times: 2, today: 8)
        let three = progress([7, 8], times: 3, today: 8)
        XCTAssertTrue(two.reached)
        XCTAssertEqual(two.done, 2)
        XCTAssertFalse(three.reached)
        XCTAssertEqual(three.done, 2)
        XCTAssertEqual(three.times, 3)
    }

    /// Verhalten: "3 pro Woche" ist nach drei erfuellten Tagen erreicht.
    func testTimesThreeReachedAfterThreeDays() {
        let p = progress([7, 8, 9], times: 3, today: 9)
        XCTAssertEqual(p.done, 3)
        XCTAssertTrue(p.reached)
        XCTAssertFalse(progress([7, 8], times: 3, today: 9).reached)
    }

    /// Verhalten (#233 AC-G-38): Randwert "1 pro Woche": ohne erfuellten Tag nicht erreicht, nach einem Tag erreicht (done 1 von 1).
    func testTimesOneReachedAfterOneDay() {
        let none = progress([], times: 1, today: 9)
        let one = progress([8], times: 1, today: 9)
        XCTAssertFalse(none.reached)
        XCTAssertEqual(none.times, 1)
        XCTAssertTrue(one.reached)
        XCTAssertEqual(one.done, 1)
        XCTAssertEqual(one.times, 1)
    }

    /// Verhalten (#233 AC-G-38): Randwert "7 pro Woche": sechs erfuellte Tage reichen nicht, erst alle sieben (Montag bis Sonntag).
    func testTimesSevenNeedsSevenDays() {
        let six = progress([7, 8, 9, 10, 11, 12], times: 7, today: 13)
        let seven = progress([7, 8, 9, 10, 11, 12, 13], times: 7, today: 13)
        XCTAssertFalse(six.reached)
        XCTAssertEqual(six.done, 6)
        XCTAssertEqual(six.times, 7)
        XCTAssertTrue(seven.reached)
        XCTAssertEqual(seven.done, 7)
    }
}
