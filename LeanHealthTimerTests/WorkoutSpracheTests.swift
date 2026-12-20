//
//  WorkoutSpracheTests.swift
//  LeanHealthTimerTests
//
//  #234 (S12 Schnitt 2, D9): Wortlaut je Sprache der Workout-Oberflaeche auf Unit-Ebene. Die UI-Tests des Bereichs laufen
//  ohne erzwungene Sprache und suchen nur ueber Kennungen (Tests/release/test-234-sprache.sh); wo der Wortlaut selbst der
//  Gegenstand war, steht die Pruefung hier (Text je Sprache aus de.lproj/en.lproj bzw. Namensaufloesung mit Bundle).
//  Spec: DOCS/specs/fast/feat-234-wirkungsnachweis-workout.md, Abschnitt 8 und 11 ("Texte als Gegenstand").
//
//  Verlegt (alt -> neu):
//    WorkoutHintUITests.test_hintField_localized_german          -> testHinweisfeldBeschriftungDeutsch
//    WorkoutHintUITests.test_hintField_localized_english         -> testHinweisfeldBeschriftungEnglisch
//    WorkoutHintUITests.test_exercisePicker_showsOnlyCatalogNames_german (Teil "keine englischen Namen")
//                                                                -> testUebungsauswahlDeutschOhneEnglischeNamen
//    ClaudeUebungsauswahlUITests.testEintragIstEnglischLokalisiert -> testGelieferteUebungEnglischOhneZusatz
//    ClaudeKennzeichenUITests.testNoClaudeHintInEnglish          -> testKeinHerkunftshinweisImWortlaut,
//                                                                   testEmpfohleneAnwendungJeSprache
//    WorkoutSidesUITests.testBeideSeitenAnlegenZeigtJeSeite (Wortlaut) und Seitenwechsel-Texte
//                                                                -> testBeideSeitenWortlautJeSprache
//    WorkoutTeileUITests Rundenzeile (Wortlaut "Runde")          -> testRundenzeileWortlautJeSprache
//

import XCTest
@testable import Lean_Health_Timer

final class WorkoutSpracheTests: XCTestCase {

    private static let missing = "§fehlt§"
    private var suiteNames: [String] = []

    override func tearDown() {
        for name in suiteNames { UserDefaults().removePersistentDomain(forName: name) }
        suiteNames = []
        super.tearDown()
    }

    // MARK: - Hilfen

    private func langBundle(_ code: String) throws -> Bundle {
        let app = Bundle(for: Tracker.self)
        let path = try XCTUnwrap(app.path(forResource: code, ofType: "lproj"), "Sprach-Bundle \(code) fehlt")
        return try XCTUnwrap(Bundle(path: path))
    }

    /// Text zu `key` in der Sprache `code`; fehlt der Eintrag, kommt ein Merker statt des Schluessels zurueck.
    private func text(_ key: String, _ code: String) throws -> String {
        try langBundle(code).localizedString(forKey: key, value: Self.missing, table: nil)
    }

    private func assertText(_ key: String, de: String, en: String, file: StaticString = #filePath, line: UInt = #line) throws {
        for (code, expected) in [("de", de), ("en", en)] {
            let value = try text(key, code)
            XCTAssertEqual(value, expected, "\(code): '\(key)'", file: file, line: line)
            XCTAssertNotEqual(value, value.uppercased(), "\(code): '\(key)' steht in Grossbuchstaben", file: file, line: line)
        }
    }

    /// Alle Texte der Uebersetzungsdatei einer Sprache (kompiliert im App-Bundle).
    private func allTexts(_ code: String) throws -> [String] {
        let bundle = try langBundle(code)
        let path = try XCTUnwrap(bundle.path(forResource: "Localizable", ofType: "strings"), "\(code): Localizable.strings fehlt")
        let table = try XCTUnwrap(NSDictionary(contentsOfFile: path) as? [String: Any], "\(code): Tabelle unlesbar")
        return table.values.compactMap { $0 as? String }
    }

