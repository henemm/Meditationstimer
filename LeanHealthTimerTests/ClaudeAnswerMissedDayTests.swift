//
//  ClaudeAnswerMissedDayTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #380 (Epic #44): Antworten auf die Frage bei ausgelassenem Tag. Spec: DOCS/specs/fast/feat-380-impuls-frage.md
//  (Entscheidung 4, AC-2 bis AC-5).
//
//  Festgelegte Schnittstelle (noch nicht im App-Code):
//    enum ClaudeStore.MissedDayAnswer { case makeUp, extend, leave }
//    ClaudeStore.answerMissedDay(itemId:day:answer:writer:in:center:now:calendar:) -> Bool
//      makeUp: schreibt Eintrag ohne Notiz (ChallengeEntryWriter.complete) + madeUpDays + askedDays
//      extend: extendedBy += 1 + askedDays;  leave: nur askedDays;  danach genau eine Meldung .claudeStoreDidChange
//      Fehlschlag (Schreiben scheitert, unbekannte Kennung): false, nichts gemerkt, keine Meldung.
//    Tage im Speicher als JJJJ-MM-TT (Ortszeit).
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class ClaudeAnswerMissedDayTests: XCTestCase {

    private typealias Json = [String: Any]
    private let cal = TranscriptTestSupport.berlin
    private let now = TranscriptTestSupport.date("2026-12-09T12:00:00+01:00")   // Tag 4 von 7, Start 2026-12-06
    private let itemId = "claude.frage-aaaaaa"
    private var defaults: UserDefaults!
    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUp() async throws {
        try await super.setUp()
        let name = "ClaudeAnswerMissedDayTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: name) }
        container = try CardTestSupport.makeContainer()
        context = ModelContext(container)
        let impulses: [Json] = (1...7).map { ["text": "Tag \($0)", "moment": "day"] }
        let item: Json = ["kind": "challenge", "itemId": itemId, "revision": 1, "title": "Frage", "symbol": "📵",
                          "startDate": "2026-12-06", "stages": [["days": 7, "content": ["type": "impulses", "impulses": impulses]]]]
        let raw: Json = ["format": "hhhaven.delivery/1", "deliveryId": "frage-1", "source": "claude",
                         "createdAt": "2026-12-05T15:00:00Z", "why": "Weil es passt.", "items": [item]]
        let delivery = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: raw))
        XCTAssertEqual(ClaudeStore.apply(delivery, in: defaults, lastSnapshotAt: nil, now: now, center: NotificationCenter()), .applied)
    }

    private var missed: Date { cal.startOfDay(for: TranscriptTestSupport.date("2026-12-06T12:00:00+01:00")) }
    private var stored: ClaudeStoredChallenge? { ClaudeStore.loadChallenges(from: defaults).first { $0.claude.itemId == itemId } }

    @discardableResult
    private func answer(_ a: ClaudeStore.MissedDayAnswer, day: Date? = nil, id: String? = nil,
                        writer: ChallengeEntryWriter? = nil, center: NotificationCenter = NotificationCenter()) -> Bool {
        ClaudeStore.answerMissedDay(itemId: id ?? itemId, day: day ?? missed, answer: a,
                                    writer: writer ?? ChallengeEntryWriter(context: context), in: defaults, center: center,
                                    now: now, calendar: cal)
    }

    private func posts(_ center: NotificationCenter, _ body: () -> Void) -> Int {
        var n = 0
        let token = center.addObserver(forName: .claudeStoreDidChange, object: nil, queue: nil) { _ in n += 1 }
        defer { center.removeObserver(token) }
        body()
        return n
    }

    private func logs() -> [TrackerLog] { (try? context.fetch(FetchDescriptor<TrackerLog>())) ?? [] }

    // MARK: - Antworten

    /// Verhalten (AC-2): Nachholen schreibt einen Eintrag ohne Notiz fuer den Tag und merkt Tag als nachgeholt und gefragt; eine Meldung.
    func testMakeUpWritesEntryAndRemembersDay() {
        let center = NotificationCenter()
        var ok = false
        let n = posts(center) { ok = answer(.makeUp, center: center) }
        XCTAssertTrue(ok)
        XCTAssertEqual(n, 1, ".claudeStoreDidChange genau einmal")
        XCTAssertEqual(logs().count, 1)
        XCTAssertTrue(cal.isDate(logs().first!.timestamp, inSameDayAs: missed), "Eintrag liegt am gefragten Tag")
        XCTAssertNil(logs().first?.note, "ohne Notiz")
        XCTAssertEqual(stored?.madeUpDays, ["2026-12-06"])
        XCTAssertEqual(stored?.askedDays, ["2026-12-06"])
        XCTAssertTrue((stored?.extendedBy ?? 0) == 0, "Nachholen verlaengert nicht")
    }

    /// Verhalten (AC-3): Verlaengern zaehlt extendedBy um 1 hoch (auch bei zweiter Antwort) und merkt den Tag; kein Eintrag.
    func testExtendRaisesExtendedByAndRemembersDay() {
        XCTAssertTrue(answer(.extend))
        XCTAssertEqual(stored?.extendedBy, 1)
        XCTAssertEqual(stored?.askedDays, ["2026-12-06"])
        XCTAssertTrue(answer(.extend, day: cal.date(byAdding: .day, value: 1, to: missed)!))
        XCTAssertEqual(stored?.extendedBy, 2)
        XCTAssertEqual(Set(stored?.askedDays ?? []), ["2026-12-06", "2026-12-07"])
        XCTAssertEqual(logs().count, 0)
        XCTAssertNil(stored?.madeUpDays)
    }

    /// Verhalten (AC-4): So lassen merkt nur den Tag; weder Eintrag noch Verlaengerung noch Nachholen.
    func testLeaveOnlyRemembersDay() {
        let center = NotificationCenter()
        var ok = false
        let n = posts(center) { ok = answer(.leave, center: center) }
        XCTAssertTrue(ok)
        XCTAssertEqual(n, 1)
        XCTAssertEqual(stored?.askedDays, ["2026-12-06"])
        XCTAssertTrue((stored?.extendedBy ?? 0) == 0)
        XCTAssertNil(stored?.madeUpDays)
        XCTAssertEqual(logs().count, 0)
    }

    // MARK: - Fehlschlag

    /// Verhalten: Scheitert das Schreiben beim Nachholen, merkt sich nichts: Speicher unveraendert, keine Meldung, die Frage bleibt.
    func testMakeUpFailureRemembersNothing() {
        struct Boom: Error {}
        let failing = ChallengeEntryWriter(context: context, save: { _ in throw Boom() })
        let before = defaults.data(forKey: "claudeChallenges")
        let center = NotificationCenter()
        var ok = true
        let n = posts(center) { ok = answer(.makeUp, writer: failing, center: center) }
        XCTAssertFalse(ok)
        XCTAssertEqual(n, 0)
        XCTAssertEqual(defaults.data(forKey: "claudeChallenges"), before, "Bytes unveraendert")
        XCTAssertEqual(logs().count, 0)
    }

    /// Verhalten: Eine unbekannte Kennung schreibt nichts und meldet nichts.
    func testUnknownItemIdWritesNothing() {
        let before = defaults.data(forKey: "claudeChallenges")
        let center = NotificationCenter()
        var ok = true
        let n = posts(center) { ok = answer(.leave, id: "claude.gibt-es-nicht", center: center) }
        XCTAssertFalse(ok)
        XCTAssertEqual(n, 0)
        XCTAssertEqual(defaults.data(forKey: "claudeChallenges"), before)
    }

    // MARK: - Zusammenspiel (AC-5)

    /// Verhalten: Nach der Antwort auf den ersten Tag zeigt die Karte den naechsten ausgelassenen Tag (je Tag eine Frage).
    func testNextMissedDayAfterAnswer() throws {
        func item() throws -> ChallengeTodayItem {
            let f = try XCTUnwrap(stored)
            return try XCTUnwrap(ChallengeTodayState.items(frames: [f], entryDaysByItemId: [:], notesByItemId: [:], today: now,
                                                           calendar: cal, locale: Locale(identifier: "de_DE")).first)
        }
        XCTAssertEqual(try item().missedDay, missed)
        XCTAssertTrue(answer(.leave))
        XCTAssertEqual(try item().missedDay, cal.date(byAdding: .day, value: 1, to: missed))
    }
}
