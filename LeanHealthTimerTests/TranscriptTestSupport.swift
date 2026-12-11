//
//  TranscriptTestSupport.swift
//  LeanHealthTimerTests
//
//  TDD RED #267 (S13e, Epic #160), Durchgang D3: gemeinsame Helfer der Tests zu Stufenplaenen in der Abschrift
//  (HabitTranscriptChallengeTests, HabitSourceLoaderTests, ClaudeSyncTests, HabitTranscriptTests):
//  fester Kalender (Europe/Berlin), Zeitpunkte, JSON-Vergleich und Bausteine fuer gespeicherte Stufenplaene.
//  Schnittstelle: DOCS/context/feat-267-schnittstelle-d3.md. Nur vorhandene App-Typen (ClaudeStoredChallenge,
//  ClaudeChallenge.Impulse, ChallengeEntryWriter) werden benutzt.
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

typealias PlanJson = [String: Any]

enum TranscriptTestSupport {

    // MARK: Zeit

    static let berlin: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        c.locale = Locale(identifier: "de_DE")
        return c
    }()

    static func date(_ text: String, file: StaticString = #filePath, line: UInt = #line) -> Date {
        guard let d = ISO8601DateFormatter().date(from: text) else {
            XCTFail("kein Zeitpunkt: \(text)", file: file, line: line)
            return Date(timeIntervalSince1970: 0)
        }
        return d
    }

    /// Tagesbeginn des Kalendertags `JJJJ-MM-TT` im Kalender.
    static func tagesbeginn(_ text: String, calendar: Calendar = berlin) -> Date {
        let t = text.split(separator: "-").compactMap { Int($0) }
        return calendar.startOfDay(for: calendar.date(from: DateComponents(year: t[0], month: t[1], day: t[2]))!)
    }

    /// Kalendertag `JJJJ-MM-TT` plus `tage` Tage, als Text.
    static func tag(_ text: String, plus tage: Int, calendar: Calendar = berlin) -> String {
        let d = calendar.date(byAdding: .day, value: tage, to: tagesbeginn(text, calendar: calendar))!
        let c = calendar.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    // MARK: Vergleich (reine Funktion, liefert die Abweichungen als Text)

    static func normal(_ any: Any) -> Any {
        guard JSONSerialization.isValidJSONObject(["x": any]),
              let d = try? JSONSerialization.data(withJSONObject: ["x": any]),
              let o = (try? JSONSerialization.jsonObject(with: d)) as? PlanJson else { return any }
        return o["x"] ?? any
    }

    static func unterschiede(_ ist: Any?, _ soll: Any?, _ pfad: String = "") -> [String] {
        switch (ist, soll) {
        case let (a as PlanJson, b as PlanJson):
            var out: [String] = []
            for k in Set(a.keys).union(b.keys).sorted() {
                let p = pfad.isEmpty ? k : "\(pfad).\(k)"
                if a[k] == nil { out.append("\(p): fehlt (erwartet \(String(describing: b[k]!)))") }
                else if b[k] == nil { out.append("\(p): unerwartet \(String(describing: a[k]!))") }
                else { out += unterschiede(a[k], b[k], p) }
            }
            return out
        case let (a as [Any], b as [Any]):
            var out = a.count == b.count ? [] : ["\(pfad): \(a.count) Eintraege statt \(b.count)"]
            for (i, paar) in zip(a, b).enumerated() { out += unterschiede(paar.0, paar.1, "\(pfad)[\(i)]") }
            return out
        case let (a as String, b as String):
            return a == b ? [] : ["\(pfad): '\(a)' statt '\(b)'"]
        case let (a as NSNumber, b as NSNumber):
            // Wahrheitswerte und Zahlen sind verschieden (`true` ist nicht `1`)
            let aBool = CFGetTypeID(a) == CFBooleanGetTypeID(), bBool = CFGetTypeID(b) == CFBooleanGetTypeID()
            if aBool != bBool { return ["\(pfad): \(a) statt \(b) (Wahrheitswert gegen Zahl)"] }
            return a == b ? [] : ["\(pfad): \(a) statt \(b)"]
        default:
            return ["\(pfad): \(String(describing: ist)) statt \(String(describing: soll))"]
        }
    }

    // MARK: Dateien

    private static let vertragsordner = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent()
        .appendingPathComponent("../Contracts").standardized

    /// JSON-Objekt aus `Contracts/<relativ>`.
    static func datei(_ relativ: String) throws -> PlanJson {
        let data = try Data(contentsOf: vertragsordner.appendingPathComponent(relativ))
        return try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? PlanJson, "\(relativ): kein JSON-Objekt")
    }

    // MARK: Stufenplaene (gespeicherte Form, wie sie die App haelt)

    /// Eine Stufe: je Tag ein Impuls; eine Ziel-Stufe hat je Tag denselben Impuls mit Ziel.
    struct Stage {
        let impulses: [ClaudeChallenge.Impulse]

        /// Impuls-Stufe aus Texten (Impuls ohne Frage, Moment tagsueber).
        static func impulses(_ texts: [String]) -> Stage { Stage(impulses: texts.map { TranscriptTestSupport.impulse($0) }) }
        /// Stufe mit Fragen (kind question, Frage steht im Text).
        static func questions(_ texts: [String]) -> Stage { Stage(impulses: texts.map { TranscriptTestSupport.impulse($0, moment: .evening, kind: .question) }) }
        static func goal(days: Int, _ goal: ClaudeChallenge.Impulse.Goal) -> Stage {
            Stage(impulses: (0..<days).map { _ in ClaudeChallenge.Impulse(text: "Ziel", moment: .day, question: nil, kind: .goal, goal: goal) })
        }
        static func meditation(days: Int, minutes: Int) -> Stage { goal(days: days, .init(source: .meditation, minutes: minutes)) }
        static func workout(days: Int, minutes: Int) -> Stage { goal(days: days, .init(source: .workout, minutes: minutes)) }
        /// Ziel auf eine Gewohnheit; `name` ist der beim Annehmen abgelegte Name und darf nie in die Abschrift.
        static func tracker(days: Int, _ id: String, name: String? = nil) -> Stage {
            goal(days: days, .init(source: .tracker, minutes: nil, trackerId: id, trackerName: name))
        }
    }

    static func impulse(_ text: String, moment: ClaudeChallenge.Impulse.Moment = .day, question: String? = nil,
                        kind: ClaudeChallenge.Impulse.Kind = .impulse) -> ClaudeChallenge.Impulse {
        ClaudeChallenge.Impulse(text: text, moment: moment, question: question, kind: kind)
    }

    /// Gespeicherter Plan: `days` = Summe der Stufen, `stageDays` nur bei mindestens zwei Stufen (wie die App ihn ablegt).
    /// Mit `days`/`stageDays`/`impulses` ueberschreibbar, um ungueltige Plaene zu bauen.
    static func plan(_ id: String = "claude.plan-a", title: String = "Plan A", symbol: String = "🌿", description: String? = nil,
                     start: String = "2026-12-05", stages: [Stage], revision: Int = 1,
                     deliveredAt: Date = date("2026-12-04T09:00:00Z"), packageId: String? = nil, packageName: String? = nil,
                     days: Int? = nil, stageDays: [Int]?? = nil, impulses: [ClaudeChallenge.Impulse]? = nil) -> ClaudeStoredChallenge {
        let flat = impulses ?? stages.flatMap(\.impulses)
        let dauer = stages.map(\.impulses.count)
        return ClaudeStoredChallenge(
            title: title, symbol: symbol, description: description, startDate: start, days: days ?? dauer.reduce(0, +), impulses: flat,
            claude: ClaudeOrigin(itemId: id, revision: revision, why: "Golden-Probe", packageId: packageId, packageName: packageName,
                                 deliveredAt: deliveredAt),
            stageDays: stageDays ?? (stages.count > 1 ? dauer : nil))
    }

    /// Antwort des Tages ueber den echten Schreibweg (versteckter Gewohnheits-Eintrag mit `challengeItemId`); `at` ist Tag und Zeit.
    @MainActor
    @discardableResult
    static func antworte(_ plan: ClaudeStoredChallenge, at: Date, note: String? = nil, context: ModelContext,
                         calendar: Calendar = berlin, file: StaticString = #filePath, line: UInt = #line) -> Bool {
        let ok = ChallengeEntryWriter(context: context).complete(
            itemId: plan.claude.itemId, title: plan.title, symbol: plan.symbol, startDate: plan.startDate, days: plan.days,
            day: at, note: note, today: at, calendar: calendar)
        XCTAssertTrue(ok, "Antwort zu \(plan.claude.itemId) am \(at) wird nicht gespeichert", file: file, line: line)
        return ok
    }

    /// Plaene in die Ablage eines Abgleichs schreiben (wie sie die App haelt, Schluessel `claudeChallenges`).
    static func lege(_ plaene: [ClaudeStoredChallenge], in defaults: UserDefaults) throws {
        defaults.set(try JSONEncoder().encode(plaene), forKey: ClaudeStore.challengesKey)
    }
}
