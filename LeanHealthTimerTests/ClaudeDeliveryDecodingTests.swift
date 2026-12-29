//
//  ClaudeDeliveryDecodingTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #51 Schnitt 1: Lese-Modell fuer Lieferungen von Claude.
//  Oberflaeche laut docs/artifacts/feature-51-lieferung-annehmen/test-api-vertrag.md.
//  Es wird nur Contracts/deliveries/valid/ gelesen (AC-11).
//

import XCTest
@testable import Lean_Health_Timer

final class ClaudeDeliveryDecodingTests: XCTestCase {

    // MARK: - Hilfen

    private typealias Json = [String: Any]
    private struct Sample { let name: String; let delivery: Json }

    /// #213 (S8): Stufenplaene und Ziel-Stufen werden angenommen; kein Beispiel wird mehr als nicht unterstuetzt abgelehnt.
    private static let unsupportedSamples: Set<String> = []

    private func testDir(_ file: StaticString = #filePath) -> URL {
        URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
    }

    private func loadSamples(file: StaticString = #filePath) throws -> [Sample] {
        let dir = testDir(file).appendingPathComponent("../Contracts/deliveries/valid").standardized
        let names = try FileManager.default.contentsOfDirectory(atPath: dir.path)
            .filter { $0.hasSuffix(".json") }.sorted()
        return try names.map { name in
            let data = try Data(contentsOf: dir.appendingPathComponent(name))
            let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? Json, name)
            let delivery = try XCTUnwrap(root["delivery"] as? Json, "\(name): delivery fehlt")
            return Sample(name: name, delivery: delivery)
        }
    }

    private func bytes(_ json: Json) throws -> Data {
        try JSONSerialization.data(withJSONObject: json)
    }

    private func items(_ json: Json) -> [Json] { json["items"] as? [Json] ?? [] }

    private func isUnsupported(_ sample: Sample) -> Bool {
        Self.unsupportedSamples.contains(sample.name)
    }

    private func int(_ value: Any?) -> Int? { (value as? NSNumber)?.intValue }

    private func iso(_ text: String, millis: Bool) -> Date? {
        let f = ISO8601DateFormatter()
        f.formatOptions = millis ? [.withInternetDateTime, .withFractionalSeconds] : [.withInternetDateTime]
        return f.date(from: text)
    }

    private func sample(_ name: String) throws -> Sample {
        try XCTUnwrap(try loadSamples().first { $0.name == name }, "\(name) fehlt")
    }

    // MARK: - AC-1 bis AC-4

    /// Verhalten: Der Beispielsatz ist vollstaendig vorhanden (mindestens 51 Dateien).
    func testBeispielsatzMindestanzahl() throws {
        XCTAssertGreaterThanOrEqual(try loadSamples().count, 51)
    }

    /// Verhalten: Jede Lieferung ausser Stufenplaenen/Zielen wird gelesen (mindestens 48, einstufige challenge inklusive).
    func testAlleLesbarenBeispieleWerdenGelesen() throws {
        let readable = try loadSamples().filter { !isUnsupported($0) }
        XCTAssertGreaterThanOrEqual(readable.count, 48)
        for s in readable {
            do { _ = try ClaudeDelivery.read(try bytes(s.delivery)) }
            catch { XCTFail("\(s.name) nicht lesbar: \(error)") }
        }
    }

    /// Verhalten (S8 AC-4): Stufenplaene und Ziel-Stufen (NoAlc-Ziel, Sechs-Stufen-Plan, Stufenplan) werden angenommen
    /// und kommen als Challenge an (vorher KIND_NOT_SUPPORTED).
    func testStufenplaeneUndZielStufenWerdenAngenommen() throws {
        for name in ["challenge-goal-noalc.json", "challenge-six-stages.json", "challenge-stages-plan.json"] {
            let s = try sample(name)
            do {
                let d = try ClaudeDelivery.read(try bytes(s.delivery))
                XCTAssertTrue(d.items.contains { if case .challenge = $0 { return true } else { return false } }, name)
            } catch {
                XCTFail("\(name) haette angenommen werden muessen: \(error)")
            }
        }
    }

    /// Verhalten: Was weiterhin nicht gelesen wird, lehnt die ganze Lieferung ab: ein Ziel mit unbekannter Quelle,
    /// Minuten 0 und eine unbekannte Art.
    func testWeiterhinUnlesbareZieleUndArtenLehnenGanzeLieferungAb() throws {
        let base = try sample("challenge-six-stages.json").delivery
        func mutated(_ change: (inout Json) -> Void) throws -> Data {
            var d = base
            var itemsList = items(d)
            let i = try XCTUnwrap(itemsList.firstIndex { $0["kind"] as? String == "challenge" })
            change(&itemsList[i])
            d["items"] = itemsList
            return try bytes(d)
        }
        func setGoal(_ item: inout Json, _ change: (inout Json) -> Void) {
            var stages = item["stages"] as? [Json] ?? []
            var content = stages[0]["content"] as? Json ?? [:]
            var goal = content["goal"] as? Json ?? [:]
            change(&goal)
            content["goal"] = goal
            stages[0]["content"] = content
            item["stages"] = stages
        }
        let cases: [(String, Data)] = [
            ("unbekannte Quelle", try mutated { setGoal(&$0) { $0["type"] = "steps" } }),
            ("Minuten 0", try mutated { setGoal(&$0) { $0["minutes"] = 0 } }),
            ("unbekannte Art", try mutated { $0["kind"] = "hologram" }),
        ]
        for (ctx, data) in cases {
            do {
                _ = try ClaudeDelivery.read(data)
                XCTFail("\(ctx) haette abgelehnt werden muessen")
            } catch {
                XCTAssertEqual(error.code, "APP_CANNOT_READ", ctx)
            }
        }
    }

    /// Verhalten: Uebung, Programm, Atemuebung und Ruecknahme kommen je mindestens einmal als passender Fall an.
    func testJedeArtMindestensEinmalGelesen() throws {
        var seen: Set<String> = []
        for s in try loadSamples() where !isUnsupported(s) {
            let d = try ClaudeDelivery.read(try bytes(s.delivery))
            for item in d.items {
                switch item {
                case .exercise: seen.insert("exercise")
                case .program: seen.insert("program")
                case .breath: seen.insert("breath")
                case .withdrawal: seen.insert("withdrawal")
                case .reminder: seen.insert("reminder")
                case .tracker: seen.insert("tracker")
                case .challenge: seen.insert("challenge")
                case .meditationText: seen.insert("meditationText")
                case .unsupported: XCTFail("\(s.name): unsupported in lesbarer Lieferung")
                }
            }
        }
        XCTAssertEqual(seen, ["exercise", "program", "breath", "withdrawal", "reminder", "tracker", "challenge",
                              "meditationText"])
    }

    // MARK: - AC-5

    private func compare(_ item: ClaudeItem, _ raw: Json, _ ctx: String) {
        switch item {
        case .exercise(let e):
            XCTAssertEqual(raw["kind"] as? String, "exercise", ctx)
            XCTAssertEqual(e.itemId, raw["itemId"] as? String, ctx)
            XCTAssertEqual(e.revision, int(raw["revision"]), ctx)
            XCTAssertEqual(e.name, raw["name"] as? String, ctx)
        case .program(let p):
            XCTAssertEqual(raw["kind"] as? String, "program", ctx)
            XCTAssertEqual(p.itemId, raw["itemId"] as? String, ctx)
            XCTAssertEqual(p.revision, int(raw["revision"]), ctx)
            XCTAssertEqual(p.name, raw["name"] as? String, ctx)
            XCTAssertEqual(p.rounds, int(raw["rounds"]), ctx)
            compareSteps(p.steps, raw["steps"] as? [Json] ?? [], ctx)
        case .breath(let b):
            XCTAssertEqual(raw["kind"] as? String, "breath", ctx)
            XCTAssertEqual(b.itemId, raw["itemId"] as? String, ctx)
            XCTAssertEqual(b.revision, int(raw["revision"]), ctx)
            XCTAssertEqual(b.inhaleSeconds, int(raw["inhaleSeconds"]), ctx)
            XCTAssertEqual(b.holdInSeconds, int(raw["holdInSeconds"]), ctx)
            XCTAssertEqual(b.exhaleSeconds, int(raw["exhaleSeconds"]), ctx)
            XCTAssertEqual(b.holdOutSeconds, int(raw["holdOutSeconds"]), ctx)
            XCTAssertEqual(b.rounds, int(raw["rounds"]), ctx)
        case .withdrawal(let w):
            XCTAssertEqual(raw["kind"] as? String, "withdrawal", ctx)
            XCTAssertEqual(w.itemId, raw["itemId"] as? String, ctx)
            XCTAssertEqual(w.packageId, raw["packageId"] as? String, ctx)
        case .reminder(let r):
            compareReminder(r, raw, ctx)
        case .tracker(let t):
            XCTAssertEqual(raw["kind"] as? String, "tracker", ctx)
            XCTAssertEqual(t.itemId, raw["itemId"] as? String, ctx)
            XCTAssertEqual(t.revision, int(raw["revision"]), ctx)
            XCTAssertEqual(t.name, raw["name"] as? String, ctx)
        case .challenge(let c):
            XCTAssertEqual(raw["kind"] as? String, "challenge", ctx)
            XCTAssertEqual(c.itemId, raw["itemId"] as? String, ctx)
            XCTAssertEqual(c.revision, int(raw["revision"]), ctx)
            XCTAssertEqual(c.title, raw["title"] as? String, ctx)
            XCTAssertEqual(c.startDate, raw["startDate"] as? String, ctx)
        case .meditationText(let t):
            XCTAssertEqual(raw["kind"] as? String, "meditationText", ctx)
            XCTAssertEqual(t.itemId, raw["itemId"] as? String, ctx)
            XCTAssertEqual(t.text, raw["text"] as? String, ctx)
        case .unsupported:
            XCTFail("\(ctx): unsupported")
        }
    }

    private func compareReminder(_ r: ClaudeReminder, _ raw: Json, _ ctx: String) {
        XCTAssertEqual(raw["kind"] as? String, "reminder", ctx)
        XCTAssertEqual(r.itemId, raw["itemId"] as? String, ctx)
        XCTAssertEqual(r.revision, int(raw["revision"]), ctx)
        XCTAssertEqual(r.title, raw["title"] as? String, ctx)
        XCTAssertEqual(r.message, raw["message"] as? String, ctx)
        XCTAssertEqual(r.lookbackHours, int(raw["lookbackHours"]), ctx)
        let parts = (raw["time"] as? String ?? "").split(separator: ":").compactMap { Int($0) }
        XCTAssertEqual(parts.count, 2, "\(ctx): time")
        XCTAssertEqual(r.hour, parts.first, "\(ctx): hour")
        XCTAssertEqual(r.minute, parts.last, "\(ctx): minute")
        XCTAssertEqual(Set(r.weekdays.map { "\($0)" }), Set(raw["weekdays"] as? [String] ?? []), "\(ctx): weekdays")
        guard let target = raw["target"] as? Json else {
            XCTAssertNil(r.target, "\(ctx): target fehlt im JSON")
            return
        }
        // S10 (#178): Ziel mit itemId wird normalisiert: meditation|breath -> breath, workout -> workout, card -> card;
        // die Kennung ist die itemId. Ohne itemId bleibt der Bestand (programId/breathId, meditation ohne Kennung).
        let rawType = target["type"] as? String
        let rawItemId = target["itemId"] as? String
        var expectedType = rawType
        if rawItemId != nil, rawType == "meditation" || rawType == "breath" { expectedType = "breath" }
        XCTAssertEqual(r.target?.type, expectedType, "\(ctx): target.type")
        // Die Kennung steckt im Lesetyp; ihr Feldname ist Sache der Umsetzung.
        let rawId = (rawItemId ?? target["programId"] ?? target["breathId"]) as? String
        let ids = (r.target.map { Mirror(reflecting: $0).children } ?? Mirror(reflecting: 0).children).compactMap { child -> String? in
            if let s = child.value as? String, child.label != "type" { return s }
            return nil
        }
        XCTAssertEqual(ids.first, rawId, "\(ctx): target-Kennung")
    }

    private func compareSteps(_ steps: [ClaudeProgramStep], _ raw: [Json], _ ctx: String) {
        XCTAssertEqual(steps.count, raw.count, ctx)
        for (step, r) in zip(steps, raw) {
            XCTAssertEqual(step.exerciseId, r["exerciseId"] as? String, ctx)
            XCTAssertEqual(step.workSeconds, int(r["workSeconds"]), ctx)
            XCTAssertEqual(step.restSeconds, int(r["restSeconds"]), ctx)
            XCTAssertEqual(step.hint, r["hint"] as? String, "\(ctx): hint")
        }
    }

    /// Verhalten: Alle gelesenen Felder stimmen mit dem Roh-JSON jeder lesbaren Datei ueberein.
    func testFelderStimmenMitRohJsonUeberein() throws {
        for s in try loadSamples() where !isUnsupported(s) {
            let d = try ClaudeDelivery.read(try bytes(s.delivery))
            XCTAssertEqual(d.why, s.delivery["why"] as? String, s.name)
            XCTAssertEqual(d.deliveryId, s.delivery["deliveryId"] as? String, s.name)
            let rawPkg = s.delivery["package"] as? Json
            XCTAssertEqual(d.package?.packageId, rawPkg?["packageId"] as? String, s.name)
            XCTAssertEqual(d.package?.name, rawPkg?["name"] as? String, s.name)
            XCTAssertEqual(d.package == nil, rawPkg == nil, s.name)
            let raw = items(s.delivery)
            XCTAssertEqual(d.items.count, raw.count, s.name)
            for (item, r) in zip(d.items, raw) { compare(item, r, s.name) }
        }
    }

    // MARK: - #61 AC-1 reminder

    /// Verhalten: Alle acht Erinnerungs-Beispiele werden gelesen (keine KIND_NOT_SUPPORTED), Felder stimmen mit dem Rohwert.
    func testReminderBeispieleWerdenGelesen() throws {
        let samples = try loadSamples().filter { $0.name.hasPrefix("reminder-") }
        XCTAssertGreaterThanOrEqual(samples.count, 8)
        for s in samples {
            let d: ClaudeDelivery
            do { d = try ClaudeDelivery.read(try bytes(s.delivery)) }
            catch { return XCTFail("\(s.name) nicht lesbar: \(error)") }
            var reminders = 0
            for (item, raw) in zip(d.items, items(s.delivery)) {
                if case .reminder = item { reminders += 1 }
                compare(item, raw, s.name)
            }
            XCTAssertGreaterThanOrEqual(reminders, 1, "\(s.name): keine Position .reminder")
        }
        let meditation = try ClaudeDelivery.read(try bytes(try sample("reminder-meditation.json").delivery))
        guard case .reminder(let m)? = meditation.items.first else { return XCTFail("reminder-meditation: kein reminder") }
        XCTAssertEqual(m.hour, 0)
        XCTAssertEqual(m.minute, 0)
        let noalc = try ClaudeDelivery.read(try bytes(try sample("reminder-noalc.json").delivery))
        guard case .reminder(let n)? = noalc.items.first else { return XCTFail("reminder-noalc: kein reminder") }
        XCTAssertEqual(n.hour, 23)
        XCTAssertEqual(n.minute, 59)
    }

    /// Verhalten: Eine Erinnerung mit nicht abbildbarer Zeit oder unbekannter Zielart ist "App kann es nicht lesen".
    func testReminderUngueltigeZeitOderArtIstAppCannotRead() throws {
        let base = try sample("reminder-workout-program.json").delivery
        let raw = items(base)
        func variant(_ change: (inout Json) -> Void) throws -> Data {
            var item = raw[0]
            change(&item)
            var copy = base
            copy["items"] = [item]
            return try bytes(copy)
        }
        assertCannotRead(try variant { $0["time"] = "25:00" }, "time 25:00")
        assertCannotRead(try variant { $0["time"] = "12:60" }, "time 12:60")
        assertCannotRead(try variant { $0["target"] = ["type": "unbekannt"] }, "target.type unbekannt")
        assertCannotRead(try variant { $0["target"] = ["type": "breath"] }, "breath ohne breathId")
        // #342 AC-11: "target fehlt" ist seit Fassung 3 lesbar (testReminderOhneZielWirdGelesen).
        assertCannotRead(try variant { $0["weekdays"] = [] }, "weekdays leer")
        assertCannotRead(try variant { $0["weekdays"] = ["funday"] }, "weekday unbekannt")
        assertCannotRead(try variant { $0["lookbackHours"] = 25 }, "lookbackHours 25")
        assertCannotRead(try variant { $0["lookbackHours"] = 0 }, "lookbackHours 0")
    }

    // MARK: - #342 Runde 342-1 AC-11 Erinnerung ohne Ziel

    /// Verhalten (#342 AC-11): Eine Erinnerung ohne `target` (Fassung 3) wird gelesen; `target` ohne `type` bleibt "nicht lesbar".
    func testReminderOhneZielWirdGelesen() throws {
        let base = try sample("reminder-workout-program.json").delivery
        let raw = items(base)
        func lieferung(_ change: (inout Json) -> Void) throws -> Data {
            var item = raw[0]
            change(&item)
            var copy = base
            copy["format"] = "hhhaven.delivery/3"
            copy["items"] = [item]
            return try bytes(copy)
        }
        // Ohne target und ohne lookbackHours
        let d = try ClaudeDelivery.read(try lieferung { $0.removeValue(forKey: "target"); $0.removeValue(forKey: "lookbackHours") })
        guard case .reminder(let r)? = d.items.first else { return XCTFail("keine Erinnerung gelesen") }
        XCTAssertNil(r.target, "ohne target entsteht ClaudeReminder ohne Ziel")
        XCTAssertEqual(r.hour, raw[0]["time"].flatMap { ($0 as? String)?.split(separator: ":").first.flatMap { Int($0) } })
        // Ueberfluessiges lookbackHours ohne target wird ohne Fehler ignoriert
        XCTAssertNoThrow(try ClaudeDelivery.read(try lieferung { $0.removeValue(forKey: "target"); $0["lookbackHours"] = 99 }))
        // target ohne type bleibt nicht lesbar
        assertCannotRead(try lieferung { $0["target"] = [String: Any]() }, "target ohne type")
    }

    /// Verhalten (#342 AC-11): Das Vertragsbeispiel ohne Ziel wird gelesen.
    func testReminderOhneZielBeispielWirdGelesen() throws {
        let s = try sample("reminder-ohne-ziel.json")
        let d = try ClaudeDelivery.read(try bytes(s.delivery))
        guard case .reminder(let r)? = d.items.first else { return XCTFail("keine Erinnerung") }
        XCTAssertNil(r.target)
        XCTAssertEqual(r.itemId, "claude.erinnerung-ohne-ziel")
        XCTAssertEqual(r.title, "Kurz innehalten")
    }

    // MARK: - AC-6, AC-7

    /// Verhalten: Das Datum mit Millisekunden stimmt auf die Millisekunde.
    func testCreatedAtMitMillisekundenAufDieMillisekunde() throws {
        let s = try sample("created-at-millis.json")
        let text = try XCTUnwrap(s.delivery["createdAt"] as? String)
        let expected = try XCTUnwrap(iso(text, millis: true))
        let d = try ClaudeDelivery.read(try bytes(s.delivery))
        XCTAssertEqual(d.createdAt.timeIntervalSince1970, expected.timeIntervalSince1970, accuracy: 0.0005)
    }

    /// Verhalten: Das Datum ohne Millisekunden stimmt.
    func testCreatedAtOhneMillisekunden() throws {
        let s = try sample("package-mixed.json")
        let text = try XCTUnwrap(s.delivery["createdAt"] as? String)
        XCTAssertFalse(text.contains("."), "Beispiel muss ohne Millisekunden sein")
        let expected = try XCTUnwrap(iso(text, millis: false))
        let d = try ClaudeDelivery.read(try bytes(s.delivery))
        XCTAssertEqual(d.createdAt, expected)
    }

    // MARK: - AC-8, AC-9

    private func assertCannotRead(_ data: Data, _ ctx: String) {
        do {
            _ = try ClaudeDelivery.read(data)
            XCTFail("\(ctx): haette APP_CANNOT_READ liefern muessen")
        } catch {
            XCTAssertEqual(error.code, "APP_CANNOT_READ", ctx)
            XCTAssertFalse(error.reason.isEmpty, ctx)
        }
    }

    /// Verhalten: Kein JSON (leer, abgeschnitten, Text) ist "App kann es nicht lesen".
    func testKaputtesJsonIstAppCannotRead() throws {
        let valid = try bytes(try sample("breath.json").delivery)
        assertCannotRead(Data(), "leer")
        assertCannotRead(valid.prefix(valid.count / 2), "abgeschnitten")
        assertCannotRead(Data("das ist kein json".utf8), "Text")
    }

    /// Verhalten: Fehlt ein Pflichtfeld (Huelle, Position, Programm-Runden), kann die App es nicht lesen.
    func testFehlendesPflichtfeldIstAppCannotRead() throws {
        let base = try sample("exercise-and-program.json").delivery
        var noId = base
        noId.removeValue(forKey: "deliveryId")
        assertCannotRead(try bytes(noId), "deliveryId")
        let raw = items(base)
        for (index, item) in raw.enumerated() {
            let kind = item["kind"] as? String ?? ""
            let key = kind == "program" ? "rounds" : "itemId"
            var broken = item
            broken.removeValue(forKey: key)
            var copy = base
            copy["items"] = raw.enumerated().map { $0.offset == index ? broken : $0.element }
            assertCannotRead(try bytes(copy), "\(kind) ohne \(key)")
        }
    }

    // MARK: - AC-10

    /// Verhalten: Unbekannte Zusatzschluessel in Huelle, Position und Schritt aendern nichts.
    func testUnbekannterZusatzschluesselWirdToleriert() throws {
        let base = try sample("exercise-and-program.json").delivery
        let expected = try ClaudeDelivery.read(try bytes(base))
        var extended = base
        extended["unbekannt"] = "x"
        extended["items"] = items(base).map { item -> Json in
            var i = item
            i["unbekannt"] = 42
            if let steps = i["steps"] as? [Json] {
                i["steps"] = steps.map { step -> Json in
                    var s = step
                    s["unbekannt"] = true
                    return s
                }
            }
            return i
        }
        XCTAssertEqual(try ClaudeDelivery.read(try bytes(extended)), expected)
    }

    // MARK: - AC-12

    /// Verhalten: Die Modelldatei importiert nur Foundation (Watch und Widget bleiben unberuehrt).
    func testModellImportiertNurFoundation() throws {
        let url = testDir().appendingPathComponent("../Meditationstimer iOS/Models/ClaudeDelivery.swift").standardized
        let text = try String(contentsOf: url, encoding: .utf8)
        let imports = text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.hasPrefix("import ") }
        XCTAssertFalse(imports.isEmpty, "mindestens ein import erwartet")
        for line in imports { XCTAssertEqual(line, "import Foundation") }
    }

    // MARK: - #170 AC-3: gespeicherter Rahmen, kind

    private func impulseJSON(kind: Any?, removeKind: Bool = false) throws -> Data {
        let encoded = try JSONEncoder().encode(ClaudeChallenge.Impulse(text: "Altbestand", moment: .day, question: "Und?"))
        var obj = try XCTUnwrap(try JSONSerialization.jsonObject(with: encoded) as? Json)
        obj.removeValue(forKey: "kind")
        if let kind, !removeKind { obj["kind"] = kind }
        return try JSONSerialization.data(withJSONObject: obj)
    }

    /// Verhalten (AC-3): Ein gespeicherter Tag ohne `kind` (Bestand von vor #170) bleibt ein Impuls, Felder unverändert.
    func testStoredImpulseWithoutKindDecodesAsImpulse() throws {
        let i = try JSONDecoder().decode(ClaudeChallenge.Impulse.self, from: try impulseJSON(kind: nil))
        XCTAssertEqual(i.kind, .impulse)
        XCTAssertEqual(i.text, "Altbestand")
        XCTAssertEqual(i.question, "Und?")
        XCTAssertEqual(String(describing: i.moment), "day")
    }

    /// Verhalten (AC-3): Ein unbekannter `kind` fällt auf Impuls zurück, ohne Fehler.
    func testStoredImpulseUnknownKindFallsBackToImpulse() throws {
        let i = try JSONDecoder().decode(ClaudeChallenge.Impulse.self, from: try impulseJSON(kind: "zukunft"))
        XCTAssertEqual(i.kind, .impulse)
        XCTAssertEqual(i.text, "Altbestand")
    }

    /// Verhalten (AC-3): `kind: question` wird gelesen, und kodieren/dekodieren erhält die Frage.
    func testStoredQuestionKindRoundtrip() throws {
        let fromJSON = try JSONDecoder().decode(ClaudeChallenge.Impulse.self, from: try impulseJSON(kind: "question"))
        XCTAssertEqual(fromJSON.kind, .question)
        let original = ClaudeChallenge.Impulse(text: "Was war ruhig?", moment: .evening, question: nil, kind: .question)
        let back = try JSONDecoder().decode(ClaudeChallenge.Impulse.self, from: try JSONEncoder().encode(original))
        XCTAssertEqual(back.kind, .question)
        XCTAssertEqual(back.text, "Was war ruhig?")
    }
}
