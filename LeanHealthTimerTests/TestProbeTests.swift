import XCTest
import Foundation

/// #229 AC-31: Prüfwerte (accessibilityValue) für UI-Tests laufen nur im Testmodus,
/// über `.testProbe(_:)` und `.probeOnly()`. Die Tests lesen Quelltext als String
/// und referenzieren den Typ `TestProbe` bewusst nicht.
final class TestProbeTests: XCTestCase {

    private static let card = "Meditationstimer iOS/Tracker/ChallengeTodayCard.swift"
    private static let sheet = "Meditationstimer iOS/Views/DayDetailSheet.swift"
    private static let ring = "Meditationstimer iOS/UI/CircularRing.swift"

    private var root: URL {
        // LeanHealthTimerTests/<Datei> -> Repo-Wurzel
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }

    private func lines(_ rel: String) -> [String]? {
        guard let text = try? String(contentsOf: root.appendingPathComponent(rel), encoding: .utf8) else {
            XCTFail("Datei nicht lesbar: \(rel)")
            return nil
        }
        return text.components(separatedBy: "\n")
    }

    /// Verhalten: Kein Prüfwert wird mehr direkt als accessibilityValue gesetzt;
    /// jede der elf Stellen läuft über `.testProbe(`, reine Prüf-Elemente zusätzlich über `.probeOnly()`.
    func testPruefwerteLaufenNurUeberTestProbe() {
        let files = [Self.card, Self.sheet, Self.ring]

        // 1. Keine direkten accessibilityValue-Aufrufe mehr
        for f in files {
            guard let ls = lines(f) else { continue }
            for (i, l) in ls.enumerated() where l.contains(".accessibilityValue(") {
                XCTFail("\(f):\(i + 1) direkter accessibilityValue: \(l.trimmingCharacters(in: .whitespaces))")
            }
        }

        // 2. Kennungen: Fenster i...i+2 enthält .testProbe(; reine Prüf-Elemente zusätzlich .probeOnly() in i-2...i+2
        struct Spec { let file: String; let id: String; let minCount: Int; let probeOnly: Bool }
        let specs: [Spec] = [
            Spec(file: Self.card, id: "\"challengeStartsOn\"", minCount: 1, probeOnly: false),
            Spec(file: Self.card, id: "\"challengeDayLabel\"", minCount: 1, probeOnly: false),
            Spec(file: Self.card, id: "\"challengeDoneState\"", minCount: 1, probeOnly: false),
            Spec(file: Self.card, id: "\"challengeWeekDots_", minCount: 1, probeOnly: true),
            Spec(file: Self.card, id: "\"challengeWeekLine_", minCount: 1, probeOnly: false),
            Spec(file: Self.card, id: "\"challengeDots\"", minCount: 1, probeOnly: true),
            Spec(file: Self.card, id: "\"challengeGoalLine_", minCount: 1, probeOnly: false),
            Spec(file: Self.card, id: "\"challengeMoment\"", minCount: 1, probeOnly: false),
            Spec(file: Self.sheet, id: "\"dayDetail.habitValue.", minCount: 2, probeOnly: false),
            Spec(file: Self.ring, id: "\"meditation.bellMark.", minCount: 1, probeOnly: true)
        ]
        for s in specs {
            guard let ls = lines(s.file) else { continue }
            let hits = ls.indices.filter { ls[$0].contains(".accessibilityIdentifier(") && ls[$0].contains(s.id) }
            if hits.count < s.minCount {
                XCTFail("\(s.file): Kennung \(s.id) \(hits.count)x gefunden, erwartet mindestens \(s.minCount)")
            }
            // Eine Kennung kann zusätzlich an Stellen ohne Prüfwert stehen (z. B. zweites
            // "challengeDoneState" ohne Wert); gezählt werden die Stellen mit .testProbe(.
            let probed = hits.filter { ls[$0...min($0 + 2, ls.count - 1)].joined(separator: "\n").contains(".testProbe(") }
            if probed.count < s.minCount {
                let at = hits.map { String($0 + 1) }.joined(separator: ",")
                XCTFail("\(s.file):\(at) Kennung \(s.id): \(probed.count)x mit .testProbe( in den nächsten 2 Zeilen, erwartet mindestens \(s.minCount)")
            }
            for i in probed {
                if s.probeOnly {
                    let onlyWindow = ls[max(i - 2, 0)...min(i + 2, ls.count - 1)].joined(separator: "\n")
                    if !onlyWindow.contains(".probeOnly()") {
                        XCTFail("\(s.file):\(i + 1) Kennung \(s.id) ohne .probeOnly() (Zeile -2 bis +2)")
                    }
                }
            }
        }

        // 3. Sonne/Mond für VoiceOver verstecken
        if let ls = lines(Self.card) {
            let hits = ls.indices.filter { ls[$0].contains("\"☀︎\"") }
            if hits.isEmpty { XCTFail("\(Self.card): Zeile mit \"☀︎\" nicht gefunden") }
            for i in hits {
                let window = ls[i...min(i + 1, ls.count - 1)].joined(separator: "\n")
                if !window.contains(".accessibilityHidden(true)") {
                    XCTFail("\(Self.card):\(i + 1) Sonne/Mond ohne .accessibilityHidden(true) (gleiche oder nächste Zeile)")
                }
            }
        }
    }

    /// Verhalten: Sprechende Beschriftungen (VoiceOver) gibt es in Deutsch und Englisch.
    func testSprechendeBeschriftungenHabenDeutschUndEnglisch() throws {
        let url = root.appendingPathComponent("Meditationstimer iOS/Localizable.xcstrings")
        let data = try Data(contentsOf: url)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let strings = try XCTUnwrap(json["strings"] as? [String: Any])
        let keys = [
            "Tag %lld von %lld",
            "Stufe %lld von %lld \u{00B7} Tag %lld von %lld",
            "Frage \u{00B7} Tag %lld von %lld",
            "Frage \u{00B7} Stufe %lld von %lld \u{00B7} Tag %lld von %lld",
            "täglich",
            "%lld Tage",
            "%lld von %lld diese Woche",
            "\u{2713} %lld von %lld diese Woche",
            "\u{2713} %lld von 5",
            "Erledigt",
            "Tagsüber",
            "Abends",
            "kein Eintrag",
            "Startet am %@."
        ]
        for key in keys {
            guard let entry = strings[key] as? [String: Any],
                  let locs = entry["localizations"] as? [String: Any] else {
                XCTFail("Schlüssel ohne Übersetzungen: \(key)")
                continue
            }
            for lang in ["de", "en"] {
                let unit = ((locs[lang] as? [String: Any])?["stringUnit"]) as? [String: Any]
                XCTAssertEqual(unit?["state"] as? String, "translated", "\(lang) nicht übersetzt: \(key)")
                XCTAssertFalse((unit?["value"] as? String ?? "").isEmpty, "\(lang) leer: \(key)")
            }
        }
    }

    /// Verhalten: Die Datei TestProbe.swift existiert und enthält Testmodus-Prüfung und beide Modifier.
    func testTestProbeDateiEnthaeltDieFunktion() {
        let rel = "Meditationstimer iOS/UI/TestProbe.swift"
        guard let text = try? String(contentsOf: root.appendingPathComponent(rel), encoding: .utf8) else {
            XCTFail("\(rel) fehlt (#229 AC-31)")
            return
        }
        for needle in ["static func isActive(arguments:", "\"enable-testing\"", "func testProbe(", "func probeOnly("] {
            XCTAssertTrue(text.contains(needle), "\(rel) enthält nicht: \(needle)")
        }
    }
}
