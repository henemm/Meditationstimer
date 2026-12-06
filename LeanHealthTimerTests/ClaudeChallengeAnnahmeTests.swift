//
//  ClaudeChallengeAnnahmeTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #63 Runde 63-2: einstufige Impuls-Challenge von Claude annehmen, ersetzen, zuruecknehmen.
//  Spec: DOCS/specs/features/feature-63-2-challenge-annahme.md (AC-1 bis AC-11).
//
//  VERTRAG FUER DEN DEVELOPER (vom QA-Writer festgelegt, soweit die Spec es offen laesst):
//
//  1. Lesemodell `ClaudeChallenge` (Equatable):
//       itemId, revision, title, symbol, description: String?, startDate: String ("JJJJ-MM-TT", unveraendert),
//       days: Int, impulses: [ClaudeChallenge.Impulse]
//     `ClaudeChallenge.Impulse`: `text: String`, `moment` (String oder Enum; die Tests vergleichen
//     `String(describing:)` mit "day"/"evening"), `question: String?`. `ClaudeItem.challenge(ClaudeChallenge)`.
//  2. `ClaudeStoredChallenge` (Codable, Equatable) mit denselben Feldern wie `ClaudeChallenge` (ausser itemId/revision,
//     die stehen in `claude`) plus `claude: ClaudeOrigin`; `impulses` ist ebenfalls `[ClaudeChallenge.Impulse]`.
//  3. `ClaudeApplyState.challenges: [ClaudeStoredChallenge] = []` (am Ende, Vorgabewert).
//  4. Kern: `applyChallenge(_ c: ClaudeChallenge, from d: ClaudeDelivery, to state: inout ClaudeApplyState) -> ClaudeApplyResult`.
//  5. Speicher: Schluessel "claudeChallenges" (JSON-Liste), `ClaudeStore.loadChallenges(from: UserDefaults) -> [ClaudeStoredChallenge]`.
//

import XCTest
@testable import Lean_Health_Timer

final class ClaudeChallengeAnnahmeTests: XCTestCase {

    private typealias Json = [String: Any]

    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let key = "claudeChallenges"
    private let otherKeys = ["workoutProgramSets", "atemPresets", "smartReminders", "claudeState"]
    private let stagePlanText = "Stufenpläne und Ziele kann die App noch nicht annehmen."

    // MARK: - Hilfen

    private func makeDefaults() -> UserDefaults {
        let name = "ClaudeChallengeAnnahmeTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: name) }
        return defaults
    }

    private func contractsDir(_ sub: String, file: StaticString = #filePath) -> URL {
        URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/\(sub)").standardized
    }

