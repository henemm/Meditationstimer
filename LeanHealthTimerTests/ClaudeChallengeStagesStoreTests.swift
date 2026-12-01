//
//  ClaudeChallengeStagesStoreTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #63 Runde 63-4a (AC-1 bis AC-7, AC-10): Challenge-Ablage als Stufen, Altbestand bleibt lesbar.
//  Spec: DOCS/specs/features/feature-63-4a-tagesaufgabe.md
//
//  VERTRAG (vom QA-Writer festgelegt, soweit die Spec es offen laesst):
//    struct ClaudeStoredStage: Codable, Equatable {
//        enum Content: Codable, Equatable { case impulses([ClaudeChallenge.Impulse]) }   // JSON {"type":"impulses","impulses":[...]}
//        var days: Int
//        var content: Content
//    }
//    ClaudeStoredChallenge: title, symbol, description, startDate, stages: [ClaudeStoredStage], claude  (Memberwise-Init in dieser Reihenfolge)
//    Dekodieren ohne `stages`: Altformat (days + impulses) = eine Impuls-Stufe. Kodiert wird nur `stages`.
//    ClaudeStore.loadChallenges liest Element fuer Element; unbekannte Inhaltsart laesst nur das Element fallen.
//

import XCTest
@testable import Lean_Health_Timer

final class ClaudeChallengeStagesStoreTests: XCTestCase {

    private typealias Json = [String: Any]

    private let key = "claudeChallenges"
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// Wörtliche Kopie der Struktur von `ClaudeStoredChallenge` vor Runde 63-4a (Stand 63-2).
    private struct LegacyStoredChallenge: Codable, Equatable {
        var title: String
        var symbol: String
        var description: String?
        var startDate: String
        var days: Int
        var impulses: [ClaudeChallenge.Impulse]
        var claude: ClaudeOrigin
    }

    // MARK: - Hilfen

    private func makeDefaults() -> UserDefaults {
        let name = "ClaudeChallengeStagesStoreTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: name) }
        return defaults
    }

    private func fixtureData() throws -> Data {
        let bundle = Bundle(for: ClaudeChallengeStagesStoreTests.self)
        let url = try XCTUnwrap(bundle.url(forResource: "challenges-63-2", withExtension: "json"),
                                "Fixture challenges-63-2.json fehlt im Test-Bundle")
        return try Data(contentsOf: url)
    }

    private func imp(_ text: String, _ moment: ClaudeChallenge.Impulse.Moment = .day, _ q: String? = nil) -> ClaudeChallenge.Impulse {
        ClaudeChallenge.Impulse(text: text, moment: moment, question: q)
    }

    private func origin(_ id: String, rev: Int = 1, why: String, pkg: (String, String)? = nil, at: Double) -> ClaudeOrigin {
        ClaudeOrigin(itemId: id, revision: rev, why: why, packageId: pkg?.0, packageName: pkg?.1,
                     deliveredAt: Date(timeIntervalSinceReferenceDate: at))
    }

    /// Der reale 63-2-Bestand, wie ihn der alte Encoder geschrieben hat.
    private func legacyList() -> [LegacyStoredChallenge] {
        [
            LegacyStoredChallenge(
                title: "Bewusst essen", symbol: "🍎", description: "Sieben Tage lang achtsam essen.",
                startDate: "2026-11-14", days: 3,
                impulses: [imp("Iss die erste Mahlzeit ohne Handy."),
                           imp("Kaue heute jeden Bissen langsam.", .evening, "Was hast du geschmeckt?"),
                           imp("Lege zwischen den Bissen das Besteck ab.")],
                claude: origin("claude.essen-aaaaaa", why: "Weil es passt.", at: 784_000_000)),
            LegacyStoredChallenge(
                title: "Atempause", symbol: "🌬️", description: nil, startDate: "2026-11-20", days: 2,
                impulses: [imp("Atme dreimal tief durch."), imp("Atme vor dem Schlafen bewusst aus.", .evening)],
                claude: origin("claude.atem-bbbbbb", rev: 2, why: "Kurze Pausen helfen.", at: 784_100_000)),
            LegacyStoredChallenge(
                title: "Draußen sein", symbol: "🌳", description: "Jeden Tag kurz an die frische Luft.",
                startDate: "2026-12-01", days: 2,
                impulses: [imp("Geh zehn Minuten vor die Tür.", .day, "Wie war die Luft?"),
                           imp("Schau in den Himmel.", .evening, "Was hast du gesehen?")],
                claude: origin("claude.draussen-cccccc", why: "Bewegung tut gut.", pkg: ("pkg-woche", "Wochenpaket"), at: 784_200_000)),
        ]
    }

    private func impulses(_ stage: ClaudeStoredStage) -> [ClaudeChallenge.Impulse] {
        if case .impulses(let list) = stage.content { return list }
        return []
    }

