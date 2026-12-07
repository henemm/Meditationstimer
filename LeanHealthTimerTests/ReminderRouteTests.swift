//
//  ReminderRouteTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #61 Runde 61-2: Erinnerung antippen, Ziel zeigen.
//  Spec: docs/specs/features/feature-61-2-erinnerung-antippen.md (AC-1 bis AC-7, Unit-Teil AC-16).
//  Neue APIs (fehlen noch, daher Compile-Fehler = RED):
//    ReminderTarget(userInfo:), ReminderHighlight, ReminderPlan, ReminderRouting.plan/ids/shouldRoute
//

import XCTest
import UserNotifications
@testable import Lean_Health_Timer

final class ReminderRouteTests: XCTestCase {

    private func highlight(_ tab: AppTab, _ rowId: String) -> ReminderHighlight {
        ReminderHighlight(tab: tab, rowId: rowId)
    }

    private func plan(_ target: ReminderTarget, running: Bool = false,
                      programs: [String] = [], breaths: [String] = []) -> ReminderPlan {
        ReminderRouting.plan(for: target, sessionRunning: running, programIds: Set(programs), breathIds: Set(breaths))
    }

    // MARK: - AC-1

    /// Verhalten: Was die Mitteilung in userInfo traegt, liest die App als dasselbe Ziel zurueck.
    func testUserInfoRundlauf() {
        let targets: [ReminderTarget] = [
            .meditation, .noalc,
            .workout(programId: "claude.ruecken-c-q8w2er"), .workout(programId: nil),
            .breath(breathId: "own." + UUID().uuidString.lowercased()),
        ]
        for t in targets {
            XCTAssertEqual(ReminderTarget(userInfo: ["target": t.userInfo]), t, "Rundlauf fuer \(t)")
        }
    }

    // MARK: - AC-2

    /// Verhalten: Unlesbare Mitteilungsdaten fuehren zu "kein Ziel", nie zu einem Absturz.
    func testUnlesbareEingabenGebenNil() {
        let unreadable: [[AnyHashable: Any]] = [
            [:],
            ["target": "workout"],
            ["target": ["type": "unbekannt"]],
            ["target": ["id": "x"]],
            ["target": ["type": "breath"]],
            ["target": ["type": "breath", "id": ""]],
            ["target": ["type": 1]],
        ]
        for info in unreadable {
            XCTAssertNil(ReminderTarget(userInfo: info), "Erwartet nil fuer \(info)")
        }
        XCTAssertEqual(ReminderTarget(userInfo: ["target": ["type": "workout", "id": ""]]), .workout(programId: nil))
    }

    // MARK: - AC-3

    /// Verhalten: Ein Programm-Ziel oeffnet Workout und hebt die Zeile hervor, wenn es das Programm gibt.
    func testPlanProgrammZiel() {
        let programs = ["claude.a", "own.x"]
        XCTAssertEqual(plan(.workout(programId: "claude.a"), programs: programs),
                       .open(tab: .workout, highlight: highlight(.workout, "claude.a")))
        XCTAssertEqual(plan(.workout(programId: "own.x"), programs: programs),
                       .open(tab: .workout, highlight: highlight(.workout, "own.x")))
        XCTAssertEqual(plan(.workout(programId: "claude.zz"), programs: programs), .open(tab: .workout, highlight: nil))
        XCTAssertEqual(plan(.workout(programId: "claude.a"), programs: []), .open(tab: .workout, highlight: nil))
        XCTAssertEqual(plan(.workout(programId: "claude.b"), programs: programs, breaths: ["claude.b"]),
                       .open(tab: .workout, highlight: nil), "Kennung nur unter Atemuebungen zaehlt nicht")
    }

    // MARK: - AC-4

    /// Verhalten: Ein Atemuebungs-Ziel oeffnet Meditation und hebt die Zeile hervor, wenn es die Uebung gibt.
    func testPlanAtemuebungsZiel() {
        let breaths = ["claude.b", "own.y"]
        XCTAssertEqual(plan(.breath(breathId: "claude.b"), breaths: breaths),
                       .open(tab: .meditation, highlight: highlight(.meditation, "claude.b")))
        XCTAssertEqual(plan(.breath(breathId: "own.y"), breaths: breaths),
                       .open(tab: .meditation, highlight: highlight(.meditation, "own.y")))
        XCTAssertEqual(plan(.breath(breathId: "claude.zz"), breaths: breaths), .open(tab: .meditation, highlight: nil))
        XCTAssertEqual(plan(.breath(breathId: "claude.b"), breaths: []), .open(tab: .meditation, highlight: nil))
        XCTAssertEqual(plan(.breath(breathId: "claude.a"), programs: ["claude.a"], breaths: breaths),
                       .open(tab: .meditation, highlight: nil), "Kennung nur unter Programmen zaehlt nicht")
    }

