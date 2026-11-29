//
//  ClaudeUebungsauswahlTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #141: Von Claude gelieferte Uebungen in der Uebungsauswahl des Schritt-Editors.
//  Spec: DOCS/specs/features/feature-141-claude-uebungen-auswahl.md (AC-1 bis AC-6).
//
//  Neue APIs (fehlen noch, daher Compile-Fehler = RED). Gewaehlte Namen/Signaturen:
//    ClaudeStore.deliveredExercises(defaults: UserDefaults = .standard) -> [(id: String, name: String)]
//    struct ExercisePickerOption: Equatable { let id: String; let label: String; let isClaude: Bool }
//      (id = Kennung, label = Anzeigetext, isClaude = Herkunft)
//    WorkoutPhase.pickerOptions(catalog: [(id: String, name: String)],
//                               delivered: [(id: String, name: String)],
//                               bundle: Bundle = .main) -> [ExercisePickerOption]
//      (Katalogeintrag: label = Name; Claude-Eintrag: label = "<Name> · von Claude" ueber das lokalisierte
//       Format "%@ · von Claude" im uebergebenen Bundle)
//    ExerciseSelection.claude(id: String)
//    WorkoutPhase.apply(_ selection: ExerciseSelection, defaults: UserDefaults = .standard)
//    WorkoutPhase.isPickerSelection(exerciseId: String?, options: [ExercisePickerOption]) -> Bool
//      (static; true, wenn exerciseId eine Option hat bzw. keine claude.*-Kennung ist, die der Liste fehlt;
//       hier getestet nur fuer claude.*-Kennungen mit und ohne Option)
//

import XCTest
@testable import Lean_Health_Timer

final class ClaudeUebungsauswahlTests: XCTestCase {

    private var suiteNames: [String] = []

    override func tearDown() {
        for name in suiteNames { UserDefaults().removePersistentDomain(forName: name) }
        suiteNames = []
        super.tearDown()
    }

    // MARK: - Hilfen