    private func assertSame(_ new: ClaudeStoredChallenge, _ old: LegacyStoredChallenge,
                            file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(new.title, old.title, file: file, line: line)
        XCTAssertEqual(new.symbol, old.symbol, file: file, line: line)
        XCTAssertEqual(new.description, old.description, file: file, line: line)
        XCTAssertEqual(new.startDate, old.startDate, file: file, line: line)
        XCTAssertEqual(new.claude, old.claude, file: file, line: line)
        XCTAssertEqual(new.stages.count, 1, file: file, line: line)
        XCTAssertEqual(new.stages.first?.days, old.days, file: file, line: line)
        XCTAssertEqual(new.stages.first.map(impulses), old.impulses, file: file, line: line)
    }

    private func stageChallenge(title: String = "Neu", id: String = "claude.neu-dddddd") -> ClaudeStoredChallenge {
        ClaudeStoredChallenge(
            title: title, symbol: "🌱", description: "Beschreibung", startDate: "2026-12-05",
            stages: [ClaudeStoredStage(days: 2, content: .impulses([imp("Eins"), imp("Zwei", .evening, "Wie war es?")]))],
            claude: origin(id, why: "Darum.", at: 785_000_000))
    }

    private func deliveryItem(_ id: String, title: String) -> Json {
        ["kind": "challenge", "itemId": id, "revision": 1, "title": title, "symbol": "🍀", "startDate": "2026-12-10",
         "stages": [["days": 2, "content": ["type": "impulses", "impulses": [
            ["text": "Erster", "moment": "day"], ["text": "Zweiter", "moment": "evening", "question": "Und?"]]]]]]
    }

