//
//  ChallengeTrackerFilterTests.swift
//  LeanHealthTimerTests
//
//  TDD RED fuer #63 Runde 63-3 (AC-21 bis AC-23): Challenge-Tracker bleiben aus Liste, Leiste und Auswahl.
//  API-Vertrag: siehe Kopf von ChallengeProgressTests.swift.
//
//  AC-23: Standard-Tracker entstehen ueber `TrackerPreset.all` + `createTracker()` (genau das tut
//  `TrackerMigration.createDefaultTrackersIfNeeded`, dort NoAlc + Mood), hier ohne den Singleton nachgebaut.
//  Von Claude gelieferte Tracker werden ueber `claudeOriginData` (JSON von ClaudeOrigin) gekennzeichnet.
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class ChallengeTrackerFilterTests: XCTestCase {

    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUp() {
        super.setUp()
        container = try! ModelContainer(for: Schema([Tracker.self, TrackerLog.self]),
                                        configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
        context = ModelContext(container)
    }

    override func tearDown() {
        context = nil
        container = nil
        super.tearDown()
    }

    @discardableResult
    private func make(_ name: String, active: Bool = true, challenge: String? = nil,
                      showInCalendar: Bool = false, order: Int = 0, claude: Bool = false) -> Tracker {
        let t = Tracker(name: name, icon: "⭐️", type: .good, trackingMode: .yesNo,
                        isActive: active, displayOrder: order)
        t.challengeItemId = challenge
        t.showInCalendar = showInCalendar
        if claude {
            let origin = ClaudeOrigin(itemId: "claude.\(name)", revision: 1, why: "Weil es passt.",
                                      packageId: nil, packageName: nil,
                                      deliveredAt: Date(timeIntervalSince1970: 1_700_000_000))
            t.claudeOriginData = try? JSONEncoder().encode(origin)
        }
        context.insert(t)
        return t
    }

    private func visibleNames() throws -> [String] {
        try context.fetch(FetchDescriptor<Tracker>(predicate: ChallengeTrackerFilter.visible)).map(\.name).sorted()
    }

    /// Verhalten: Liste und Erinnerungs-Auswahl zeigen nur eigene aktive Tracker, keine Challenge-Tracker und keine inaktiven.
    func testActiveNonChallengeTrackerPredicate() throws {
        make("Eigener aktiv")
        make("Challenge aktiv", challenge: "claude.challenge-abc")
        make("Eigener inaktiv", active: false)
        make("Challenge inaktiv", active: false, challenge: "claude.challenge-def")
        try context.save()

        XCTAssertEqual(try visibleNames(), ["Eigener aktiv"])
    }

    /// Verhalten: Die Gewohnheiten-Leiste enthaelt keinen Challenge-Tracker, auch wenn er "im Kalender" steht;
    /// die uebrigen bleiben in der Reihenfolge der Tagesansicht.
    func testHabitStripExcludesChallengeTracker() throws {
        let a = make("Alpha", showInCalendar: true, order: 1)
        let c = make("Challenge", challenge: "claude.challenge-abc", showInCalendar: true, order: 2)
        let b = make("Beta", showInCalendar: true, order: 3)
        try context.save()

        let strip = HabitStrip.trackers(from: [a, c, b])
        XCTAssertEqual(strip.map(\.name), ["Alpha", "Beta"])
        XCTAssertFalse(strip.contains { $0.challengeItemId != nil })
    }

    /// Verhalten: Standard-Tracker und von Claude gelieferte Tracker bleiben in Liste, Leiste und Auswahl sichtbar;
    /// der Filter entfernt keinen von ihnen.
    func testOwnAndClaudeTrackersStayVisible() throws {
        for name in ["NoAlc", "Mood"] {
            let preset = try XCTUnwrap(TrackerPreset.all.first { $0.name == name }, name)
            context.insert(preset.createTracker())
        }
        make("Wasser von Claude", showInCalendar: true, order: 10, claude: true)
        make("Dehnen von Claude", showInCalendar: true, order: 11, claude: true)
        make("Eigener", showInCalendar: true, order: 12)
        try context.save()

        let all = try context.fetch(FetchDescriptor<Tracker>())
        XCTAssertEqual(all.count, 5)
        XCTAssertEqual(all.filter { $0.claudeOrigin != nil }.count, 2, "Claude-Herkunft gesetzt")

        // Liste und Auswahl
        let visible = try context.fetch(FetchDescriptor<Tracker>(predicate: ChallengeTrackerFilter.visible))
        XCTAssertEqual(visible.count, all.filter { $0.isActive }.count)
        XCTAssertEqual(Set(visible.map(\.name)), Set(all.filter { $0.isActive }.map(\.name)))

        // Leiste: Zahl vor und nach dem neuen Filter gleich (Bestandsregeln ohne Challenge-Bedingung)
        let expectedStrip = all.filter { $0.isActive && $0.showInCalendar && !TrackerDayEntries.isNoAlc($0) }
        let strip = HabitStrip.trackers(from: all)
        XCTAssertEqual(strip.count, expectedStrip.count)
        XCTAssertEqual(Set(strip.map(\.name)), Set(expectedStrip.map(\.name)))
        XCTAssertTrue(strip.contains { $0.name == "Wasser von Claude" })
    }

    /// Verhalten (#173 AC-8): Ein Check-in bleibt im Filter fuer Kalender, Tagesblatt und Auswahl sichtbar;
    /// nur die Gewohnheiten-Liste im Tracker-Reiter blendet ihn aus (`ChallengeTodayState.listTrackers`).
    func testChallengeFilterStillIncludesCheckIn() throws {
        let preset = try XCTUnwrap(TrackerPreset.all.first { $0.name == "Check-in" }, "Vorlage Check-in fehlt")
        let checkIn = preset.createTracker()
        context.insert(checkIn)
        make("Eigener")
        try context.save()

        let visible = try context.fetch(FetchDescriptor<Tracker>(predicate: ChallengeTrackerFilter.visible))
        XCTAssertTrue(visible.contains { $0.id == checkIn.id }, "Check-in muss im Filter bleiben")
        XCTAssertTrue(checkIn.isCheckIn)
        let all = try context.fetch(FetchDescriptor<Tracker>())
        XCTAssertFalse(ChallengeTodayState.listTrackers(from: all).contains { $0.id == checkIn.id })
    }
}