    /// Rohe Lieferung (das Feld `delivery`) einer Beispieldatei.
    private func sampleRaw(_ sub: String, _ name: String) throws -> Json {
        let data = try Data(contentsOf: contractsDir(sub).appendingPathComponent(name))
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? Json, name)
        return try XCTUnwrap(root["delivery"] as? Json, "\(name): delivery fehlt")
    }

    private func read(_ raw: Json) throws(ClaudeDeliveryError) -> ClaudeDelivery {
        try ClaudeDelivery.read(try! JSONSerialization.data(withJSONObject: raw))
    }

    private func challengeItem(_ id: String = "claude.essen-aaaaaa", rev: Int = 1, title: String = "Bewusst essen",
                               symbol: String = "🍎", description: String? = "Sieben Tage.",
                               start: String = "2026-11-14", days: Int = 3, impulseCount: Int? = nil) -> Json {
        let impulses: [Json] = (1...max(impulseCount ?? days, 1)).map { n in
            var i: Json = ["text": "Tag \(n): \(title)", "moment": n % 2 == 0 ? "evening" : "day"]
            if n % 2 == 0 { i["question"] = "Was hast du bemerkt?" }
            return i
        }
        var j: Json = ["kind": "challenge", "itemId": id, "revision": rev, "title": title, "symbol": symbol,
                       "startDate": start,
                       "stages": [["days": days, "content": ["type": "impulses", "impulses": impulses]]]]
        if let description { j["description"] = description }
        return j
    }

    private func exerciseItem(_ id: String, category: String = "core") -> Json {
        ["kind": "exercise", "itemId": id, "revision": 1, "name": "Vierfüßler", "category": category,
         "effect": "Rumpf", "instructions": "Langsam"]
    }

    private func reminderItem(_ id: String) -> Json {
        ["kind": "reminder", "itemId": id, "revision": 1, "title": "Rücken A", "message": "Zeit für Rücken A.",
         "time": "18:00", "weekdays": ["monday"], "lookbackHours": 12, "target": ["type": "meditation"]]
    }

    private func trackerItem(_ id: String) -> Json {
        ["kind": "tracker", "itemId": id, "revision": 1, "name": "Wasser", "symbol": "💧",
         "type": "good", "mode": "counter", "dailyGoal": 6]
    }

    private func withdrawal(item: String? = nil, package: String? = nil) -> Json {
        var j: Json = ["kind": "withdrawal"]
        if let item { j["itemId"] = item }
        if let package { j["packageId"] = package }
        return j
    }

    private func rawDelivery(_ id: String, items: [Json], package: (String, String)? = nil) -> Json {
        var json: Json = ["format": "hhhaven.delivery/1", "deliveryId": id, "source": "claude",
                          "createdAt": "2026-11-13T10:15:00Z", "why": "Weil es passt.", "items": items]
        if let package { json["package"] = ["packageId": package.0, "name": package.1] }
        return json
    }

    private func delivery(_ id: String, items: [Json], package: (String, String)? = nil) throws -> ClaudeDelivery {
        do { return try read(rawDelivery(id, items: items, package: package)) }
        catch { XCTFail("Lieferung \(id) nicht lesbar: \(error.code)"); throw error }
    }

    private func empty() -> ClaudeApplyState { ClaudeApplyState(sets: [], presets: [], exercises: [], log: []) }

    private func run(_ d: ClaudeDelivery, _ state: ClaudeApplyState) -> (ClaudeApplyState, ClaudeApplyResult) {
        apply(d, to: state, lastSnapshotAt: nil, now: now)
    }

    private func challengeOf(_ d: ClaudeDelivery, at index: Int = 0) throws -> ClaudeChallenge {
        guard case .challenge(let c) = try XCTUnwrap(d.items[safe: index]) else {
            XCTFail("erwartet .challenge, war \(d.items[index])"); throw ClaudeDeliveryError(code: "TEST", reason: "kein challenge")
        }
        return c
    }

    private func impulseTuples(_ list: [ClaudeChallenge.Impulse]) -> [String] {
        list.map { "\($0.text)|\(String(describing: $0.moment))|\($0.question ?? "-")" }
    }

    private func rawImpulseTuples(_ raw: Json) -> [String] {
        let stage = ((raw["stages"] as? [Json]) ?? []).first ?? [:]
        let content = stage["content"] as? Json ?? [:]
        return ((content["impulses"] as? [Json]) ?? []).map {
            "\($0["text"] as? String ?? "")|\($0["moment"] as? String ?? "")|\($0["question"] as? String ?? "-")"
        }
    }

    private func codeOf(_ raw: Json) -> String? {
        do { _ = try read(raw); return nil } catch { return error.code }
    }

    private func rejectionCode(_ r: ClaudeApplyResult) -> String? {
        if case .rejected(let code, _) = r { return code }
        return nil
    }

    private func snapshot(_ defaults: UserDefaults) -> [String: Data?] {
        var result: [String: Data?] = [:]
        for k in otherKeys + [key] { result[k] = defaults.data(forKey: k) }
        return result
    }

    // MARK: - AC-1 Leser, einstufig

    /// Verhalten (AC-1): Die drei einstufigen Impuls-Beispiele werden mit allen Feldern der Datei gelesen.
    func testReadChallengeSingleStageSamples() throws {
        for name in ["challenge-one-day.json", "challenge-week.json", "challenge-ninety-days.json"] {
            let raw = try sampleRaw("valid", name)
            let rawItem = try XCTUnwrap((raw["items"] as? [Json])?.first, name)
            let d: ClaudeDelivery
            do { d = try read(raw) } catch { return XCTFail("\(name): nicht lesbar (\(error.code))") }
            let c = try challengeOf(d)
            let stage = try XCTUnwrap((rawItem["stages"] as? [Json])?.first, name)
            let days = (stage["days"] as? NSNumber)?.intValue
            XCTAssertEqual(c.itemId, rawItem["itemId"] as? String, name)
            XCTAssertEqual(c.revision, (rawItem["revision"] as? NSNumber)?.intValue, name)
            XCTAssertEqual(c.title, rawItem["title"] as? String, name)
            XCTAssertEqual(c.symbol, rawItem["symbol"] as? String, name)
            XCTAssertEqual(c.description, rawItem["description"] as? String, name)
            XCTAssertEqual(c.startDate, rawItem["startDate"] as? String, name)
            XCTAssertEqual(c.days, days, name)
            XCTAssertEqual(c.impulses.count, days, "\(name): Impulse genau days")
            XCTAssertEqual(impulseTuples(c.impulses), rawImpulseTuples(rawItem), name)
        }
    }

    /// Verhalten (AC-1): Das Startdatum bleibt der Kalendertag-Text der Datei (kein Datum um Mitternacht).
    func testReadChallengeKeepsStartDateAsCalendarDay() throws {
        let d = try delivery("start-1", items: [challengeItem(start: "2026-11-14")])
        let c = try challengeOf(d)
        XCTAssertEqual(c.startDate, "2026-11-14")
        XCTAssertTrue(type(of: c.startDate) == String.self)
    }

    // MARK: - AC-2 Ziele (S7 #175: Impuls-Stufen werden angenommen, Ziel-Stufen erst S8)

    /// Verhalten (S7 AC-4): Stufen mit Ziel lehnt die App weiter ganz ab, auch neben einem gueltigen Element.
    func testReadChallengeGoalStagesStillNotSupported() throws {
        for name in ["challenge-goal-noalc.json", "challenge-six-stages.json", "challenge-stages-plan.json"] {
            let raw = try sampleRaw("valid", name)
            do {
                _ = try read(raw)
                XCTFail("\(name): haette KIND_NOT_SUPPORTED liefern muessen")
            } catch {
                XCTAssertEqual(error.code, "KIND_NOT_SUPPORTED", name)
                XCTAssertEqual(error.reason, stagePlanText, name)
            }
            // gueltiges Element daneben: die ganze Lieferung faellt
            var mixed = raw
            let planItems = try XCTUnwrap(raw["items"] as? [Json])
            mixed["items"] = [exerciseItem("claude.ex-aaaaaa")] + planItems
            XCTAssertEqual(codeOf(mixed), "KIND_NOT_SUPPORTED", "\(name) gemischt")
        }
    }

    // MARK: - #175 S7 Stufen nacheinander

    private func impulseStage(days: Int, count: Int? = nil, from first: Int = 1) -> Json {
        let impulses: [Json] = (0..<(count ?? days)).map { ["text": "Tag \(first + $0)", "moment": "day"] }
        return ["days": days, "content": ["type": "impulses", "impulses": impulses]]
    }

    private func stagedDelivery(_ stages: [Json]) -> Json {
        var item = challengeItem()
        item["stages"] = stages
        return rawDelivery("stages-\(UUID().uuidString)", items: [item])
    }

    private func firstChallenge(_ raw: Json) throws -> ClaudeChallenge {
        try challengeOf(try read(raw))
    }

    /// Verhalten (S7 AC-1/AC-4): "Dehnen einfuehren" mit drei Impuls-Stufen wird angenommen (heute KIND_NOT_SUPPORTED).
    func testReadChallengeImpulseStagesAreAccepted() throws {
        let raw = try sampleRaw("valid", "challenge-dehnen-einfuehren.json")
        let c: ClaudeChallenge
        do { c = try firstChallenge(raw) } catch { return XCTFail("nicht lesbar: \(error)") }
        XCTAssertEqual(c.title, "Dehnen einführen")
        XCTAssertEqual(c.days, 14)
        XCTAssertEqual(c.impulses.count, 14)
        XCTAssertEqual(c.stageDays, [3, 4, 7])
        XCTAssertTrue(c.impulses[0].text.contains("Waden"))
        XCTAssertTrue(c.impulses[13].text.contains("Zeit, die dir am besten passt"))
    }

    /// Verhalten (S7 AC-3): Die Raster-Beispiele Meditation einueben (7/7/14) und Abendroutine (5/7/9) werden angenommen.
    func testRasterMeditationUndAbendroutineAngenommen() throws {
        let cases: [(String, [Int], String)] = [("challenge-meditation-einueben.json", [7, 7, 14], "day"),
                                                ("challenge-abendroutine.json", [5, 7, 9], "evening")]
        for (name, stages, moment) in cases {
            let c: ClaudeChallenge
            do { c = try firstChallenge(try sampleRaw("valid", name)) } catch { return XCTFail("\(name): \(error)") }
            XCTAssertEqual(c.stageDays, stages, name)
            XCTAssertEqual(c.days, stages.reduce(0, +), name)
            XCTAssertEqual(c.impulses.count, c.days, name)
            XCTAssertTrue(c.impulses.allSatisfy { String(describing: $0.moment) == moment }, name)
        }
    }

    /// Verhalten (S7 AC-4): Ein Ziel erst in Stufe 2 lehnt die ganze Challenge ab (nicht halb annehmen).
    func testGoalStageAfterImpulseStageIsNotSupported() {
        let goal: Json = ["days": 7, "content": ["type": "goal", "goal": ["type": "meditation", "minutes": 5]]]
        XCTAssertEqual(codeOf(stagedDelivery([impulseStage(days: 3), goal])), "KIND_NOT_SUPPORTED")
    }

    /// Verhalten (S7 AC-4): Stimmt in einer Stufe die Impulszahl nicht zu den Tagen, ist die Lieferung nicht lesbar.
    func testStageWithWrongImpulseCountIsCannotRead() {
        XCTAssertEqual(codeOf(stagedDelivery([impulseStage(days: 3), impulseStage(days: 4, count: 3, from: 4)])), "APP_CANNOT_READ")
        XCTAssertEqual(codeOf(stagedDelivery([impulseStage(days: 3, count: 4), impulseStage(days: 4, from: 4)])), "APP_CANNOT_READ")
    }

    /// Verhalten (S7 AC-4): Ein unbekannter Inhaltstyp in einer spaeteren Stufe ist nicht lesbar.
    func testUnknownStageContentTypeIsCannotRead() {
        let unknown: Json = ["days": 4, "content": ["type": "tracker_goal"]]
        XCTAssertEqual(codeOf(stagedDelivery([impulseStage(days: 3), unknown])), "APP_CANNOT_READ")
    }

    /// Verhalten (S7 AC-4): Gespeicherte Altdaten ohne `stageDays` bleiben lesbar (nil); mit Feld bleibt es erhalten.
    func testStoredChallengeWithoutStageDaysStillDecodes() throws {
        let impulses = [ClaudeChallenge.Impulse(text: "Tag 1", moment: .day, question: nil)]
        let origin = ClaudeOrigin(itemId: "claude.alt-aaaaaa", revision: 1, why: "", packageId: nil, packageName: nil,
                                  deliveredAt: now)
        let old = ClaudeStoredChallenge(title: "Alt", symbol: "🌿", description: nil, startDate: "2026-11-14", days: 1,
                                        impulses: impulses, claude: origin)
        var json = try XCTUnwrap(try JSONSerialization.jsonObject(with: JSONEncoder().encode(old)) as? Json)
        json.removeValue(forKey: "stageDays")
        let decoded = try JSONDecoder().decode(ClaudeStoredChallenge.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(decoded.stageDays)
        XCTAssertEqual(decoded.title, "Alt")

        let staged = ClaudeStoredChallenge(title: "Neu", symbol: "🌿", description: nil, startDate: "2026-11-14", days: 14,
                                           impulses: impulses, claude: origin, stageDays: [3, 4, 7])
        let back = try JSONDecoder().decode(ClaudeStoredChallenge.self, from: JSONEncoder().encode(staged))
        XCTAssertEqual(back.stageDays, [3, 4, 7])
    }

    /// Verhalten (S7): Einstufige Challenges haben kein `stageDays` (Bestand wie vorher).
    func testSingleStageHasNoStageDays() throws {
        let c = try firstChallenge(try sampleRaw("valid", "challenge-week.json"))
        XCTAssertNil(c.stageDays)
    }

    /// Verhalten (S7): Beim Anwenden einer Stufen-Challenge landet `stageDays` in der gespeicherten Challenge.
    func testApplyKeepsStageDays() throws {
        let d = try read(try sampleRaw("valid", "challenge-dehnen-einfuehren.json"))
        let (state, _) = run(d, empty())
        XCTAssertEqual(state.challenges.first?.stageDays, [3, 4, 7])
        XCTAssertEqual(state.challenges.first?.days, 14)
    }

    // MARK: - AC-3 kaputte Felder

    /// Verhalten (AC-3): Kaputte oder fehlende Felder einer einstufigen Challenge ergeben APP_CANNOT_READ.
    func testReadChallengeBrokenFieldsAreCannotRead() throws {
        func raw(_ mutate: (inout Json) -> Void) -> Json {
            var item = challengeItem()
            mutate(&item)
            return rawDelivery("broken-\(UUID().uuidString)", items: [item])
        }
        func stage(_ item: inout Json, _ change: (inout Json) -> Void) {
            var stages = item["stages"] as! [Json]
            change(&stages[0])
            item["stages"] = stages
        }
        let cases: [(String, Json)] = [
            ("title fehlt", raw { $0.removeValue(forKey: "title") }),
            ("itemId fehlt", raw { $0.removeValue(forKey: "itemId") }),
            ("revision keine Zahl", raw { $0["revision"] = "eins" }),
            ("Startdatum falsches Format", raw { $0["startDate"] = "14.11.2026" }),
            ("Startdatum kein Kalendertag", raw { $0["startDate"] = "2026-02-30" }),
            ("zu wenige Impulse", raw { stage(&$0) { $0["days"] = 4 } }),   // days 4, 3 Impulse
            ("zu viele Impulse", raw { stage(&$0) { $0["days"] = 2 } }),    // days 2, 3 Impulse
            ("moment unbekannt", raw {
                stage(&$0) {
                    var c = $0["content"] as! Json
                    var imps = c["impulses"] as! [Json]
                    imps[0]["moment"] = "morning"
                    c["impulses"] = imps
                    $0["content"] = c
                }
            }),
            ("Stufenliste leer", raw { $0["stages"] = [Json]() }),
            ("content.type unbekannt", raw { stage(&$0) { $0["content"] = ["type": "tracker_goal"] } }),
        ]
        for (ctx, json) in cases { XCTAssertEqual(codeOf(json), "APP_CANNOT_READ", ctx) }

        let files = ["challenge-title-missing.json", "challenge-impulse-count.json", "challenge-impulse-extra.json",
                     "challenge-moment-unknown.json", "challenge-no-stage.json", "challenge-content-tracker.json",
                     "challenge-start-format.json", "challenge-start-invalid-date.json"]
        for name in files {
            XCTAssertEqual(codeOf(try sampleRaw("invalid", name)), "APP_CANNOT_READ", name)
        }
    }

    // MARK: - AC-4 Dienstgrenzen

    /// Verhalten (AC-4): Jede invalid/challenge-*-Datei endet gelesen, als APP_CANNOT_READ oder KIND_NOT_SUPPORTED, ohne Absturz.
    func testInvalidChallengeSamplesNeverCrashAndAreClassified() throws {
        let readable = "gelesen"
        let expected: [String: String] = [
            "challenge-title-missing.json": "APP_CANNOT_READ",
            "challenge-impulse-count.json": "APP_CANNOT_READ",
            "challenge-impulse-extra.json": "APP_CANNOT_READ",
            "challenge-moment-unknown.json": "APP_CANNOT_READ",
            "challenge-no-stage.json": "APP_CANNOT_READ",
            "challenge-question-with-question-field.json": "APP_CANNOT_READ",
            "challenge-content-tracker.json": "APP_CANNOT_READ",
            "challenge-start-format.json": "APP_CANNOT_READ",
            "challenge-start-invalid-date.json": "APP_CANNOT_READ",
            "challenge-days-91.json": "APP_CANNOT_READ",       // 90 Impulse bei days 91
            "challenge-days-zero.json": "APP_CANNOT_READ",      // 1 Impuls bei days 0
            "challenge-goal-minutes-181.json": "KIND_NOT_SUPPORTED",
            "challenge-goal-minutes-zero.json": "KIND_NOT_SUPPORTED",
            "challenge-goal-tracker-unknown.json": "KIND_NOT_SUPPORTED",
            "challenge-goal-tracker-with-minutes.json": "KIND_NOT_SUPPORTED",
            "challenge-goal-type-unknown.json": "KIND_NOT_SUPPORTED",
            "challenge-goal-with-impulses.json": "KIND_NOT_SUPPORTED",
            "challenge-stages-91.json": "KIND_NOT_SUPPORTED",
            "challenge-stages-seven.json": "KIND_NOT_SUPPORTED",
            "challenge-impulse-text-301.json": readable,        // Laenge prueft der Dienst
            "challenge-question-121.json": readable,
            "challenge-start-in-past.json": readable,
            "challenge-start-too-late.json": readable,
        ]
        let dir = contractsDir("invalid")
        let files = try FileManager.default.contentsOfDirectory(atPath: dir.path)
            .filter { $0.hasPrefix("challenge-") && $0.hasSuffix(".json") }.sorted()
        XCTAssertEqual(files, expected.keys.sorted(), "Zuordnung deckt genau die Beispieldateien ab")
        for name in files {
            XCTAssertEqual(codeOf(try sampleRaw("invalid", name)) ?? readable, expected[name], name)
        }
    }

    // MARK: - AC-5 anhaengen

    /// Verhalten (AC-5): Eine neue Challenge wird mit allen Feldern und der Herkunft in den Zustand uebernommen.
    func testApplyChallengeAppendsNew() throws {
        let d = try delivery("c-1", items: [challengeItem()], package: ("pkg-1", "Essen-Paket"))
        let (state, result) = run(d, empty())
        XCTAssertEqual(result, .applied)
        XCTAssertEqual(state.challenges.count, 1)
        let stored = try XCTUnwrap(state.challenges.first)
        let c = try challengeOf(d)
        XCTAssertEqual(stored.title, c.title)
        XCTAssertEqual(stored.symbol, c.symbol)
        XCTAssertEqual(stored.description, c.description)
        XCTAssertEqual(stored.startDate, "2026-11-14")
        XCTAssertEqual(stored.days, 3)
        XCTAssertEqual(impulseTuples(stored.impulses), impulseTuples(c.impulses))
        XCTAssertEqual(stored.claude.itemId, "claude.essen-aaaaaa")
        XCTAssertEqual(stored.claude.revision, 1)
        XCTAssertEqual(stored.claude.why, "Weil es passt.")
        XCTAssertEqual(stored.claude.packageId, "pkg-1")
        XCTAssertEqual(stored.claude.packageName, "Essen-Paket")
        XCTAssertEqual(stored.claude.deliveredAt, d.createdAt)
    }

    // MARK: - AC-6 Revision

    /// Verhalten (AC-6): Eine hoehere Revision ersetzt den Rahmen an derselben Stelle.
    func testApplyChallengeHigherRevisionReplaces() throws {
        let other = try delivery("o-1", items: [challengeItem("claude.zweite-aaaaaa", title: "Zweite")])
        let first = try delivery("r-1", items: [challengeItem(rev: 1)])
        var (state, _) = run(first, empty())
        state = run(other, state).0
        let titleOfSecond = state.challenges[1].title
        let v2 = try delivery("r-2", items: [challengeItem(rev: 2, title: "Neu", symbol: "🥗", description: "Anders.",
                                                           start: "2026-12-01", days: 5)])
        let (after, result) = run(v2, state)
        XCTAssertEqual(result, .applied)
        XCTAssertEqual(after.challenges.count, 2)
        let replaced = after.challenges[0]
        XCTAssertEqual(replaced.claude.itemId, "claude.essen-aaaaaa")
        XCTAssertEqual(replaced.claude.revision, 2)
        XCTAssertEqual(replaced.title, "Neu")
        XCTAssertEqual(replaced.symbol, "🥗")
        XCTAssertEqual(replaced.description, "Anders.")
        XCTAssertEqual(replaced.startDate, "2026-12-01")
        XCTAssertEqual(replaced.days, 5)
        XCTAssertEqual(replaced.impulses.count, 5)
        XCTAssertEqual(after.challenges[1].title, titleOfSecond, "andere Challenge unberuehrt")
    }

    /// Verhalten (AC-6): Gleiche oder aeltere Revision aendert nichts.
    func testApplyChallengeSameOrOlderRevisionNoEffect() throws {
        let (state, _) = run(try delivery("n-1", items: [challengeItem(rev: 2)]), empty())
        for (n, rev) in [(2, 2), (3, 1)] {
            let d = try delivery("n-\(n)-x", items: [challengeItem(rev: rev, title: "Anders")])
            let (after, result) = run(d, state)
            XCTAssertEqual(result, .noEffect, "Revision \(rev)")
            XCTAssertEqual(after.challenges, state.challenges, "Revision \(rev)")
        }
    }

    /// Verhalten (AC-6): Dieselbe Kennung zweimal in einer Lieferung ergibt nur einen Rahmen.
    func testApplyChallengeSameItemIdTwiceInOneDelivery() throws {
        let d = try delivery("twice", items: [challengeItem(rev: 1), challengeItem(rev: 1, title: "Doppelt")])
        let (state, result) = run(d, empty())
        XCTAssertEqual(result, .applied)
        XCTAssertEqual(state.challenges.count, 1)
        XCTAssertEqual(state.challenges.first?.title, "Bewusst essen")
    }

    // MARK: - AC-7 alles oder nichts

    /// Verhalten (AC-7): Wird ein anderes Element abgelehnt, bleibt auch die Challenge-Liste unberuehrt.
    func testRejectedDeliveryKeepsChallengesUntouched() throws {
        let d = try delivery("rej", items: [challengeItem(), exerciseItem("claude.ex-aaaaaa", category: "unbekannt")])
        let (state, result) = run(d, empty())
        XCTAssertEqual(rejectionCode(result), "CATEGORY_UNKNOWN")
        XCTAssertTrue(state.challenges.isEmpty)
    }

    // MARK: - AC-8 Ruecknahme

    private func seededWithTwo() throws -> ClaudeApplyState {
        var state = empty()
        state = run(try delivery("s-1", items: [challengeItem("claude.a-aaaaaa", title: "A")]), state).0
        state = run(try delivery("s-2", items: [challengeItem("claude.b-bbbbbb", title: "B")]), state).0
        return state
    }

    /// Verhalten (AC-8): Die Ruecknahme per Kennung entfernt genau diesen Rahmen, ohne iPhone-Sperre.
    func testWithdrawalByItemIdRemovesChallenge() throws {
        let state = try seededWithTwo()
        let (after, result) = run(try delivery("w-1", items: [withdrawal(item: "claude.a-aaaaaa")]), state)
        XCTAssertEqual(result, .applied)
        XCTAssertEqual(after.challenges.map(\.claude.itemId), ["claude.b-bbbbbb"])
        // auch weit nach dem letzten iPhone-Stand: keine Sperre fuer Challenges
        let (late, lateResult) = apply(try delivery("w-1b", items: [withdrawal(item: "claude.b-bbbbbb")]), to: after,
                                       lastSnapshotAt: now.addingTimeInterval(86_400), now: now)
        XCTAssertEqual(lateResult, .applied)
        XCTAssertTrue(late.challenges.isEmpty)
    }

    /// Verhalten (AC-8): Die Ruecknahme per Paket entfernt Rahmen, Erinnerung und Gewohnheit des Pakets, nicht fremde.
    func testWithdrawalByPackageIdRemovesAllChallengesOfPackage() throws {
        var state = try seededWithTwo()
        let pkg = try delivery("p-1", items: [challengeItem("claude.p1-aaaaaa", title: "P1"),
                                              challengeItem("claude.p2-aaaaaa", title: "P2"),
                                              reminderItem("claude.rem-aaaaaa"), trackerItem("claude.trk-aaaaaa")],
                               package: ("pkg-9", "Paket"))
        state = run(pkg, state).0
        XCTAssertEqual(state.challenges.count, 4)
        let (after, result) = run(try delivery("p-2", items: [withdrawal(package: "pkg-9")]), state)
        XCTAssertEqual(result, .applied)
        XCTAssertEqual(after.challenges.map(\.claude.itemId), ["claude.a-aaaaaa", "claude.b-bbbbbb"])
        XCTAssertTrue(after.reminders.isEmpty)
        XCTAssertTrue(after.trackers.isEmpty)
    }

    /// Verhalten (AC-8): Trifft die Ruecknahme nur eine Challenge, zaehlt das als Wirkung.
    func testWithdrawalOnlyChallengeIsApplied() throws {
        let state = try seededWithTwo()
        let (_, result) = run(try delivery("o-w", items: [withdrawal(item: "claude.b-bbbbbb")]), state)
        XCTAssertEqual(result, .applied)
    }

    /// Verhalten (AC-8): Zweite Ruecknahme und unbekannte Kennung haben keine Wirkung; andere Rahmen bleiben.
    func testWithdrawalWithoutHitIsNoEffect() throws {
        let state = try seededWithTwo()
        let (once, _) = run(try delivery("h-1", items: [withdrawal(item: "claude.a-aaaaaa")]), state)
        let (twice, second) = run(try delivery("h-2", items: [withdrawal(item: "claude.a-aaaaaa")]), once)
        XCTAssertEqual(second, .noEffect)
        XCTAssertEqual(twice.challenges, once.challenges)
        let (unknown, third) = run(try delivery("h-3", items: [withdrawal(item: "claude.gibt-es-nicht")]), once)
        XCTAssertEqual(third, .noEffect)
        XCTAssertEqual(unknown.challenges.map(\.claude.itemId), ["claude.b-bbbbbb"])
    }

    // MARK: - AC-9 Speicher

    private func storeApply(_ d: ClaudeDelivery, _ defaults: UserDefaults, center: NotificationCenter = NotificationCenter())
        -> ClaudeApplyResult {
        ClaudeStore.apply(d, in: defaults, lastSnapshotAt: nil, now: now, center: center)
    }

    /// Verhalten (AC-9): Eine angenommene Challenge steht im Speicher, wird gelesen und meldet die Aenderung.
    func testStoreWritesChallengesOnApplied() throws {
        let defaults = makeDefaults()
        let center = NotificationCenter()
        var posts = 0
        let token = center.addObserver(forName: .claudeStoreDidChange, object: nil, queue: nil) { _ in posts += 1 }
        defer { center.removeObserver(token) }
        let result = storeApply(try delivery("st-1", items: [challengeItem()]), defaults, center: center)
        XCTAssertEqual(result, .applied)
        XCTAssertNotNil(defaults.data(forKey: key))
        let loaded = ClaudeStore.loadChallenges(from: defaults)
        XCTAssertEqual(loaded.map(\.claude.itemId), ["claude.essen-aaaaaa"])
        XCTAssertEqual(loaded.first?.title, "Bewusst essen")
        XCTAssertEqual(posts, 1)
    }

    /// Verhalten (AC-9): Bei noEffect (gleiche Revision, bekannte Lieferung) und Ablehnung bleibt der Speicher unberuehrt.
    func testStoreDoesNotWriteOnNoEffectOrRejected() throws {
        let defaults = makeDefaults()
        XCTAssertEqual(storeApply(try delivery("ne-1", items: [challengeItem()]), defaults), .applied)
        let stored = defaults.data(forKey: key)
        // gleiche Revision, neue Lieferung
        XCTAssertEqual(storeApply(try delivery("ne-2", items: [challengeItem(title: "Anders")]), defaults), .noEffect)
        // bekannte Lieferung noch einmal
        _ = storeApply(try delivery("ne-1", items: [challengeItem()]), defaults)
        XCTAssertEqual(defaults.data(forKey: key), stored)
        // Ablehnung mit gueltiger Challenge daneben
        let rejected = storeApply(try delivery("ne-3", items: [challengeItem("claude.neu-aaaaaa"),
                                                               exerciseItem("claude.ex-aaaaaa", category: "unbekannt")]), defaults)
        XCTAssertEqual(rejectionCode(rejected), "CATEGORY_UNKNOWN")
        XCTAssertEqual(defaults.data(forKey: key), stored)
        XCTAssertEqual(ClaudeStore.loadChallenges(from: defaults).count, 1)
    }

    /// Verhalten (AC-9): Nach der Ruecknahme fehlt der Rahmen im Speicher.
    func testStoreWithdrawalRemovesFromStore() throws {
        let defaults = makeDefaults()
        _ = storeApply(try delivery("sw-1", items: [challengeItem("claude.a-aaaaaa"), challengeItem("claude.b-bbbbbb")]), defaults)
        XCTAssertEqual(storeApply(try delivery("sw-2", items: [withdrawal(item: "claude.a-aaaaaa")]), defaults), .applied)
        XCTAssertEqual(ClaudeStore.loadChallenges(from: defaults).map(\.claude.itemId), ["claude.b-bbbbbb"])
    }

    /// Verhalten (AC-9): Ist die gespeicherte Liste unlesbar, wird abgelehnt und nichts veraendert.
    func testStoreUnreadableChallengesRejectsAndChangesNothing() throws {
        let defaults = makeDefaults()
        defaults.set(Data("das ist kein json".utf8), forKey: key)
        let before = snapshot(defaults)
        let result = storeApply(try delivery("un-1", items: [challengeItem()]), defaults)
        XCTAssertEqual(rejectionCode(result), "LIST_UNREADABLE")
        XCTAssertEqual(snapshot(defaults), before)
        XCTAssertTrue(ClaudeStore.loadChallenges(from: defaults).isEmpty, "unlesbar liest sich als leere Liste")
        XCTAssertEqual(defaults.data(forKey: key), Data("das ist kein json".utf8), "Lesen schreibt nichts")
    }

    // MARK: - AC-10 Zeitzone

    /// Verhalten (AC-10): Das Startdatum bleibt in jeder Zeitzone der Text 2026-11-14.
    func testStartDateSurvivesStoreInAnyTimeZone() throws {
        let original = NSTimeZone.default
        defer { NSTimeZone.default = original }
        for zone in ["Pacific/Auckland", "America/Los_Angeles"] {
            NSTimeZone.default = TimeZone(identifier: zone)!
            let defaults = makeDefaults()
            let result = storeApply(try delivery("tz-\(zone)", items: [challengeItem(start: "2026-11-14")]), defaults)
            XCTAssertEqual(result, .applied, zone)
            XCTAssertEqual(ClaudeStore.loadChallenges(from: defaults).first?.startDate, "2026-11-14", zone)
        }
    }

    // MARK: - AC-11 Kern rein, nichts anderes aendert sich

    /// Verhalten (AC-11): Der Kern rechnet rein: gleiche Eingabe gibt gleiches Ergebnis, ohne Speicher und ohne Datei-Import.
    func testCoreChallengeIsPure() throws {
        let d = try delivery("pure-1", items: [challengeItem()])
        let c = try challengeOf(d)
        var a = empty(), b = empty()
        XCTAssertEqual(applyChallenge(c, from: d, to: &a), .applied)
        XCTAssertEqual(applyChallenge(c, from: d, to: &b), .applied)
        XCTAssertEqual(a, b)
        XCTAssertEqual(applyChallenge(c, from: d, to: &a), .noEffect)
        var w = a
        XCTAssertEqual(applyWithdrawal(ClaudeWithdrawal(itemId: "claude.essen-aaaaaa", packageId: nil), to: &w,
                                       lastSnapshotAt: nil), .applied)
        XCTAssertTrue(w.challenges.isEmpty)
        let url = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent()
            .appendingPathComponent("../Meditationstimer iOS/Models/ClaudeApply.swift").standardized
        let text = try String(contentsOf: url, encoding: .utf8)
        XCTAssertTrue(text.contains("applyChallenge"), "Kern enthaelt applyChallenge")
        let imports = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.hasPrefix("import ") }
        XCTAssertEqual(Set(imports), ["import Foundation"])
    }

    /// Verhalten (AC-11): Eine Challenge-Lieferung laesst Programme, Atemuebungen, Uebungen, Erinnerungen und Gewohnheiten unveraendert.
    func testChallengeLeavesOtherListsUntouched() throws {
        let seed = try delivery("seed", items: [exerciseItem("claude.ex-aaaaaa"), reminderItem("claude.rem-aaaaaa"),
                                                trackerItem("claude.trk-aaaaaa")])
        let (before, seedResult) = run(seed, empty())
        XCTAssertEqual(seedResult, .applied)
        let (after, result) = run(try delivery("only-c", items: [challengeItem()]), before)
        XCTAssertEqual(result, .applied)
        XCTAssertEqual(after.sets, before.sets)
        XCTAssertEqual(after.presets, before.presets)
        XCTAssertEqual(after.exercises, before.exercises)
        XCTAssertEqual(after.reminders, before.reminders)
        XCTAssertEqual(after.trackers, before.trackers)
        XCTAssertEqual(after.trackerOps, before.trackerOps)
        XCTAssertEqual(after.challenges.count, 1)
    }
}

