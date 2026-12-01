---
entity_id: feature-149-kein-claude-hinweis
type: feature
created: 2026-12-01
updated: 2026-12-01
status: draft
workflow: feat-149-kein-claude-hinweis
issue: 149
bundled: 150
parent: claude-annahme
---

# Hinweis „von Claude“ überall aus der App entfernen (#149, gebündelt mit #150)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Was Claude auf Hennings Auftrag liefert, sieht in der App aus wie Eigenes (PO 2026-11-30: „Es ist der Nutzer, der Claude beauftragt. Daher kein Hinweis ‚von Claude‘“). Alle sichtbaren Herkunftshinweise entfallen: Kapsel an Zeilen, Zusatz in der Übungsauswahl, Abschnitt „Von Claude“ in den Info-Ansichten, Zeile „Von Claude geliefert am …“ im Übungsdetail. Was Henning merkt: Gelieferte Atemübungen, Programme und Übungen unterscheiden sich äußerlich nicht von selbst angelegten. Die Begründung von Claude bleibt als „Empfohlene Anwendung“ lesbar.

Herkunft bleibt intern und unverändert: `ClaudeOrigin`, `modifiedAt`, Revision, Rücknahme, `CHANGED_ON_IPHONE`, Abschrift (`TranscriptBuilder`).

## Source

- Analyse: `DOCS/context/feat-149-kein-claude-hinweis.md`
- PO-Entscheidung 2026-12-01 (Variante a): Info-Ansicht zeigt Claudes Begründung unter „Empfohlene Anwendung“, ohne Hinweis auf Claude; leer → Standardtext.
- Vorbild (Prinzip schon umgesetzt): `DOCS/specs/features/feature-65-gewohnheiten-von-claude.md`, `ClaudeGewohnheitUITests` (Prüfung `label CONTAINS 'von Claude'` == 0).
- Wird aufgehoben/ersetzt: Kennzeichen-Teile in `DOCS/specs/features/feature-51-s3-kennzeichen.md`, `openspec/specs/features/claude-annahme.md`, `DOCS/specs/features/feature-141-claude-uebungen-auswahl.md`.

## Scope

In Scope: Entfernen der Anzeige in Atem-Liste, Programm-Liste, beiden Info-Ansichten, Übungsauswahl, Übungsdetail; Löschen der toten Typen, Funktionen und 8 Lokalisierungsschlüssel.

Nicht in Scope / nicht anfassen: `TrackerTab.swift`, `SmartRemindersView.swift`, `HabitStrip.swift`, `project.pbxproj` (andere Sitzungen), Watch, Widget, `TranscriptBuilder.swift`, `ClaudeOrigin` und Apply/Revision/Rücknahme, `modifiedAt`, `ExercisePickerOption.isClaude` (Sortierung).

## Affected Files