    private func makeDefaults() -> UserDefaults {
        let name = "ClaudeUebungsauswahlTests.\(UUID().uuidString)"
        suiteNames.append(name)
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    private func langBundle(_ code: String) throws -> Bundle {
        let app = Bundle(for: Tracker.self)
        let path = try XCTUnwrap(app.path(forResource: code, ofType: "lproj"), "Sprach-Bundle \(code) fehlt")
        return try XCTUnwrap(Bundle(path: path))
    }

    private func stored(_ itemId: String, name: String) -> ClaudeStoredExercise {
        let origin = ClaudeOrigin(itemId: itemId, revision: 1, why: "Weil es guttut.", packageId: "claude.paket",
                                  packageName: "Paket", deliveredAt: Date(timeIntervalSince1970: 1_700_000_000))
        return ClaudeStoredExercise(id: UUID(), name: name, nameEn: nil, category: "core", effect: "Wirkung",
                                    instructions: "Ausfuehrung", notes: nil, claude: origin)
    }

    private func seed(_ defaults: UserDefaults, _ exercises: [ClaudeStoredExercise]) throws {
        let state = ClaudeStoredState(exercises: exercises, log: [])
        defaults.set(try JSONEncoder().encode(state), forKey: ClaudeStore.stateKey)
    }

    // MARK: - AC-1

    /// Verhalten: Zwei gelieferte Uebungen kommen mit Kennung und Name alphabetisch zurueck.
    func testDeliveredExercisesSortedByName() throws {
        let defaults = makeDefaults()
        try seed(defaults, [stored("claude.zebra-dehnung", name: "Zebra-Dehnung"),
                            stored("claude.adler-stand", name: "Adler-Stand")])
        let list = ClaudeStore.deliveredExercises(defaults: defaults)
        XCTAssertEqual(list.map(\.id), ["claude.adler-stand", "claude.zebra-dehnung"])
        XCTAssertEqual(list.map(\.name), ["Adler-Stand", "Zebra-Dehnung"])
    }

    /// Verhalten: Ohne gespeicherten Zustand gibt es keine gelieferten Uebungen.
    func testDeliveredExercisesEmptyWithoutState() {
        XCTAssertTrue(ClaudeStore.deliveredExercises(defaults: makeDefaults()).isEmpty)
    }

    /// Verhalten: Unlesbarer Zustand (Datenmuell) ergibt eine leere Liste ohne Absturz.
    func testDeliveredExercisesEmptyWhenStateUnreadable() {
        let defaults = makeDefaults()
        defaults.set(Data("kein json {{{".utf8), forKey: ClaudeStore.stateKey)
        XCTAssertTrue(ClaudeStore.deliveredExercises(defaults: defaults).isEmpty)
    }

    // MARK: - AC-2

    /// Verhalten: Eine Lieferung veraendert weder den 67er-Katalog der Auswahl noch den Vorgabeschritt.
    func testPickerCatalogUnchangedByDelivery() throws {
        let de = try langBundle("de")
        let defaults = makeDefaults()
        try seed(defaults, [stored("claude.adler-stand", name: "Adler-Stand")])
        let catalog = WorkoutPhase.pickerCatalog(bundle: de)
        XCTAssertEqual(catalog.count, 67)
        XCTAssertFalse(catalog.contains { $0.id.hasPrefix("claude.") })
        XCTAssertEqual(WorkoutPhase.newDefault(bundle: de).exerciseId, catalog.first?.id)
    }

    // MARK: - AC-3

    /// Verhalten: Eine gelieferte Uebung steht alphabetisch zwischen ihren Katalognachbarn, Gesamtzahl 67 + N.
    func testOptionsInterleaveDeliveredAlphabetically() throws {
        let de = try langBundle("de")
        let catalog = WorkoutPhase.pickerCatalog(bundle: de)
        let before = catalog[30], after = catalog[31]
        let delivered = [(id: "claude.mitte", name: before.name + "x")]
        let options = WorkoutPhase.pickerOptions(catalog: catalog, delivered: delivered, bundle: de)
        XCTAssertEqual(options.count, 68)
        let idx = try XCTUnwrap(options.firstIndex { $0.id == "claude.mitte" })
        XCTAssertEqual(options[idx - 1].id, before.id)
        XCTAssertEqual(options[idx + 1].id, after.id)
    }

    // MARK: - AC-4

    /// Verhalten: Nur gelieferte Eintraege tragen den Zusatz "· von Claude"; Katalogeintraege bleiben unveraendert.
    func testOptionLabelHasVonClaudeSuffixOnlyForDelivered() throws {
        let de = try langBundle("de")
        let catalog = WorkoutPhase.pickerCatalog(bundle: de)
        let options = WorkoutPhase.pickerOptions(
            catalog: catalog, delivered: [(id: "claude.adler-stand", name: "Adler-Stand")], bundle: de)
        let claude = try XCTUnwrap(options.first { $0.id == "claude.adler-stand" })
        XCTAssertEqual(claude.label, "Adler-Stand · von Claude")
        XCTAssertTrue(claude.isClaude)
        let catalogOptions = options.filter { !$0.isClaude }
        XCTAssertEqual(catalogOptions.count, 67)
        XCTAssertEqual(catalogOptions.map(\.label).sorted(), catalog.map(\.name).sorted())
        XCTAssertFalse(catalogOptions.contains { $0.label.contains("von Claude") })
    }

    // MARK: - AC-5

    /// Verhalten: Die Wahl einer gelieferten Uebung uebernimmt Kennung und Namen in den Schritt.
    func testApplyClaudeSetsNameAndId() throws {
        let defaults = makeDefaults()
        try seed(defaults, [stored("claude.adler-stand", name: "Adler-Stand")])
        var phase = WorkoutPhase(name: "Planke", workDuration: 30, restDuration: 10,
                                 exerciseId: "builtin.planke", hint: nil)
        phase.apply(.claude(id: "claude.adler-stand"), defaults: defaults)
        XCTAssertEqual(phase.exerciseId, "claude.adler-stand")
        XCTAssertEqual(phase.name, "Adler-Stand")
    }

    /// Verhalten: Bei unbekannter Kennung bleibt der Name unveraendert.
    func testApplyClaudeUnknownIdKeepsName() {
        var phase = WorkoutPhase(name: "Planke", workDuration: 30, restDuration: 10,
                                 exerciseId: "builtin.planke", hint: nil)
        phase.apply(.claude(id: "claude.gibt-es-nicht"), defaults: makeDefaults())
        XCTAssertEqual(phase.name, "Planke")
    }

    // MARK: - AC-6

    /// Verhalten: Ein Schritt mit claude.*-Kennung gilt als Auswahl, wenn die Optionsliste einen Eintrag hat.
    func testClaudeIdWithOptionIsSelection() throws {
        let de = try langBundle("de")
        let options = WorkoutPhase.pickerOptions(
            catalog: WorkoutPhase.pickerCatalog(bundle: de),
            delivered: [(id: "claude.adler-stand", name: "Adler-Stand")], bundle: de)
        XCTAssertTrue(WorkoutPhase.isPickerSelection(exerciseId: "claude.adler-stand", options: options))
    }

    /// Verhalten: Ohne Option (zurueckgezogen) bleibt es die eigene Uebung; Name und Kennung bleiben erhalten.
    func testClaudeIdWithoutOptionStaysOwnExercise() throws {
        let de = try langBundle("de")
        let options = WorkoutPhase.pickerOptions(
            catalog: WorkoutPhase.pickerCatalog(bundle: de), delivered: [], bundle: de)
        XCTAssertFalse(WorkoutPhase.isPickerSelection(exerciseId: "claude.adler-stand", options: options))
        var phase = WorkoutPhase(name: "Adler-Stand", workDuration: 30, restDuration: 10,
                                 exerciseId: "claude.adler-stand", hint: nil)
        phase.applyKeepingClaudeId(ownName: "Adler-Stand")
        XCTAssertEqual(phase.exerciseId, "claude.adler-stand")
        XCTAssertEqual(phase.name, "Adler-Stand")
    }
}