// MARK: - #170 Frage-Tag (kind)

extension ClaudeChallengeAnnahmeTests {

    private typealias J = [String: Any]

    private var questionText: String { "Was hat dich heute ruhig gemacht?" }

    /// Challenge mit 3 Tagen; `mutate` ändert den Eintrag von Tag 1.
    private func kindChallenge(_ mutate: (inout J) -> Void) -> J {
        var item = challengeItemRaw()
        var stages = item["stages"] as! [J]
        var content = stages[0]["content"] as! J
        var impulses = content["impulses"] as! [J]
        mutate(&impulses[0])
        content["impulses"] = impulses
        stages[0]["content"] = content
        item["stages"] = stages
        return ["format": "hhhaven.delivery/1", "deliveryId": "kind-1", "source": "claude",
                "createdAt": "2026-11-13T10:15:00Z", "why": "Weil es passt.", "items": [item]]
    }

    private func challengeItemRaw() -> J {
        let impulses: [J] = (1...3).map { ["text": "Tag \($0): Impuls", "moment": "day"] }
        return ["kind": "challenge", "itemId": "claude.frage-aaaaaa", "revision": 1, "title": "Ruhe", "symbol": "🌿",
                "startDate": "2026-11-14", "stages": [["days": 3, "content": ["type": "impulses", "impulses": impulses]]]]
    }