    private func delivery(_ id: String, items: [Json]) throws -> ClaudeDelivery {
        let raw: Json = ["format": "hhhaven.delivery/1", "deliveryId": id, "source": "claude",
                         "createdAt": "2026-11-13T10:15:00Z", "why": "Weil es passt.", "items": items]
        return try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: raw))
    }

    // MARK: - AC-1

    /// Verhalten: Eine Challenge im 63-2-Format wird als eine Impuls-Stufe gelesen, nichts geht verloren.
    func testLegacyChallengeReadAsOneImpulseStage() throws {
        let old = legacyList()[0]
        let data = try JSONEncoder().encode(old)
        let new = try JSONDecoder().decode(ClaudeStoredChallenge.self, from: data)
        assertSame(new, old)
        XCTAssertEqual(impulses(new.stages[0]).count, 3)
        XCTAssertEqual(impulses(new.stages[0])[1].moment, .evening)
        XCTAssertEqual(impulses(new.stages[0])[1].question, "Was hast du geschmeckt?")
    }

    // MARK: - AC-2

    /// Verhalten: Der echte Altbestand liegt in den App-Einstellungen und alle drei Challenges bleiben lesbar.
    func testLegacyFixtureKeepsAllChallenges() throws {
        let defaults = makeDefaults()
        defaults.set(try fixtureData(), forKey: key)
        let loaded = ClaudeStore.loadChallenges(from: defaults)
        let old = legacyList()
        XCTAssertEqual(loaded.count, 3)
        for (n, o) in old.enumerated() where n < loaded.count { assertSame(loaded[n], o) }
        XCTAssertEqual(loaded.map(\.claude.itemId), ["claude.essen-aaaaaa", "claude.atem-bbbbbb", "claude.draussen-cccccc"])
        XCTAssertEqual(loaded.last?.claude.packageId, "pkg-woche")
    }

    // MARK: - AC-3

    /// Verhalten: Die Fixture ist echt, sie entspricht dem, was der alte Encoder schrieb.
    func testFixtureMatchesOldEncoderOutput() throws {
        let encoded = try JSONEncoder().encode(legacyList())
        let fromOld = try JSONDecoder().decode([ClaudeStoredChallenge].self, from: encoded)
        let fromFixture = try JSONDecoder().decode([ClaudeStoredChallenge].self, from: try fixtureData())
        XCTAssertEqual(fromOld.count, 3)
        XCTAssertEqual(fromOld, fromFixture)

        let oldKeys = (try JSONSerialization.jsonObject(with: encoded) as? [Json] ?? []).map { Set($0.keys) }
        let fixKeys = (try JSONSerialization.jsonObject(with: try fixtureData()) as? [Json] ?? []).map { Set($0.keys) }
        XCTAssertEqual(oldKeys, fixKeys, "gleiche Felder je Element wie der alte Encoder")
    }

    // MARK: - AC-4

    /// Verhalten: Neu gespeichert wird nur noch im Stufenformat; Lesen gibt denselben Wert zurueck.
    func testNewStorageWritesStagesAndRoundTrips() throws {
        let c = stageChallenge()
        let data = try JSONEncoder().encode(c)
        let obj = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? Json)
        XCTAssertNil(obj["days"])
        XCTAssertNil(obj["impulses"])
        let stages = try XCTUnwrap(obj["stages"] as? [Json])
        XCTAssertEqual(stages.count, 1)
        XCTAssertEqual(stages[0]["days"] as? Int, 2)
        let content = try XCTUnwrap(stages[0]["content"] as? Json)
        XCTAssertEqual(content["type"] as? String, "impulses")
        XCTAssertEqual((content["impulses"] as? [Json])?.count, 2)
        XCTAssertEqual(try JSONDecoder().decode(ClaudeStoredChallenge.self, from: data), c)
    }

    // MARK: - AC-5

    /// Verhalten: Eine Liste aus altem und neuem Format ist vollstaendig lesbar.
    func testMixedLegacyAndStageListReadable() throws {
        let legacy = try JSONSerialization.jsonObject(with: try JSONEncoder().encode(legacyList()[0]))
        let new = try JSONSerialization.jsonObject(with: try JSONEncoder().encode(stageChallenge()))
        let defaults = makeDefaults()
        defaults.set(try JSONSerialization.data(withJSONObject: [legacy, new]), forKey: key)
        let loaded = ClaudeStore.loadChallenges(from: defaults)
        XCTAssertEqual(loaded.map(\.claude.itemId), ["claude.essen-aaaaaa", "claude.neu-dddddd"])
        assertSame(loaded[0], legacyList()[0])
        XCTAssertEqual(loaded[1], stageChallenge())
    }

    // MARK: - AC-6

    /// Verhalten: Ein kaputtes Element faellt allein weg; ist die Ablage keine Liste, bleibt sie "nicht lesbar".
    func testBrokenElementDropsOnlyItself() throws {
        let first = try JSONSerialization.jsonObject(with: try JSONEncoder().encode(legacyList()[0]))
        var broken = try XCTUnwrap(try JSONSerialization.jsonObject(with: try JSONEncoder().encode(stageChallenge(id: "claude.kaputt-eeeeee"))) as? Json)
        var stages = try XCTUnwrap(broken["stages"] as? [Json])
        stages[0]["content"] = ["type": "unknown"]
        broken["stages"] = stages
        let last = try JSONSerialization.jsonObject(with: try JSONEncoder().encode(stageChallenge()))
        let defaults = makeDefaults()
        defaults.set(try JSONSerialization.data(withJSONObject: [first, broken, last]), forKey: key)
        XCTAssertEqual(ClaudeStore.loadChallenges(from: defaults).map(\.claude.itemId),
                       ["claude.essen-aaaaaa", "claude.neu-dddddd"])

        let bad = makeDefaults()
        let raw = Data("{\"a\":1}".utf8)
        bad.set(raw, forKey: key)
        XCTAssertTrue(ClaudeStore.loadChallenges(from: bad).isEmpty)
        let result = ClaudeStore.apply(try delivery("bad-1", items: [deliveryItem("claude.x-ffffff", title: "X")]),
                                       in: bad, lastSnapshotAt: nil, now: now, center: NotificationCenter())
        XCTAssertEqual(result, ClaudeStore.unreadableResult)
        XCTAssertEqual(bad.data(forKey: key), raw, "nichts geschrieben")
    }

    // MARK: - AC-7

    /// Verhalten: Eine neue Lieferung auf dem Altbestand behaelt alle alten Challenges und schreibt das Stufenformat.
    func testDeliveryWithLegacyStoreKeepsAndMigratesAll() throws {
        let defaults = makeDefaults()
        defaults.set(try fixtureData(), forKey: key)
        let d = try delivery("mig-1", items: [deliveryItem("claude.neu-dddddd", title: "Neu geliefert")])
        let result = ClaudeStore.apply(d, in: defaults, lastSnapshotAt: nil, now: now, center: NotificationCenter())
        XCTAssertEqual(result, .applied)

        let data = try XCTUnwrap(defaults.data(forKey: key))
        let objs = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [Json])
        XCTAssertEqual(objs.count, 4)
        for o in objs {
            XCTAssertNotNil(o["stages"], "Stufenformat")
            XCTAssertNil(o["days"])
            XCTAssertNil(o["impulses"])
        }
        let loaded = ClaudeStore.loadChallenges(from: defaults)
        XCTAssertEqual(loaded.map(\.claude.itemId),
                       ["claude.essen-aaaaaa", "claude.atem-bbbbbb", "claude.draussen-cccccc", "claude.neu-dddddd"])
        for (n, o) in legacyList().enumerated() { assertSame(loaded[n], o) }
        XCTAssertEqual(loaded[3].title, "Neu geliefert")
    }

    // MARK: - AC-10

    /// Verhalten: Die Challenges liegen weiter nur unter "claudeChallenges"; kein neuer Schluessel.
    func testChallengeStorageKeyUnchanged() throws {
        XCTAssertEqual(ClaudeStore.challengesKey, "claudeChallenges")
        let name = "ClaudeChallengeStagesStoreTests.keys.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: name) }
        XCTAssertTrue((defaults.persistentDomain(forName: name) ?? [:]).isEmpty)

        let d = try delivery("key-1", items: [deliveryItem("claude.neu-dddddd", title: "Neu")])
        XCTAssertEqual(ClaudeStore.apply(d, in: defaults, lastSnapshotAt: nil, now: now, center: NotificationCenter()), .applied)

        let keys = Set((defaults.persistentDomain(forName: name) ?? [:]).keys)
        XCTAssertEqual(keys, ["claudeChallenges", "workoutProgramSets", "atemPresets", "claudeState"])
        XCTAssertEqual(ClaudeStore.loadChallenges(from: defaults).map(\.claude.itemId), ["claude.neu-dddddd"])
    }
}
