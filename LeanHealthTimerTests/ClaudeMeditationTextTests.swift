//
//  ClaudeMeditationTextTests.swift
//  LeanHealthTimerTests
//
//  #396: Satz fuer die freie Meditation von Claude: Lesen, Annehmen, Ruecknahme, Ablage, Abschrift.
//

import XCTest
@testable import Lean_Health_Timer

final class ClaudeMeditationTextTests: XCTestCase {
    typealias Json = [String: Any]
    private var defaults: UserDefaults!
    private var suite: String!

    override func setUp() {
        suite = "ClaudeMeditationTextTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
    }

    private func delivery(_ items: [Json], format: String = "hhhaven.delivery/4") throws -> ClaudeDelivery {
        let json: Json = ["format": format, "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
                          "createdAt": "2026-12-29T10:00:00Z", "why": "Bitte von Henning", "items": items]
        return try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: json))
    }

    private func text(_ t: String, id: String = "claude.satz-a", revision: Int = 1) -> Json {
        ["kind": "meditationText", "itemId": id, "revision": revision, "text": t]
    }

    private func withdrawal(_ id: String = "claude.satz-a") -> Json { ["kind": "withdrawal", "itemId": id] }

    private func state(intro: String = "") -> ClaudeApplyState {
        ClaudeApplyState(sets: [], presets: [], exercises: [], log: [], introText: intro)
    }

    private func run(_ d: ClaudeDelivery, _ s: ClaudeApplyState) -> (ClaudeApplyState, ClaudeApplyResult) {
        apply(d, to: s, lastSnapshotAt: nil, now: Date())
    }

    // MARK: - Lesen

    func testLeserTrimmtUndLiestSatz() throws {
        let d = try delivery([text("  Ruhig atmen.  ")])
        XCTAssertEqual(d.items, [.meditationText(ClaudeMeditationText(itemId: "claude.satz-a", revision: 1, text: "Ruhig atmen."))])
    }

    func testLeserLehntLeerenUndZuLangenSatzAb() {
        XCTAssertThrowsError(try delivery([text("   ")]))
        XCTAssertThrowsError(try delivery([text(String(repeating: "a", count: 301))]))
        XCTAssertNoThrow(try delivery([text(String(repeating: "a", count: 300))]))
    }

    func testLeserLehntZweiSaetzeJeLieferungAb() {
        XCTAssertThrowsError(try delivery([text("Eins."), text("Zwei.", id: "claude.satz-b")]))
    }

    // MARK: - Annehmen und Ruecknahme

    func testSatzErsetztEigenenUndMerktIhn() throws {
        let (s, r) = run(try delivery([text("Gelassen bleiben.")]), state(intro: "Mein Satz."))
        XCTAssertEqual(r, .applied)
        XCTAssertEqual(s.introText, "Gelassen bleiben.")
        XCTAssertEqual(s.meditationText?.previous, "Mein Satz.")
    }

    func testRuecknahmeStelltVorigenSatzWiederHer() throws {
        let (s1, _) = run(try delivery([text("Gelassen bleiben.")]), state(intro: "Mein Satz."))
        let (s2, r) = run(try delivery([withdrawal()], format: "hhhaven.delivery/1"), s1)
        XCTAssertEqual(r, .applied)
        XCTAssertEqual(s2.introText, "Mein Satz.")
        XCTAssertNil(s2.meditationText)
    }

    func testRuecknahmeOhneVorigenSatzLeertDasFeld() throws {
        let (s1, _) = run(try delivery([text("Gelassen bleiben.")]), state())
        let (s2, _) = run(try delivery([withdrawal()], format: "hhhaven.delivery/1"), s1)
        XCTAssertEqual(s2.introText, "")
    }

    func testRuecknahmeNachEigenerAenderungBehaeltHenningsSatz() throws {
        var (s1, _) = run(try delivery([text("Gelassen bleiben.")]), state(intro: "Alt."))
        s1.introText = "Neu von Henning."
        let (s2, r) = run(try delivery([withdrawal()], format: "hhhaven.delivery/1"), s1)
        XCTAssertEqual(r, .noEffect)
        XCTAssertEqual(s2.introText, "Neu von Henning.")
        XCTAssertNil(s2.meditationText, "Herkunft geloest")
    }

    func testAktualisierungBehaeltUrspruenglichenVorigenSatz() throws {
        let (s1, _) = run(try delivery([text("Eins.")]), state(intro: "Mein Satz."))
        let (s2, r) = run(try delivery([text("Zwei.", revision: 2)]), s1)
        XCTAssertEqual(r, .applied)
        XCTAssertEqual(s2.introText, "Zwei.")
        XCTAssertEqual(s2.meditationText?.previous, "Mein Satz.")
        let (s3, r3) = run(try delivery([text("Drei.", revision: 2)]), s2)
        XCTAssertEqual(r3, .noEffect, "gleiche Revision ohne Wirkung")
        XCTAssertEqual(s3.introText, "Zwei.")
    }

    func testNeuerSatzAndererKennungMerktSatzDavor() throws {
        let (s1, _) = run(try delivery([text("Eins.")]), state(intro: "Mein Satz."))
        let (s2, _) = run(try delivery([text("Zwei.", id: "claude.satz-b")]), s1)
        let (s3, _) = run(try delivery([withdrawal("claude.satz-b")], format: "hhhaven.delivery/1"), s2)
        XCTAssertEqual(s3.introText, "Eins.")
    }

    func testRuecknahmeFremderKennungOhneWirkung() throws {
        let (s1, _) = run(try delivery([text("Eins.")]), state(intro: "Mein Satz."))
        let (s2, r) = run(try delivery([withdrawal("claude.anderes")], format: "hhhaven.delivery/1"), s1)
        XCTAssertEqual(r, .noEffect)
        XCTAssertEqual(s2.introText, "Eins.")
    }

    // MARK: - Ablage und Abschrift

    func testStoreSchreibtSatzUndAbschriftZeigtHerkunft() throws {
        defaults.set("Mein Satz.", forKey: "introText")
        XCTAssertEqual(ClaudeStore.apply(try delivery([text("Gelassen bleiben.")]), in: defaults, lastSnapshotAt: nil, center: nil), .applied)
        XCTAssertEqual(defaults.string(forKey: "introText"), "Gelassen bleiben.")
        XCTAssertEqual(TranscriptBuilder.meditationText(defaults), ["text": "Gelassen bleiben.", "itemId": "claude.satz-a"])
        defaults.set("Eigener.", forKey: "introText")
        XCTAssertEqual(TranscriptBuilder.meditationText(defaults), ["text": "Eigener."], "geaendert: ohne itemId")
        XCTAssertEqual(ClaudeStore.apply(try delivery([withdrawal()], format: "hhhaven.delivery/1"), in: defaults,
                                         lastSnapshotAt: nil, center: nil), .noEffect)
        XCTAssertEqual(defaults.string(forKey: "introText"), "Eigener.")
        XCTAssertNil(defaults.data(forKey: ClaudeStore.meditationTextKey))
    }

    func testStoreRuecknahmeStelltWiederHer() throws {
        defaults.set("Mein Satz.", forKey: "introText")
        _ = ClaudeStore.apply(try delivery([text("Gelassen bleiben.")]), in: defaults, lastSnapshotAt: nil, center: nil)
        XCTAssertEqual(ClaudeStore.apply(try delivery([withdrawal()], format: "hhhaven.delivery/1"), in: defaults,
                                         lastSnapshotAt: nil, center: nil), .applied)
        XCTAssertEqual(defaults.string(forKey: "introText"), "Mein Satz.")
    }

    /// Abgestimmt mit #395: der aktuelle Satz steht in der Abschrift in derselben Form wie `intention.text` an der Sitzung
    /// (einzeilig, ohne Steuer- und Richtungszeichen); die Herkunft bleibt am ungeglaetteten Satz erkennbar.
    func testAbschriftSatzWieIntentionDerSitzung() throws {
        let raw = "Erste Zeile\nzweite\u{202E} Zeile"
        defaults.set(raw, forKey: "introText")
        let now = Date()
        var entry = SessionDiaryEntry(id: UUID(), startedAt: now.addingTimeInterval(-3600), kind: .meditation, programId: nil,
                                      durationSeconds: 600, completed: true, rating: nil, note: nil)
        entry.intention = raw
        let data = TranscriptBuilder.build(sets: [], presets: [], claudeExercises: [], log: [], diary: [entry],
                                           streaks: TranscriptStreaks(meditation: .init(current: 0, longest: 0),
                                                                      workout: .init(current: 0, longest: 0)),
                                           meditationText: TranscriptBuilder.meditationText(defaults), now: now)
        let root = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let current = try XCTUnwrap((root["meditationText"] as? [String: Any])?["text"] as? String)
        let sessions = try XCTUnwrap((root["history"] as? [String: Any])?["sessions"] as? [[String: Any]])
        let atSession = try XCTUnwrap((sessions.first?["intention"] as? [String: Any])?["text"] as? String)
        XCTAssertEqual(current, "Erste Zeile zweite Zeile")
        XCTAssertEqual(current, atSession, "aktueller Satz und Satz der Sitzung in gleicher Form")
    }

    func testAbschriftOhneSatzFehlt() {
        XCTAssertNil(TranscriptBuilder.meditationText(defaults))
        let data = TranscriptBuilder.build(sets: [], presets: [], claudeExercises: [], log: [], diary: [],
                                           streaks: TranscriptStreaks(meditation: .init(current: 0, longest: 0),
                                                                      workout: .init(current: 0, longest: 0)),
                                           meditationText: ["text": "Satz."], now: Date())
        let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        XCTAssertEqual(root?["meditationText"] as? [String: String], ["text": "Satz."])
    }
}