    private func firstImpulse(_ raw: J) throws -> ClaudeChallenge.Impulse {
        let d = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: raw))
        guard case .challenge(let c) = try XCTUnwrap(d.items.first) else { throw XCTSkip("keine challenge") }
        return try XCTUnwrap(c.impulses.first)
    }

    private func readCode(_ raw: J) -> String? { codeOf(raw) }

    /// Verhalten (AC-1): Ohne `kind` ist der Tag ein Impuls.
    func testKindMissingReadsAsImpulse() throws {
        let i = try firstImpulse(kindChallenge { _ in })
        XCTAssertEqual(i.kind, .impulse)
    }

    /// Verhalten (AC-1): `kind: impulse` ist ein Impuls.
    func testKindImpulseReadsAsImpulse() throws {
        let i = try firstImpulse(kindChallenge { $0["kind"] = "impulse" })
        XCTAssertEqual(i.kind, .impulse)
    }

    /// Verhalten (AC-1): `kind: question` ist eine Frage, der Text bleibt unverändert.
    func testKindQuestionReadsAsQuestion() throws {
        let i = try firstImpulse(kindChallenge { $0["kind"] = "question"; $0["text"] = questionText })
        XCTAssertEqual(i.kind, .question)
        XCTAssertEqual(i.text, questionText)
    }

    /// Verhalten (AC-2): Ein unbekannter `kind`-Wert lehnt die Lieferung ab.
    func testUnknownKindRejected() {
        XCTAssertEqual(readCode(kindChallenge { $0["kind"] = "task" }), "APP_CANNOT_READ")
    }

    /// Verhalten (AC-2): Ein `kind`, der kein Text ist, lehnt die Lieferung ab.
    func testKindNotAStringRejected() {
        XCTAssertEqual(readCode(kindChallenge { $0["kind"] = 5 }), "APP_CANNOT_READ")
    }

    /// Verhalten (AC-2): Frage-Tag mit zusätzlichem `question` ist unzulässig.
    func testQuestionKindWithQuestionFieldRejected() {
        XCTAssertEqual(readCode(kindChallenge {
            $0["kind"] = "question"; $0["text"] = questionText; $0["question"] = "Noch eine?"
        }), "APP_CANNOT_READ")
    }

    /// Verhalten (AC-2): Leere Frage wird abgelehnt.
    func testQuestionTextEmptyRejected() {
        XCTAssertEqual(readCode(kindChallenge { $0["kind"] = "question"; $0["text"] = "" }), "APP_CANNOT_READ")
    }

    /// Verhalten (AC-2): Frage mit 301 Zeichen wird abgelehnt.
    func testQuestionTextOver300Rejected() {
        let long = String(repeating: "a", count: 301)
        XCTAssertEqual(readCode(kindChallenge { $0["kind"] = "question"; $0["text"] = long }), "APP_CANNOT_READ")
    }

    /// Verhalten (AC-2): Frage mit genau 300 Zeichen wird angenommen.
    func testQuestionText300Accepted() throws {
        let exact = String(repeating: "a", count: 300)
        let i = try firstImpulse(kindChallenge { $0["kind"] = "question"; $0["text"] = exact })
        XCTAssertEqual(i.kind, .question)
        XCTAssertEqual(i.text.count, 300)
    }

    // MARK: - #173 S6 Abendrueckblick (AC-3)

    /// Verhalten (AC-3): Die Beispieldatei Abendrueckblick hat 14 Fragen-Tage am Abend, die Frage steht in `text`.
    func testAbendrueckblickBeispieldateiHatVierzehnFragenAlsQuestion() throws {
        let raw = try sampleRaw("valid", "challenge-abendrueckblick.json")
        let d = try read(raw)
        guard case .challenge(let c) = try XCTUnwrap(d.items.first) else { return XCTFail("keine challenge") }
        XCTAssertEqual(c.title, "Abendrückblick")
        XCTAssertEqual(c.days, 14)
        XCTAssertEqual(c.impulses.count, 14)
        XCTAssertTrue(c.impulses.allSatisfy { $0.kind == .question })
        XCTAssertTrue(c.impulses.allSatisfy { String(describing: $0.moment) == "evening" })
        XCTAssertTrue(c.impulses.allSatisfy { $0.question == nil })
        XCTAssertEqual(c.impulses.first?.text, "Was hat dich heute zum Lächeln gebracht?")
        XCTAssertEqual(c.impulses.last?.text, "Was aus diesen vierzehn Abenden möchtest du behalten?")
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
