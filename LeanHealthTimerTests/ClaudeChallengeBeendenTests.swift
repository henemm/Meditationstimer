//
//  ClaudeChallengeBeendenTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #210 (S3/11): Challenge beenden. Spec: DOCS/specs/features/feature-210-loeschen-beenden.md (AC-3, AC-4, AC-7, AC-8).
//
//  VERTRAG (aus der Spec): `ClaudeStore.endChallenge(itemId: String, in: UserDefaults = .standard, center: NotificationCenter? = .default)`.
//  Entfernt nur den Rahmen aus "claudeChallenges", schreibt nur bei Aenderung, postet `.claudeStoreDidChange` genau einmal;
//  bei unlesbarem Speicher oder unbekannter itemId: nichts schreiben, nichts posten.
//
//  Die Rahmen entstehen ueber den echten Annahmeweg (`ClaudeStore.apply`), nicht von Hand gebaut.
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class ClaudeChallengeBeendenTests: XCTestCase {

    private typealias Json = [String: Any]

    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let key = "claudeChallenges"
    private let idA = "claude.handy-aaaaaa"
    private let idB = "claude.essen-bbbbbb"

    // MARK: - Hilfen

    private func makeDefaults() -> UserDefaults {
        let name = "ClaudeChallengeBeendenTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: name) }
        return defaults
    }

    private func challengeItem(_ id: String, title: String) -> Json {
        let impulses: [Json] = (1...3).map { ["text": "Tag \($0): \(title)", "moment": "day"] }
        return ["kind": "challenge", "itemId": id, "revision": 1, "title": title, "symbol": "📵",
                "startDate": "2026-12-06",
                "stages": [["days": 3, "content": ["type": "impulses", "impulses": impulses]]]]
    }

    private func delivery(_ id: String, items: [Json]) throws -> ClaudeDelivery {
        let raw: Json = ["format": "hhhaven.delivery/1", "deliveryId": id, "source": "claude",
                         "createdAt": "2026-12-05T15:00:00Z", "why": "Weil es passt.", "items": items]
        do { return try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: raw)) }
        catch { XCTFail("Lieferung \(id) nicht lesbar: \(error)"); throw error }
    }

    @discardableResult
    private func storeApply(_ d: ClaudeDelivery, _ defaults: UserDefaults, center: NotificationCenter = NotificationCenter())
        -> ClaudeApplyResult {
        ClaudeStore.apply(d, in: defaults, lastSnapshotAt: nil, now: now, center: center)
    }

    private func seedTwo(_ defaults: UserDefaults) throws {
        XCTAssertEqual(storeApply(try delivery("seed-1", items: [challengeItem(idA, title: "Handy beim Essen weg"),
                                                                  challengeItem(idB, title: "Bewusst essen")]), defaults),
                       .applied, "Vorbedingung: beide Rahmen angenommen")
    }

    private func countPosts(_ center: NotificationCenter, _ body: () -> Void) -> Int {
        var posts = 0
        let token = center.addObserver(forName: .claudeStoreDidChange, object: nil, queue: nil) { _ in posts += 1 }
        defer { center.removeObserver(token) }
        body()
        return posts
    }

    // MARK: - AC-3

    /// Verhalten: Beenden entfernt nur die gewaehlte Challenge, die andere bleibt in gleicher Reihenfolge; genau eine Meldung;
    /// Zustand, Listen und Erinnerungen bleiben unveraendert.
    func testEndChallengeRemovesOnlyThatFrame() throws {
        let defaults = makeDefaults()
        try seedTwo(defaults)
        let others = ["claudeState", "workoutProgramSets", "atemPresets", "smartReminders"].map { ($0, defaults.data(forKey: $0)) }
        let center = NotificationCenter()

        let posts = countPosts(center) { ClaudeStore.endChallenge(itemId: idA, in: defaults, center: center) }

        XCTAssertEqual(ClaudeStore.loadChallenges(from: defaults).map(\.claude.itemId), [idB], "nur B bleibt")
        XCTAssertEqual(posts, 1, ".claudeStoreDidChange genau einmal")
        for (k, data) in others { XCTAssertEqual(defaults.data(forKey: k), data, "\(k) darf sich nicht aendern") }
    }

    /// Verhalten: Eine unbekannte Kennung schreibt nichts und meldet nichts.
    func testEndChallengeUnknownItemIdWritesNothing() throws {
        let defaults = makeDefaults()
        try seedTwo(defaults)
        let before = defaults.data(forKey: key)
        XCTAssertNotNil(before, "Vorbedingung: Rahmen gespeichert")
        let center = NotificationCenter()

        let posts = countPosts(center) { ClaudeStore.endChallenge(itemId: "claude.gibt-es-nicht", in: defaults, center: center) }

        XCTAssertEqual(defaults.data(forKey: key), before, "Bytes unveraendert")
        XCTAssertEqual(posts, 0, "keine Meldung")
    }

    /// Verhalten: Ist der Speicher unlesbar (kaputte Daten), bleiben die Bytes unangetastet und es wird nichts gemeldet.
    func testEndChallengeUnreadableStoreWritesNothing() throws {
        let defaults = makeDefaults()
        let broken = Data("das ist kein json".utf8)
        defaults.set(broken, forKey: key)
        let center = NotificationCenter()

        let posts = countPosts(center) { ClaudeStore.endChallenge(itemId: idA, in: defaults, center: center) }

        XCTAssertEqual(defaults.data(forKey: key), broken, "kaputte Bytes bleiben")
        XCTAssertEqual(posts, 0, "keine Meldung")
    }

    // MARK: - AC-4

    /// Verhalten: Beenden laesst Tracker und alle drei Eintraege stehen (Kalender bleibt); der Tracker bleibt aus den Listen.
    func testEndChallengeKeepsTrackerAndLogs() throws {
        let defaults = makeDefaults()
        try seedTwo(defaults)
        let container = try ModelContainer(for: Schema([Tracker.self, TrackerLog.self]),
                                           configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
        let context = ModelContext(container)
        let tracker = Tracker(name: "Handy beim Essen weg", icon: "📵", type: .good, trackingMode: .yesNo,
                              isActive: true, displayOrder: 0)
        tracker.challengeItemId = idA
        context.insert(tracker)
        for i in 0..<3 {
            context.insert(TrackerLog(timestamp: now.addingTimeInterval(Double(i) * 86_400), value: nil, note: "Tag \(i + 1)", tracker: tracker))
        }
        try context.save()
        XCTAssertEqual(tracker.logs.count, 3, "Vorbedingung")

        ClaudeStore.endChallenge(itemId: idA, in: defaults, center: NotificationCenter())

        let trackers = try context.fetch(FetchDescriptor<Tracker>())
        XCTAssertEqual(trackers.count, 1, "Tracker bleibt")
        XCTAssertEqual(trackers.first?.challengeItemId, idA)
        XCTAssertEqual(trackers.first?.logs.count, 3, "alle drei Eintraege bleiben")
        XCTAssertEqual(try context.fetch(FetchDescriptor<TrackerLog>()).count, 3)
        XCTAssertTrue(try context.fetch(FetchDescriptor<Tracker>(predicate: ChallengeTrackerFilter.visible)).isEmpty,
                      "Challenge-Tracker bleibt aus den Tracker-Listen")
        XCTAssertEqual(ClaudeStore.loadChallenges(from: defaults).map(\.claude.itemId), [idB], "Rahmen A ist weg")
    }

    // MARK: - AC-7

    /// Verhalten: Alle neuen Texte stehen in DE und EN wörtlich wie in der Freigabe, `state: translated`; `%@` in beiden Sprachen.
    func testNewStringsHaveGermanAndEnglish() throws {
        let url = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent()
            .appendingPathComponent("../Meditationstimer iOS/Localizable.xcstrings").standardized
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? Json)
        let strings = try XCTUnwrap(root["strings"] as? [String: Json])

        func unit(_ entry: Json, _ lang: String) -> (value: String, state: String)? {
            let loc = (entry["localizations"] as? Json)?[lang] as? Json
            guard let u = loc?["stringUnit"] as? Json, let v = u["value"] as? String else { return nil }
            return (v, u["state"] as? String ?? "")
        }

        let expected: [(de: String, en: String, placeholder: Bool)] = [
            ("Challenge beenden", "End Challenge", false),
            ("„%@“ beenden?", "End “%@”?", true),
            ("Die Karte verschwindet aus „Heute“. Bisherige Tage bleiben im Kalender.",
             "The card disappears from “Today”. Past days stay in the calendar.", false),
            ("„%@“ löschen?", "Delete “%@”?", true),
            ("Das lässt sich nicht rückgängig machen.", "This can’t be undone.", false),
        ]
        for e in expected {
            let hit = strings.values.first { unit($0, "de")?.value == e.de }
            let entry = try XCTUnwrap(hit, "Kein Schluessel mit deutschem Text: \(e.de)")
            XCTAssertEqual(unit(entry, "de")?.state, "translated", "DE state: \(e.de)")
            XCTAssertEqual(unit(entry, "en")?.value, e.en, "EN wörtlich: \(e.de)")
            XCTAssertEqual(unit(entry, "en")?.state, "translated", "EN state: \(e.de)")
            if e.placeholder {
                XCTAssertTrue(e.de.contains("%@") && (unit(entry, "en")?.value.contains("%@") ?? false), "Platzhalter in beiden Sprachen")
            }
        }
        // Vorhandene Knoepfe bleiben unveraendert.
        XCTAssertEqual(unit(try XCTUnwrap(strings["Delete"]), "de")?.value, "Löschen")
        XCTAssertEqual(unit(try XCTUnwrap(strings["Delete"]), "en")?.value, "Delete")
        let endButton = strings.values.first { unit($0, "de")?.value == "Beenden" && unit($0, "en")?.value == "End" }
        XCTAssertNotNil(endButton, "Knopf Beenden/End fehlt")
    }

    // MARK: - AC-8

    /// Verhalten: Nach dem Beenden hat eine Ruecknahme derselben Kennung keine Wirkung (Rahmen fehlt schon).
    func testWithdrawalAfterEndIsNoEffect() throws {
        let defaults = makeDefaults()
        try seedTwo(defaults)
        ClaudeStore.endChallenge(itemId: idA, in: defaults, center: NotificationCenter())
        XCTAssertEqual(ClaudeStore.loadChallenges(from: defaults).map(\.claude.itemId), [idB], "Vorbedingung: A beendet")

        let result = storeApply(try delivery("w-1", items: [["kind": "withdrawal", "itemId": idA]]), defaults)

        XCTAssertEqual(result, .noEffect)
        XCTAssertEqual(ClaudeStore.loadChallenges(from: defaults).map(\.claude.itemId), [idB])
    }

    /// Verhalten (gewollt, keine Grabsteine): Liefert Claude dieselbe Kennung mit neuer Lieferung erneut, erscheint die Challenge wieder.
    func testRedeliveryAfterEndRestoresFrame() throws {
        let defaults = makeDefaults()
        try seedTwo(defaults)
        ClaudeStore.endChallenge(itemId: idA, in: defaults, center: NotificationCenter())
        XCTAssertEqual(ClaudeStore.loadChallenges(from: defaults).map(\.claude.itemId), [idB], "Vorbedingung: A beendet")

        let result = storeApply(try delivery("again-1", items: [challengeItem(idA, title: "Handy beim Essen weg")]), defaults)

        XCTAssertEqual(result, .applied)
        XCTAssertEqual(Set(ClaudeStore.loadChallenges(from: defaults).map(\.claude.itemId)), [idA, idB])
    }

    /// Verhalten: Das Abbild fuer den Dienst (Abschrift aus dem aktuellen Bestand) kennt die beendete Challenge nicht
    /// und bleibt sonst gleich.
    func testStateForServiceOmitsEndedChallenge() throws {
        let defaults = makeDefaults()
        try seedTwo(defaults)
        ClaudeStore.endChallenge(itemId: idA, in: defaults, center: NotificationCenter())

        let input = TranscriptBuilder.readCurrent(defaults: defaults)
        let data = TranscriptBuilder.build(sets: input.sets, presets: input.presets, claudeExercises: input.claudeExercises,
                                           log: input.log, diary: input.diary, streaks: input.streaks, now: now)
        let text = String(decoding: data, as: UTF8.self)

        XCTAssertFalse(text.contains(idA), "beendete Challenge darf im Abbild nicht stehen")
        XCTAssertFalse(text.contains("Handy beim Essen weg"), "Titel der beendeten Challenge darf nicht im Abbild stehen")
        XCTAssertEqual(ClaudeStore.loadChallenges(from: defaults).map(\.claude.itemId), [idB], "Gegenprobe: B bleibt im Bestand")
    }
}
