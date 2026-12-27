//
//  ChallengeFrageQuelleTests.swift
//  LeanHealthTimerTests
//
//  #380 Prüfbefund F001: Rahmen mit Ziel-Tagen fragen erst, wenn die Quelle geladen ist
//  (vorher gilt ein erfüllter Ziel-Tag als ausgelassen). Rahmen ohne Ziel-Tage fragen sofort.
//

import XCTest
@testable import Lean_Health_Timer

final class ChallengeFrageQuelleTests: XCTestCase {

    private typealias S = TranscriptTestSupport
    private let cal = S.berlin

    private func day(_ text: String) -> Date { S.tagesbeginn(text) }

    private func items(_ f: ClaudeStoredChallenge, sourceDays: Set<Date> = [], sourcesLoaded: Bool) -> [ChallengeTodayItem] {
        ChallengeTodayState.items(frames: [f], entryDaysByItemId: [f.claude.itemId: [day("2026-12-01")]], notesByItemId: [:],
                                  sourceDaysByItemId: [f.claude.itemId: sourceDays], sourcesLoaded: sourcesLoaded,
                                  today: S.date("2026-12-03T12:00:00+01:00"), calendar: cal, locale: Locale(identifier: "de_DE"))
    }

    private func goalFrame() -> ClaudeStoredChallenge {
        let goal = ClaudeChallenge.Impulse.Goal(source: .meditation, minutes: 10, trackerId: nil, trackerName: nil)
        let list = (1...5).map { n in n == 2 ? ClaudeChallenge.Impulse(text: "Ziel", moment: .day, question: nil, kind: .goal, goal: goal)
                                            : S.impulse("Impuls \(n)") }
        return S.plan("claude.quelle", title: "Quelle", start: "2026-12-01", stages: [S.Stage(impulses: list)])
    }

    /// Verhalten: Solange die Quelle nicht geladen ist, fragt ein Rahmen mit Ziel-Tagen nicht.
    func testGoalFrameWaitsForSource() throws {
        let item = try XCTUnwrap(items(goalFrame(), sourcesLoaded: false).first)
        XCTAssertNil(item.missedDay)
    }

    /// Verhalten: Nach dem Laden zählt der erfüllte Ziel-Tag, es gibt keine Frage; unerfüllt kommt die Frage.
    func testGoalFrameAsksAfterSourceLoaded() throws {
        XCTAssertNil(try XCTUnwrap(items(goalFrame(), sourceDays: [day("2026-12-02")], sourcesLoaded: true).first).missedDay)
        XCTAssertEqual(try XCTUnwrap(items(goalFrame(), sourcesLoaded: true).first).missedDay, day("2026-12-02"))
    }

    /// Verhalten: Ein Rahmen ohne Ziel-Tage fragt sofort, auch wenn die Quelle noch nicht geladen ist.
    func testFrameWithoutGoalAsksImmediately() throws {
        let f = S.plan("claude.ohne", title: "Ohne", start: "2026-12-01", stages: [S.Stage(impulses: (1...5).map { S.impulse("Impuls \($0)") })])
        XCTAssertEqual(try XCTUnwrap(items(f, sourcesLoaded: false).first).missedDay, day("2026-12-02"))
    }
}