    private func makeDefaults() -> UserDefaults {
        let name = "WorkoutSpracheTests.\(UUID().uuidString)"
        suiteNames.append(name)
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    // MARK: - Hinweisfeld (aus WorkoutHintUITests, AC-25)

    /// Verhalten (AC-25, Deutsch): Beschriftung und Platzhalter lauten "Hinweis (optional)" /
    /// "z. B. 12 Wiederholungen, langsam", nicht in Grossbuchstaben.
    func testHinweisfeldBeschriftungDeutsch() throws {
        XCTAssertEqual(try text("Hinweis (optional)", "de"), "Hinweis (optional)")
        XCTAssertEqual(try text("z. B. 12 Wiederholungen, langsam", "de"), "z. B. 12 Wiederholungen, langsam")
        XCTAssertNotEqual(try text("Hinweis (optional)", "de"), "HINWEIS (OPTIONAL)")
    }

    /// Verhalten (AC-25, Englisch): "Hint (optional)" / "e.g. 12 reps, slow", nicht in Grossbuchstaben.
    func testHinweisfeldBeschriftungEnglisch() throws {
        XCTAssertEqual(try text("Hinweis (optional)", "en"), "Hint (optional)")
        XCTAssertEqual(try text("z. B. 12 Wiederholungen, langsam", "en"), "e.g. 12 reps, slow")
        XCTAssertNotEqual(try text("Hinweis (optional)", "en"), "HINT (OPTIONAL)")
    }

    // MARK: - Uebungsauswahl (aus WorkoutHintUITests, AC-22)

    /// Verhalten (AC-22): Auf Deutsch zeigt die Auswahl die 67 Katalognamen ("Planke", "Liegestütze"), keine englischen
    /// Vorschlagsnamen wie "Plank" oder "Push-ups".
    func testUebungsauswahlDeutschOhneEnglischeNamen() throws {
        let names = WorkoutPhase.pickerCatalog(bundle: try langBundle("de")).map(\.name)
        XCTAssertEqual(names.count, 67)
        XCTAssertTrue(names.contains("Planke"), "Katalogeintrag 'Planke' fehlt")
        XCTAssertTrue(names.contains("Liegestütze"), "Katalogeintrag 'Liegestütze' fehlt")
        for english in ["Plank", "Push-ups", "Push-Ups"] {
            XCTAssertFalse(names.contains(english), "Englischer Vorschlagsname '\(english)' in der deutschen Auswahl")
        }
    }

    // MARK: - Gelieferte Uebung (aus ClaudeUebungsauswahlUITests, AC-12)

    /// Verhalten (#149): Auch auf Englisch steht eine gelieferte Uebung (ohne `nameEn`) nur mit ihrem Namen in der
    /// Auswahl, ohne "from Claude".
    func testGelieferteUebungEnglischOhneZusatz() throws {
        let defaults = makeDefaults()
        let origin = ClaudeOrigin(itemId: "claude.uitest-ex-sprache", revision: 1, why: "UI-Test Lieferung",
                                  packageId: "claude.uitest-sprache", packageName: "UITest Paket sprache",
                                  deliveredAt: Date(timeIntervalSince1970: 1_700_000_000))
        let stored = ClaudeStoredExercise(id: UUID(), name: "Aaa UITest Uebung sprache", nameEn: nil, category: "core",
                                          effect: "Rumpf", instructions: "Langsam", notes: nil, claude: origin)
        defaults.set(try JSONEncoder().encode(ClaudeStoredState(exercises: [stored], log: [])), forKey: ClaudeStore.stateKey)

        let en = try langBundle("en")
        let options = WorkoutPhase.pickerOptions(catalog: WorkoutPhase.pickerCatalog(bundle: en),
                                                 delivered: ClaudeStore.deliveredExercises(defaults: defaults), bundle: en)
        let option = try XCTUnwrap(options.first { $0.id == "claude.uitest-ex-sprache" }, "Option fehlt in der Auswahl")
        XCTAssertEqual(option.label, "Aaa UITest Uebung sprache")
        XCTAssertFalse(option.label.contains("from Claude"), "Englischer Zusatz im Menue")
        XCTAssertEqual(ExerciseDatabase.displayName(exerciseId: "claude.uitest-ex-sprache", storedName: stored.name,
                                                    bundle: en, defaults: defaults), "Aaa UITest Uebung sprache")
    }

    // MARK: - Kein Herkunftshinweis (aus ClaudeKennzeichenUITests, AC-1, AC-2, AC-13)

    /// Verhalten (#149): Kein Text der App lautet "von Claude"/"from Claude" (auch nicht "Von Claude geliefert am"),
    /// in keiner Sprache; die Oberflaeche prueft die Abwesenheit der Kennungen.
    /// Ausnahme (#338), je Sprache genau ein vollstaendiger Satz: Das freigegebene Zustimmungsblatt nennt Claude als Dienst,
    /// von dem die App abholt, nicht als Herkunft eines Inhalts. Fehlt der Satz, ist die Ausnahme veraltet und der Test rot.
    func testKeinHerkunftshinweisImWortlaut() throws {
        let zustimmung = ["de": "Bis du zustimmst, sendet die App nichts und holt nichts Neues von Claude ab.",
                          "en": "Until you agree, the app sends nothing and fetches nothing new from Claude."]
        for code in ["de", "en"] {
            let ausnahme = try XCTUnwrap(zustimmung[code])
            let texts = try allTexts(code)
            XCTAssertGreaterThan(texts.count, 100, "\(code): Uebersetzungsdatei unvollstaendig gelesen")
            let hints = texts.filter { $0.localizedCaseInsensitiveContains("von Claude") || $0.localizedCaseInsensitiveContains("from Claude") }
            XCTAssertTrue(hints.contains(ausnahme), "\(code): Ausnahme veraltet, Satz des Zustimmungsblatts fehlt")
            XCTAssertEqual(hints.filter { $0 != ausnahme }, [], "\(code): Herkunftshinweis im Wortlaut")
        }
    }

    /// Verhalten (#149, AC-5): Die Info zeigt Claudes Begruendung unter "Empfohlene Anwendung" bzw.
    /// "Recommended Application".
    func testEmpfohleneAnwendungJeSprache() throws {
        try assertText("Recommended Application", de: "Empfohlene Anwendung", en: "Recommended Application")
    }

    // MARK: - Beide Seiten (aus WorkoutSidesUITests, AC-14, AC-15)

    /// Verhalten (AC-14, AC-15): "je Seite" / "per side" an der Arbeitszeit ("45s je Seite"), Fusszeile "Erst rechts, dann
    /// links.", Seitenzeile "Rechte Seite" -> "Linke Seite", Wechsel "Seite wechseln" mit "als Nächstes: Linke Seite".
    func testBeideSeitenWortlautJeSprache() throws {
        try assertText("per side", de: "je Seite", en: "per side")
        try assertText("Right first, then left.", de: "Erst rechts, dann links.", en: "Right first, then left.")
        try assertText("Right side", de: "Rechte Seite", en: "Right side")
        try assertText("Left side", de: "Linke Seite", en: "Left side")
        try assertText("Switch sides", de: "Seite wechseln", en: "Switch sides")
        try assertText("Next: Left side", de: "als Nächstes: Linke Seite", en: "Next: Left side")
        let phase = WorkoutPhase(name: "Planke", workDuration: 45, restDuration: 15)
        XCTAssertEqual(phase.workLabel + " " + (try text("per side", "de")), "45s je Seite")
    }

    // MARK: - Rundenzeile (aus WorkoutTeileUITests, AC-1, AC-6)

    /// Verhalten (AC-1, AC-6): Rundenzeile "Runde 1 / 4" ohne Teile, "Aufwärmen · Runde 1 / 1" mit Teil.
    func testRundenzeileWortlautJeSprache() throws {
        XCTAssertEqual(String(format: try text("Round %lld / %lld", "de"), 1, 4), "Runde 1 / 4")
        XCTAssertEqual(String(format: try text("Round %lld / %lld", "en"), 1, 4), "Round 1 / 4")
        XCTAssertEqual(String(format: try text("%@ · Round %lld / %lld", "de"), "Aufwärmen", 1, 1), "Aufwärmen · Runde 1 / 1")
        XCTAssertEqual(String(format: try text("%@ · Round %lld / %lld", "en"), "Aufwärmen", 1, 1), "Aufwärmen · Round 1 / 1")
    }
}