App-Code, ≈ 120 Zeilen gelöscht, ≈ 10 neu/geändert (Grenze ±250; Löschen zählt nicht, #99). Funktionen bleiben ≤ 50 Zeilen.

- `Meditationstimer iOS/Tabs/AtemView.swift` (MODIFY): Kapsel-`if` (ca. 188–191) weg; Info (ca. 329–340): immer Überschrift „Recommended Application“, Text = `preset.claude?.why` (nicht leer, `Text(verbatim:)`), sonst `recommendedUsage`.
- `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` (MODIFY): Kapsel-`if` (ca. 1328–1331) weg; Info (ca. 1494–1505) analog; `pickerOptions` (ca. 328–333): `label: $0.name`, Format „%@ · von Claude“ weg, `isClaude` bleibt.
- `Meditationstimer iOS/Views/ExerciseDetailSheet.swift` (MODIFY): `claudeOrigin` (ca. 25) und Block (ca. 93–100) weg; Typen `ClaudeOriginBadge`, `ClaudeOriginSection` (ca. 143–177) DELETE.
- `Meditationstimer iOS/Models/ClaudeStore.swift` (MODIFY): `storedExerciseOrigin` (ca. 106) und `badgeText` (ca. 120–124) DELETE.
- `Meditationstimer iOS/Localizable.xcstrings` (MODIFY): nur die 8 Schlüssel (ca. Zeilen 37–44) löschen: „von Claude“, „· angepasst“, „Von Claude“, „Geliefert am %@“, „Paket „%@““, „Warum“, „%@ · von Claude“, „Von Claude geliefert am %@“.

Tests (zählen nicht zum Budget):

- `LeanHealthTimerTests/ClaudeKennzeichenTests.swift` (MODIFY)
- `LeanHealthTimerTests/ClaudeUebungsauswahlTests.swift` (MODIFY)
- `LeanHealthTimerUITests/ClaudeKennzeichenUITests.swift` (MODIFY)
- `LeanHealthTimerUITests/ClaudeUebungsauswahlUITests.swift` (MODIFY)
- `LeanHealthTimerUITests/ReminderListUITests.swift` (MODIFY): Ausnahme `atem.row.` (ca. Zeile 408) entfernen.

Doku-Vermerke („aufgehoben durch #149“) in den drei alten Specs (siehe Source).

## Expected Behavior

- Input: Gelieferte (und ggf. später bearbeitete) Atemübung, Workout-Programm oder Übung von Claude.
- Output: Überall dieselbe Darstellung wie bei eigenen Einträgen; kein Text „von Claude“/„from Claude“ irgendwo in der App. Info-Ansicht von Claude-Einträgen: Überschrift „Empfohlene Anwendung“ (EN „Recommended Application“) mit Claudes `why`-Text; bei leerem `why` der Standardtext wie bei eigenen.
- Side effects: Keine neuen Permissions, AppStorage-Keys, Audio. 8 Lokalisierungsschlüssel entfallen. Keine Änderung an Speicherformat, Revision, Rücknahme.

## Acceptance Criteria

Unit = `LeanHealthTimerTests`, UI = `LeanHealthTimerUITests` (Startargument `uitest-claude-apply`, Prüfung wie `ClaudeGewohnheitUITests:105`).

- **AC-1:** Given eine gelieferte Atemübung, When die Atem-Liste (DE) erscheint, Then trägt ihre Zeile (`atem.row.`) kein Element mit Label `CONTAINS 'von Claude'` oder `'angepasst'`; Entsprechendes in EN (`'from Claude'`).
- **AC-2:** Given ein gelieferter Programm-Satz, When die Programm-Liste (Workout) erscheint, Then trägt die Programmzeile keine Kapsel „von Claude“ (DE) / „from Claude“ (EN).
- **AC-3:** Given eine gelieferte Atemübung oder ein Programm wurde auf dem iPhone bearbeitet (`modifiedAt` gesetzt), When die Zeile erscheint, Then steht dort weder „von Claude“ noch „· angepasst“.
- **AC-4:** Given eine gelieferte Atemübung mit `why`-Text, When die Info-Ansicht geöffnet wird, Then gibt es keinen Abschnitt „Von Claude“, kein Lieferdatum, keinen Paketnamen, keine Überschrift „Warum“; stattdessen die Überschrift „Empfohlene Anwendung“ mit dem `why`-Text.
- **AC-5:** Given ein gelieferter Programm-Satz mit `why`-Text, When die Info-Ansicht geöffnet wird, Then gilt AC-4 entsprechend.
- **AC-6:** Given ein gelieferter Eintrag mit leerem `why`, When die Info-Ansicht geöffnet wird, Then steht unter „Empfohlene Anwendung“ der Standardtext wie bei eigenen Einträgen.
- **AC-7:** Given eigene oder mitgelieferte Atemübungen/Programme, When Zeile und Info geöffnet werden, Then sind sie unverändert (Standardtext, keine Kapsel).
- **AC-8:** Given eine gelieferte Übung, When die Übungsauswahl im Schritt-Editor geöffnet wird, Then steht sie nur mit ihrem Namen im Menü und im Feld, ohne „· von Claude“/„· from Claude“ (DE und EN).
- **AC-9:** Given eine gelieferte Übung mit gleichem Namen wie eine Katalogübung, When die Optionen gebildet werden, Then steht der Katalogeintrag vor dem Claude-Eintrag; Given ein bestehender Schritt mit Claude-Kennung, Then wählt die Auswahl per Kennung den richtigen Eintrag, und das Wählen übernimmt Name und Kennung korrekt.
- **AC-10:** Given das Übungsdetail einer gelieferten Übung, When es geöffnet wird, Then fehlt die Zeile „Von Claude geliefert am …“; Kategorie, Wirkung und Anleitung sind weiter sichtbar.
- **AC-11:** Given eine Lieferung mit höherer Revision, When sie angenommen wird, Then wird der Eintrag aktualisiert (Revision erhöht); Given eine Rücknahme, Then entfällt der Eintrag bzw. wird die Herkunft gelöst wie bisher; beides ohne sichtbaren Hinweis. `CHANGED_ON_IPHONE` und `TranscriptBuilder`-Abschrift (`why`, `packageName`) bleiben unverändert.
- **AC-12:** Given die App-Quellen, When nach den Schlüsseln gesucht wird, Then fehlen die 8 Schlüssel in `Meditationstimer iOS/Localizable.xcstrings`, und `ClaudeOriginBadge`, `ClaudeOriginSection`, `badgeText`, `storedExerciseOrigin` kommen nirgends mehr vor (Grep leer).
- **AC-13:** Given jede Stelle der App (Atem, Workout, Übungsauswahl, Übungsdetail, Info-Ansichten), When mit Lieferungen durchlaufen, Then zeigt keine „von Claude“/„from Claude“ (Sammelprüfung UI, DE/EN).

## Test Plan

Unit (TDD RED zuerst; bestehende Tests umdrehen):

- `ClaudeKennzeichenTests`: `testBadgeText…` (2 Tests) und `testStoredExercise…` (2 Tests) entfallen mit dem Code; neu `testInfoTextUsesWhyWhenPresent` und `testInfoTextFallsBackToStandardWhenWhyEmpty` (AC-4–6, über die kleine Text-Auswahl, die Atem- und Programm-Info teilen oder einzeln prüfbar ist). `testExerciseInfoMapsCategoryEffectInstructions` bleibt (AC-10).
- `ClaudeUebungsauswahlTests`: `testOptionLabelHasVonClaudeSuffixOnlyForDelivered` wird zu `testOptionLabelIsPlainNameForDelivered` (AC-8); `testOptionsInterleaveDeliveredAlphabetically`, `testClaudeIdWithOptionIsSelection`, `testApplyClaudeSetsNameAndId` bleiben grün; neu `testCatalogBeforeClaudeOnEqualName` (AC-9).
- Bestehende Apply-/Revisions-/Rücknahme-Tests bleiben unverändert grün (AC-11).

UI (je AC, vor Umsetzung RED):

- `ClaudeKennzeichenUITests`: `testWorkoutRowShowsClaudeBadgeAndInfoShowsPackageAndWhy` → `testWorkoutRowHasNoBadgeAndInfoShowsWhy` (AC-2, AC-5); `testBreathRowShowsClaudeBadgeAndInfo` → `testBreathRowHasNoBadgeAndInfoShowsWhy` (AC-1, AC-4); `testBreathMinimalDeliveryStillHasInfoButton` prüft zusätzlich Standardtext (AC-6); `testBuiltinProgramHasNoClaudeBadge` bleibt (AC-7); `testClaudeExerciseInfoShowsTextsOnFirstTap` ohne Datumszeile (AC-10); `testEditedClaudeProgramShowsAngepasst` → `testEditedClaudeProgramHasNoAngepasst` (AC-3); `testClaudeBadgeIsLocalizedInEnglish` → `testNoClaudeHintInEnglish` (AC-1, AC-2, AC-13).
- `ClaudeUebungsauswahlUITests`: `testGelieferteUebungStehtImAuswahlmenue`, `testWahlUebernimmtGelieferteUebungInSchritt`, `testBestehenderSchrittZeigtGelieferteUebungAlsAuswahl` erwarten nur den Namen (AC-8, AC-9); `testEintragIstEnglischLokalisiert` prüft kein „from Claude“.
- `ReminderListUITests` (ca. 408): Ausnahme `atem.row.` entfällt; Prüfung läuft ohne Ausnahme grün (AC-1).
- Rücknahme/Aktualisierung: bestehende UI-Tests `testNachRueckzugVerschwindetEintragAusAuswahl` bleibt grün (AC-11).
- Screenshots (Beleg zum Prüfen): Workout-Liste, Atem-Liste, Übungsauswahl, jeweils mit gelieferten Einträgen ohne Kapsel.
- Grep-Kontrolle (AC-12): `rg "von Claude|from Claude|ClaudeOriginBadge|ClaudeOriginSection|badgeText|storedExerciseOrigin"` in App-Quellen und xcstrings leer.

Läufe nur über `./Scripts/run-uitests.sh Klasse/Methode`; gültig nur mit `Executed N tests`, N ≥ 1.

## Risiken

- Gleichnamige Einträge in der Übungsauswahl sehen gleich aus (selten; Auswahl per Kennung bleibt korrekt, Katalog zuerst).
- Löschen eines noch benutzten Schlüssels: nach Edit greppen.
- Textkonflikt in `Localizable.xcstrings` mit #155: nur die 8 Zeilen anfassen; inhaltlich unabhängig.

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| `openspec/specs/features/claude-annahme.md` | Eltern-Spec | Annahme, Revision, Rücknahme bleiben unverändert |
| `DOCS/specs/features/feature-65-gewohnheiten-von-claude.md` | Vorbild | Gewohnheiten bereits ohne Hinweis |
| `ClaudeOrigin` (`Meditationstimer iOS/Models/ClaudeApply.swift`) | Datenmodell | unverändert, weiter intern genutzt |

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine
- **Rationale:** Keine neue ADR. Reines Entfernen von Anzeige; Datenmodell, Speicherung und Lieferweg bleiben. Grundlage ist die PO-Entscheidung vom 2026-11-30 (Epic #44, Grundsatz) und 2026-12-01 (Info-Ansicht, Variante a).

## Definition of Done

- [ ] AC-1 bis AC-13 durch Unit- und UI-Tests belegt, alle grün (`Executed N tests`, N ≥ 1)
- [ ] Keine Fundstelle „von Claude“/„from Claude“ in App-Code und `Meditationstimer iOS/Localizable.xcstrings` (außer Kommentaren und `TranscriptBuilder`)
- [ ] Screenshots Workout-Liste, Atem-Liste, Übungsauswahl ohne Kapsel
- [ ] Simulator-Durchlauf: gelieferte Atemübung und Programm ohne Hinweis, Info zeigt Claudes Text unter „Empfohlene Anwendung“

## Changelog

- 2026-12-01: Initial spec created (Variante a, PO-Entscheidung 2026-12-01)
