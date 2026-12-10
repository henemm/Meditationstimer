//
//  UITestCatalog.swift
//  LeanHealthTimerUITests
//
//  #229 Runde 3b (AC-17). Spec: DOCS/specs/fast/feat-229-runde3b-sprache.md.
//  Erwarteter Wortlaut sichtbarer Texte aus `Meditationstimer iOS/Localizable.xcstrings` (vom Rechner, Pfad aus
//  #filePath wie `ChainDelivery`), damit UI-Tests ohne erzwungene Sprache den Text genau pruefen koennen.
//

import XCTest

enum UITestCatalog {
    /// Sprache der App: Testlaeufer und App laufen im selben Simulator.
    static var language: String {
        (Locale.preferredLanguages.first ?? "").hasPrefix("de") ? "de" : "en"
    }

    /// Wortlaut zu `key` in der laufenden Sprache, mit `args` gefuellt. Fehlt er, scheitert der Test.
    static func text(_ key: String, _ args: CVarArg...) -> String {
        filled(key, language, args)
    }

    /// Wortlaut zu `key` auf Deutsch und Englisch (fuer Helfer, die auch Klassen mit erzwungener Sprache nutzen).
    static func allLanguages(_ key: String, _ args: CVarArg...) -> [String] {
        ["de", "en"].map { filled(key, $0, args) }
    }

    private static func filled(_ key: String, _ language: String, _ args: [CVarArg]) -> String {
        guard let entry = strings[key] as? [String: Any],
              let localizations = entry["localizations"] as? [String: Any],
              let localization = localizations[language] as? [String: Any],
              let unit = localization["stringUnit"] as? [String: Any],
              let value = unit["value"] as? String, !value.isEmpty else {
            XCTFail("Localizable.xcstrings: Schluessel '\(key)' fehlt oder hat keine Uebersetzung fuer '\(language)'")
            return "FEHLT[\(language)]: \(key)"
        }
        return args.isEmpty ? value : String(format: value, arguments: args)
    }

    private static let strings: [String: Any] = {
        let url = URL(fileURLWithPath: "\(#filePath)").deletingLastPathComponent()
            .appendingPathComponent("../Meditationstimer iOS/Localizable.xcstrings").standardized
        guard let data = try? Data(contentsOf: url),
              let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return [:] }
        return (root["strings"] as? [String: Any]) ?? [:]
    }()
}