    // MARK: - AC-5

    /// Verhalten: Ziele ohne Zeile oeffnen nur den passenden Tab, ohne Rahmen.
    func testPlanNurTab() {
        XCTAssertEqual(plan(.meditation), .open(tab: .meditation, highlight: nil))
        XCTAssertEqual(plan(.noalc), .open(tab: .tracker, highlight: nil))
        XCTAssertEqual(plan(.workout(programId: nil)), .open(tab: .workout, highlight: nil))
    }

    // MARK: - AC-6

    /// Verhalten: Laeuft gerade eine Einheit, bewirkt das Antippen nichts, fuer jedes Ziel.
    func testPlanLaufendeEinheitIgnoriert() {
        let targets: [ReminderTarget] = [
            .workout(programId: "claude.a"), .workout(programId: "claude.zz"), .workout(programId: nil),
            .breath(breathId: "claude.b"), .breath(breathId: "claude.zz"), .meditation, .noalc,
        ]
        for t in targets {
            XCTAssertEqual(plan(t, running: true, programs: ["claude.a"], breaths: ["claude.b"]), .ignore, "Ziel \(t)")
        }
    }

    // MARK: - AC-7

    /// Verhalten: Programme und Atemuebungen werden unter derselben Kennung gefunden wie im Tagebuch
    /// (Claude-Kennung, sonst own.<uuid-klein>).
    func testKennungenClaudeUndOwn() {
        let origin = ClaudeOrigin(itemId: "claude.prog-1", revision: 1, why: "w", packageId: nil, packageName: nil,
                                  deliveredAt: Date(timeIntervalSince1970: 0))
        let breathOrigin = ClaudeOrigin(itemId: "claude.atem-1", revision: 1, why: "w", packageId: nil, packageName: nil,
                                        deliveredAt: Date(timeIntervalSince1970: 0))
        let phase = WorkoutPhase(name: "Planke", workDuration: 30, restDuration: 10)
        let claudeSet = WorkoutSet(name: "A", emoji: "💪", phases: [phase], repetitions: 1, claude: origin)
        let ownSet = WorkoutSet(name: "B", emoji: "💪", phases: [phase], repetitions: 1)
        let claudePreset = AtemView.Preset(name: "C", emoji: "🌙", inhale: 4, holdIn: 0, exhale: 6, holdOut: 0,
                                           repetitions: 5, claude: breathOrigin)
        let ownPreset = AtemView.Preset(name: "D", emoji: "🌙", inhale: 4, holdIn: 0, exhale: 6, holdOut: 0, repetitions: 5)

        let ids = ReminderRouting.ids(sets: [claudeSet, ownSet], presets: [claudePreset, ownPreset])

        let expectedPrograms = [
            SessionDiary.programId(claudeItemId: "claude.prog-1", uuid: claudeSet.id),
            SessionDiary.programId(claudeItemId: nil, uuid: ownSet.id),
        ]
        let expectedBreaths = [
            SessionDiary.programId(claudeItemId: "claude.atem-1", uuid: claudePreset.id),
            SessionDiary.programId(claudeItemId: nil, uuid: ownPreset.id),
        ]
        XCTAssertEqual(Set(ids.programIds), Set(expectedPrograms))
        XCTAssertEqual(Set(ids.breathIds), Set(expectedBreaths))
        XCTAssertTrue(ids.programIds.contains("claude.prog-1"))
        XCTAssertTrue(ids.programIds.contains("own." + ownSet.id.uuidString.lowercased()))
        XCTAssertTrue(ids.breathIds.contains("own." + ownPreset.id.uuidString.lowercased()))
    }

    // MARK: - #178 (S10) Ziel mit itemId und Karte
    //
    // Vorausgesetzte neue App-Schnittstelle (Vertrag fuer den Developer):
    //   extension ReminderRouting {
    //       /// Liest `userInfo["target"]` (Bestandsziele wie `ReminderTarget(userInfo:)`, dazu
    //       /// `["type": "card", "id": <Karten-itemId>]`) und plant: laufende Einheit -> .ignore; Karte -> Tab .tracker,
    //       /// Rahmen `card-<itemId>`, wenn die Karte in `cardIds` steht. Unlesbar -> nil.
    //       static func plan(userInfo: [AnyHashable: Any], sessionRunning: Bool, programIds: Set<String>,
    //                        breathIds: Set<String>, cardIds: Set<String>) -> ReminderPlan?
    //   }
    // Rahmen der Karte als Element `reminder.highlight.card-<itemId>`.

