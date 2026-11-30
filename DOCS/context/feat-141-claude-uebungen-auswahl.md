# Kontext: feat-141-claude-uebungen-auswahl (#141, Teil von #44)

## Request Summary
Von Claude einzeln gelieferte Übungen (`claude.*`) sollen beim Bearbeiten eines Programmschritts in der
Übungsauswahl stehen, gekennzeichnet „von Claude“, neben den 67 mitgelieferten Übungen. Wählbar in einen
Schritt (Kennung `claude.*` bleibt im Schritt), nach Rückzug nicht mehr in der Auswahl.
PO-Entscheidung 29.11.2026: „In der Übungsauswahl“ (verworfen: „nur als Teil von Programmen“, „eigene Liste ‚Meine Übungen‘“).

## Related Files
- `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift`
  - `WorkoutPhase.pickerCatalog(bundle:)` (~Z. 317): nur `ExerciseDatabase.catalog`, alphabetisch.
  - `WorkoutPhase.apply(_ selection:)` (~Z. 298): Fälle `.catalog(id:)` (Name aus `ExerciseDatabase.info`) und `.own(name:)`.
    Für `claude.*` liefert `ExerciseDatabase.info` nil → Name bliebe der alte. Es braucht einen Claude-Zweig.
  - `applyKeepingClaudeId(ownName:)` (#51 2b-2): Schritt behält `claude.*` bei unverändertem Namen.
  - `PhaseEditorView` (~Z. 1709): `catalogOptions = WorkoutPhase.pickerCatalog()` (beim Öffnen gelesen),
    Menü-Picker `workout.phaseEditor.exercisePicker`, Optionen `workout.exercisePicker.option.<id>`, „Custom Exercise...“ (`own`).
    `init`: alles, was nicht `builtin.*` im Katalog ist, gilt als eigene Übung → ein Schritt mit `claude.*` erscheint heute
    als „Eigene Übung“ mit Namensfeld.
- `Meditationstimer iOS/Models/ClaudeStore.swift`: `readState`, `storedExercise(id:)`, `storedExerciseEntry` (privat),
  `badgeText(modifiedAt:)` („von Claude“ / „von Claude · angepasst“), lokalisiert DE/EN.
- `Meditationstimer iOS/Models/ClaudeApply.swift`: `ClaudeStoredExercise` (name, nameEn, category, …, claude: ClaudeOrigin);
  `applyWithdrawal` entfernt Übungen aus `state.exercises` (Programme mit Sperrprüfung, Übungen ohne).
- `Meditationstimer iOS/Views/ExerciseDetailSheet.swift`: Info-Blatt löst `claude.*` über `ClaudeStore.storedExercise` auf.
- UI-Tests: `LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift` – Lieferung per DEBUG-Einstieg
  `uitest-claude-apply` + Umgebung `UITEST_CLAUDE_DELIVERY` (`Meditationstimer_iOSApp.swift` ~Z. 110).
- Unit-Tests: `LeanHealthTimerTests/WorkoutPhaseMigrationTests.swift` (`test_pickerCatalog_has67DistinctLocalizedNames`),
  `ClaudeStoreTests.swift`, `ClaudeKennzeichenTests.swift`.

## Existing Patterns
- Kennzeichen „von Claude“ als Kapsel an Programmen/Atemübungen (Spec claude-annahme Regel 7) – Text aus `badgeText`.
- Claude-Übungen werden bewusst NICHT in `ExerciseDatabase.info(forId:)` aufgelöst (drei Katalog-Aufrufer setzen „nur Katalog“
  voraus); Zugriff ausschließlich über `ClaudeStore`. Diese Trennung beibehalten: eigene Claude-Liste neben dem Katalog.
- Anzeige-Name: `nameEn` existiert für englische Oberfläche (prüfen, wie Info-Blatt/Programm das nutzt).

## Dependencies / Dependents
- `pickerCatalog` wird auch von `newDefault` genutzt (erster Katalogeintrag als Vorgabe) – Vorgabe soll Katalog bleiben.
- Unit-Test erwartet 67 Einträge in `pickerCatalog` → Claude-Übungen getrennt liefern, nicht in `pickerCatalog` mischen.

## Existing Specs
- `openspec/specs/features/claude-annahme.md` Regel 2 („Übungen in den Übungskatalog“, Abweichung Schnitt 2a: eigener Speicher).

## Risks
- Menü-Picker (`.pickerStyle(.menu)`) kann keine Kapsel rendern → Kennzeichnung als Text im Eintrag oder eigener Abschnitt im Menü.
- Schritt mit zurückgezogener Claude-Übung: Auswahl-Wert zeigt auf nicht mehr vorhandene Option → muss sauber als eigene
  Übung (Name bleibt) erscheinen, kein leerer Picker.
- Sichtbare UI-Änderung → Entwurf vor Spec (Artefakt unter `docs/artifacts/feat-141-claude-uebungen-auswahl/`).

## Analysis

**Type:** Feature (sichtbare UI-Änderung → Entwurf vor Spec, PO-Freigabe des Entwurfs offen)

**Reproduktion (29.11.2026, Simulator iPhone 17 Pro, Wegwerf-Kopie + Walk-UI-Test):** Lieferung mit Übung
„Nackendehnung im Sitzen“ (`claude.nackendehnung-sitzen`) + Programm angenommen; Übungsauswahl im Schritt-Editor zeigt die
Übung nicht (`WALK claude-option exists: false`). Screenshots: `docs/artifacts/feat-141-claude-uebungen-auswahl/heute-*.png`.
Hinweis: Kategorie muss ein `ExerciseCategory`-Case sein (z. B. `stretching`, `core`) — `mobility` wird abgelehnt.

### Affected Files
| Datei | Change | Zweck |
|---|---|---|
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` | MODIFY | `ExerciseSelection.claude(id:)`-Zweig in `apply` (Name aus `ClaudeStore`), neue `WorkoutPhase.claudeOptions()`, `PhaseEditorView.init` (claude-Kennung mit vorhandener Option ≠ eigene Übung), Picker-Abschnitt |
| `Meditationstimer iOS/Models/ClaudeStore.swift` | MODIFY | öffentliche Liste gelieferter Übungen (Kennung + Name, alphabetisch) |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY | Abschnittstitel „Von Claude“ / „From Claude“ (ggf. vorhandener Schlüssel aus Info-Blatt) |
| `LeanHealthTimerTests/…` (neu `ClaudeUebungsauswahlTests.swift`) | CREATE | Optionen, apply-Zweig, Rückzug, init-Klassifikation |
| `LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift` | CREATE | Lieferung erscheint in Auswahl, übernehmbar, nach Rückzug weg |
| `LeanHealthTimerUITests/ClaudeSpeichernUITests.swift` | MODIFY | `testSchrittEditorBehaeltClaudeUebung` (~Z. 478) erwartet heute Namensfeld bei claude-Schritt → auf Picker-Wert umstellen |
| `openspec/specs/features/claude-annahme.md` | MODIFY | Regel 2 um Übungsauswahl ergänzen |
Unverändert: `ExerciseDatabase` (Katalog bleibt 67, `newDefault` bleibt Katalog), `ClaudeApply`, `ExerciseDetailSheet`.
`WorkoutHintUITests.test_exercisePicker_showsOnlyCatalogNames_german` (~Z. 365) zählt 67 `option.*` ohne Lieferung → bleibt gültig.

### Scope / Risk
App ca. 50–70 LoC in 3 Dateien; Risiko mittel-niedrig (nur Schritt-Editor, Katalog unangetastet).
- Rückzug, während ein Schritt die Übung nutzt: Option fehlt → Editor fällt auf „Eigene Übung“ + Namensfeld zurück (heutiges Verhalten), Kennung bleibt über `applyKeepingClaudeId`.
- Neue Revision mit anderem Namen: Schritt behält gespeicherten Namen bis zur Neuwahl.
- `nameEn` wird in der UI nirgends genutzt → nicht im Umfang (Englisch zeigt den gelieferten Namen).
- Menü-Picker kann keine Kapsel zeigen → Kennzeichnung über Abschnittstitel; XCUITest-Auffindbarkeit des Titels im Simulator prüfen.

### Technical Approach (Empfehlung, Plan-Agent bestätigt)
Variante A: eigener Abschnitt „Von Claude“ OBEN im Auswahlmenü (nur wenn Lieferungen vorhanden), darunter die 67 Katalogübungen,
zuletzt „Eigene Übung…“. Alternativen: B alphabetisch gemischt mit Zusatz „· von Claude“; C Abschnitt unten vor „Eigene Übung…“.
Optionen beim Öffnen des Editors gelesen (wie `catalogOptions`). Kennungen `workout.exercisePicker.option.claude.<slug>`.

### Open Questions
- PO: Freigabe des Entwurfs (A / B / C) — Entwurfsseite `docs/artifacts/feat-141-claude-uebungen-auswahl/entwurf.html`, veröffentlicht https://claude.ai/artifact/63VQEHZWUPt36YNytqRnJk (29.11.2026).

### PO-Entscheidung Entwurf (29.11.2026)
**Variante B gewählt: alphabetisch einsortiert** mit Zusatz „· von Claude“ am Eintrag (verworfen: A Abschnitt oben, C Abschnitt unten).
Damit entfällt der Abschnittstitel; Kennzeichnung steht am Eintrag selbst. Englisch: „· from Claude“.
