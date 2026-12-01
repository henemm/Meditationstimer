//
//  ClaudeKennzeichenTests.swift
//  LeanHealthTimerTests
//
//  Gelieferte Uebungen im Info-Blatt (#51 Schnitt 3); Kennzeichen "von Claude" entfaellt (#149).
//  Spec: DOCS/specs/features/feature-149-kein-claude-hinweis.md (AC-4 bis AC-6, AC-10).
//  Neue API (fehlt noch, daher Compile-Fehler = RED), geteilt von Atem- und Programm-Info:
//    ClaudeStore.infoText(why: String?, standard: String) -> String
//    (why, wenn nach Trimmen nicht leer; sonst standard)
//  Entfallen: ClaudeStore.badgeText(modifiedAt:)
//

import XCTest
@testable import Lean_Health_Timer

final class ClaudeKennzeichenTests: XCTestCase {

    private var suiteNames: [String] = []

    override func tearDown() {
        for name in suiteNames { UserDefaults().removePersistentDomain(forName: name) }
        suiteNames = []
        super.tearDown()
    }

    // MARK: - Hilfen

    private func makeDefaults() -> UserDefaults {
        let name = "ClaudeKennzeichenTests.\(UUID().uuidString)"
        suiteNames.append(name)
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    private func origin(_ itemId: String) -> ClaudeOrigin {
        ClaudeOrigin(itemId: itemId, revision: 1, why: "Weil es dem Ruecken guttut.", packageId: "claude.paket",
                     packageName: "Paket", deliveredAt: Date(timeIntervalSince1970: 1_700_000_000))
    }

    private func stored(_ itemId: String, name: String, category: String, effect: String,
                        instructions: String, notes: String? = nil) -> ClaudeStoredExercise {
        ClaudeStoredExercise(id: UUID(), name: name, nameEn: nil, category: category, effect: effect,
                             instructions: instructions, notes: notes, claude: origin(itemId))
    }

    private func seed(_ defaults: UserDefaults, _ exercises: [ClaudeStoredExercise]) throws {
        let state = ClaudeStoredState(exercises: exercises, log: [])
        defaults.set(try JSONEncoder().encode(state), forKey: ClaudeStore.stateKey)
    }

    private func seededDefaults() throws -> UserDefaults {
        let defaults = makeDefaults()
        try seed(defaults, [
            stored("claude.vierfuessler-diagonal", name: "Vierfuessler diagonal", category: "core",
                   effect: "Staerkt den Rumpf.", instructions: "1) Vierfuessler\n2) Arm und Bein strecken"),
            stored("claude.mit-hinweis", name: "Mit Hinweis", category: "core",
                   effect: "Wirkung", instructions: "Ausfuehrung", notes: "Langsam"),
            stored("claude.kategorie-unbekannt", name: "Kategorie unbekannt", category: "unknown",
                   effect: "Wirkung", instructions: "Ausfuehrung")
        ])
        return defaults
    }

    // MARK: - AC-1

    /// Verhalten: Eine von Claude gelieferte Uebung wird ueber ihre Kennung aus dem gespeicherten Zustand gelesen,
    /// mit Name, Kategorie, Wirkung und Ausfuehrung unveraendert.
    func testStoredExerciseResolvesClaudeIdFromState() throws {
        let defaults = try seededDefaults()
        let info = try XCTUnwrap(ClaudeStore.storedExercise(id: "claude.vierfuessler-diagonal", defaults: defaults),
                                 "Gelieferte Uebung wird nicht aufgeloest")
        XCTAssertEqual(info.name, "Vierfuessler diagonal")
        XCTAssertEqual(info.category, .core)
        XCTAssertEqual(info.effect, "Staerkt den Rumpf.")
        XCTAssertEqual(info.instructions, "1) Vierfuessler\n2) Arm und Bein strecken")
        XCTAssertNil(info.notes)
    }

    // MARK: - AC-2 und AC-12 (Unit)

    /// Verhalten: Katalog-, eigene und unbekannte Kennungen sowie ein leerer Zustand liefern nichts;
    /// der Katalog bleibt Sache von `ExerciseDatabase`.
    func testStoredExerciseReturnsNilForUnknownOrBuiltinId() throws {
        let defaults = try seededDefaults()
        XCTAssertNil(ClaudeStore.storedExercise(id: "builtin.planke", defaults: defaults))
        XCTAssertNil(ClaudeStore.storedExercise(id: "own.mein-schritt", defaults: defaults))
        XCTAssertNil(ClaudeStore.storedExercise(id: "claude.gibt-es-nicht", defaults: defaults))
        XCTAssertNil(ClaudeStore.storedExercise(id: "claude.vierfuessler-diagonal", defaults: makeDefaults()),
                     "Leerer claudeState darf nichts liefern")
        XCTAssertNotNil(ClaudeStore.storedExercise(id: "claude.vierfuessler-diagonal", defaults: defaults),
                        "Kontrolle: die gelieferte Uebung selbst muss aufloesbar sein")
    }

    // MARK: - AC-3

    /// Verhalten: Hinweise werden uebernommen; eine unbekannte Kategorie fuehrt nicht zu "nicht verfuegbar",
    /// sondern faellt auf Ganzkoerper zurueck.
    func testExerciseInfoMapsCategoryEffectInstructions() throws {
        let defaults = try seededDefaults()
        let withNotes = try XCTUnwrap(ClaudeStore.storedExercise(id: "claude.mit-hinweis", defaults: defaults))
        XCTAssertEqual(withNotes.notes, "Langsam")
        let unknown = try XCTUnwrap(ClaudeStore.storedExercise(id: "claude.kategorie-unbekannt", defaults: defaults),
                                    "Unbekannte Kategorie darf die Uebung nicht verschwinden lassen")
        XCTAssertEqual(unknown.category, .fullBody)
        XCTAssertEqual(unknown.effect, "Wirkung")
        XCTAssertEqual(unknown.instructions, "Ausfuehrung")
    }

    // MARK: - AC-4 bis AC-6 (#149)

    /// Verhalten: Hat Claude eine Begruendung mitgeliefert, zeigt die Info genau diesen Text
    /// (ohne Hinweis auf Claude), egal ob Atem- oder Programm-Info.
    func testInfoTextUsesWhyWhenPresent() {
        let why = "Weil es dem Ruecken guttut."
        XCTAssertEqual(ClaudeStore.infoText(why: why, standard: "Standardtext"), why)
    }

    /// Verhalten: Fehlt die Begruendung (nil, leer oder nur Leerraum), steht der Standardtext wie bei eigenen Eintraegen.
    func testInfoTextFallsBackToStandardWhenWhyEmpty() {
        let standard = "Standardtext"
        XCTAssertEqual(ClaudeStore.infoText(why: nil, standard: standard), standard)
        XCTAssertEqual(ClaudeStore.infoText(why: "", standard: standard), standard)
        XCTAssertEqual(ClaudeStore.infoText(why: "   ", standard: standard), standard)
    }
}