    /// Verhalten: Eine gelieferte Erinnerung an "Kraft zu Hause" (workout + itemId) oeffnet Workout und rahmt genau die
    /// Programmzeile; die an "Zazen 25" (meditation + itemId) oeffnet Meditation und rahmt Zazen 25.
    func testItemIdWorkoutPlansRowHighlight() throws {
        let cases: [(file: String, tab: AppTab, rowId: String)] = [
            ("valid/reminder-kraft-zu-hause.json", .workout, "claude.kraft-zu-hause"),
            ("valid/reminder-zazen-25.json", .meditation, "claude.zazen-25")]
        for c in cases {
            let (state, reminder) = try S10.appliedReminder(c.file, now: S10.monday)
            let info = SmartReminderEngine.notificationUserInfo(for: reminder)
            let ids = ReminderRouting.ids(sets: state.sets, presets: state.presets)
            let target = try XCTUnwrap(ReminderTarget(userInfo: info), c.file)
            XCTAssertEqual(ReminderRouting.plan(for: target, sessionRunning: false, programIds: Set(ids.programIds),
                                                breathIds: Set(ids.breathIds)),
                           .open(tab: c.tab, highlight: highlight(c.tab, c.rowId)), c.file)
            XCTAssertEqual(ReminderRouting.plan(userInfo: info, sessionRunning: false, programIds: Set(ids.programIds),
                                                breathIds: Set(ids.breathIds), cardIds: []),
                           .open(tab: c.tab, highlight: highlight(c.tab, c.rowId)), "\(c.file) ueber plan(userInfo:)")
        }
    }

    /// Verhalten: Eine Erinnerung an die Karte "Schlaf-Check" oeffnet den Tab Tracker ("Heute") und rahmt die Karte
    /// `card-claude.schlaf-check`; unbekannte Karte nur Tab, laufende Einheit nichts.
    func testCardTargetPlansTrackerTabAndCardHighlight() throws {
        let (_, reminder) = try S10.appliedReminder("valid/reminder-schlaf-check.json", now: S10.monday)
        let info = SmartReminderEngine.notificationUserInfo(for: reminder)
        XCTAssertEqual(info["target"] as? [String: String], ["type": "card", "id": "claude.schlaf-check"])

        func planCard(_ info: [AnyHashable: Any], running: Bool = false, cards: Set<String>) -> ReminderPlan? {
            ReminderRouting.plan(userInfo: info, sessionRunning: running, programIds: [], breathIds: [], cardIds: cards)
        }
        XCTAssertEqual(planCard(info, cards: ["claude.schlaf-check"]),
                       .open(tab: .tracker, highlight: highlight(.tracker, "card-claude.schlaf-check")))
        XCTAssertEqual(planCard(info, cards: []), .open(tab: .tracker, highlight: nil), "Karte weg: nur Tab")
        XCTAssertEqual(planCard(info, running: true, cards: ["claude.schlaf-check"]), .ignore)
        XCTAssertNil(planCard(["target": ["type": "card"]], cards: ["claude.schlaf-check"]), "Karte ohne Kennung unlesbar")
        // Bestand ueber denselben Weg unveraendert
        XCTAssertEqual(planCard(["target": ["type": "noalc"]], cards: []), .open(tab: .tracker, highlight: nil))
        XCTAssertNil(planCard([:], cards: []))
    }

    // MARK: - AC-16

    /// Verhalten: Nur der Standard-Tipp auf die Mitteilung routet; die NoAlc-Aktionsknoepfe nicht.
    func testNurStandardTippRoutet() {
        XCTAssertTrue(ReminderRouting.shouldRoute(actionIdentifier: UNNotificationDefaultActionIdentifier))
        XCTAssertFalse(ReminderRouting.shouldRoute(actionIdentifier: "NOALC_STEADY"))
        XCTAssertFalse(ReminderRouting.shouldRoute(actionIdentifier: "NOALC_EASY"))
        XCTAssertFalse(ReminderRouting.shouldRoute(actionIdentifier: "NOALC_WILD"))
        XCTAssertFalse(ReminderRouting.shouldRoute(actionIdentifier: UNNotificationDismissActionIdentifier))
    }
}
