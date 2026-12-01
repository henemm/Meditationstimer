# Context: #149 (+#150) Hinweis „von Claude“ überall entfernen

## Request Summary
PO-Grundsatz 2026-11-30: Was Claude liefert, sieht in der App aus wie Eigenes. Kein Kennzeichen an Zeilen
(Workout-Programme, Atemübungen), kein „· von Claude“ in der Übungsauswahl, kein Abschnitt „Von Claude“ in den
Info-Ansichten, kein „Von Claude geliefert am …“ im Übungsdetail. Herkunft bleibt intern (Revision, Zurücknehmen,
`CHANGED_ON_IPHONE`). #150 ist in #149 zusammengelegt (gleiches Ziel). Abgestimmt mit den Sitzungen an #63-3
(TrackerTab, SmartRemindersView, HabitStrip, pbxproj – tabu bis Merge) und #155 (neue Schlüssel in xcstrings).

## Related Files (App)
| Datei | Stelle | Inhalt |
|---|---|---|
| `Meditationstimer iOS/Tabs/AtemView.swift` | 188–191 | `ClaudeOriginBadge` in der Zeile |
| `Meditationstimer iOS/Tabs/AtemView.swift` | 329–340 | Info: `ClaudeOriginSection` statt „Recommended Application“ |
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` | 328–333 | `pickerOptions`: Format „%@ · von Claude“ |
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` | 1328–1331 | `ClaudeOriginBadge` in der Programmzeile |
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` | 1494–1505 | Info: `ClaudeOriginSection` statt „Recommended Application“ |
| `Meditationstimer iOS/Views/ExerciseDetailSheet.swift` | 25, 93–100 | „Von Claude geliefert am %@“ |
| `Meditationstimer iOS/Views/ExerciseDetailSheet.swift` | 143–177 | Typen `ClaudeOriginBadge`, `ClaudeOriginSection` |
| `Meditationstimer iOS/Models/ClaudeStore.swift` | 106, 120–124 | `storedExerciseOrigin` (nur Übungsdetail), `badgeText` |
| `Meditationstimer iOS/Localizable.xcstrings` | 37–44 | 8 Schlüssel („von Claude“, „· angepasst“, „Von Claude“, „Geliefert am %@“, „Paket „%@““, „Warum“, „%@ · von Claude“, „Von Claude geliefert am %@“) |

`ExercisePickerOption.isClaude` bleibt (Sortierung: Katalog vor Claude bei Namensgleichstand).

## Related Files (Tests)
- Unit: `ClaudeKennzeichenTests` (badgeText, Origin im Info-Blatt), `ClaudeUebungsauswahlTests:119–131` (Label mit Zusatz).
- UI: `ClaudeKennzeichenUITests` (Kapsel, Info-Abschnitt, „· angepasst“, EN-Text), `ClaudeUebungsauswahlUITests:271–320`
  (Menü- und Feldtext mit Zusatz), `ReminderListUITests:408` (schließt `atem.row.` aus – Ausnahme wird überflüssig),
  `ClaudeGewohnheitUITests:105` (Vorbild für „kein Kennzeichen“-Prüfung).

## Existing Patterns
- #65 Runde 1 (Gewohnheiten von Claude) hat das Prinzip schon umgesetzt: Herkunft nur in `claudeOriginData`,
  UI-Test prüft `label CONTAINS 'von Claude'` == 0 (DE/EN).

## Dependencies / Dependents
- `ClaudeOrigin` (ClaudeApply.swift) bleibt unverändert – Apply/Update/Rücknahme lesen ihn weiter.
- `modifiedAt` bleibt (wird für `CHANGED_ON_IPHONE` gebraucht), nur nicht mehr angezeigt.
- `storedExerciseOrigin` hat außer dem Übungsdetail keinen Nutzer → entfällt mit.

## Offene Produktfrage (für Analyse)
Info-Ansicht einer gelieferten Atemübung / eines Programms: Heute steht dort statt „Empfohlene Anwendung“ der
Abschnitt „Von Claude“ mit Datum, Paket und „Warum“ (Claudes Begründung). Nach dem Entfernen:
(a) Claudes Begründungstext unter der normalen Überschrift „Empfohlene Anwendung“ zeigen (Inhalt bleibt, Herkunft weg) – Empfehlung;
(b) wie eigene Einträge den allgemeinen Satz „Regular practice for best results.“ zeigen (Begründung geht in der App verloren).

## Risks
- Übungsauswahl: Hat eine gelieferte Übung denselben Namen wie eine Katalogübung, stehen zwei gleich lautende
  Einträge im Menü (heute durch den Zusatz unterscheidbar). Selten; Claude legt neue Übungen mit eigenem Namen an.
- Tests, die den Kennzeichen-Text erwarten, müssen umgedreht werden (TDD RED: „kein Hinweis“).
- xcstrings: nur Löschen der 8 Schlüssel; #155 fügt eigene Schlüssel hinzu → Textkonflikt beim Zusammenführen möglich, inhaltlich unabhängig.

## Analysis

**Type:** Feature (Änderung: Entfernen sichtbarer Herkunftshinweise)

### Affected Files (Change Type)
| Datei | Change | Was |
|---|---|---|
| `Meditationstimer iOS/Tabs/AtemView.swift` | MODIFY | Kapsel-`if` (188–191) weg; Info: `if let origin … else` → immer „Recommended Application“, Text = `preset.claude?.why` (nicht leer, `Text(verbatim:)`) sonst `recommendedUsage` |
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` | MODIFY | Kapsel-`if` (1328–1331) weg; Info analog (1494ff.); `pickerOptions`: `label: $0.name`, `format` weg, `isClaude` bleibt (Sortierung) |
| `Meditationstimer iOS/Views/ExerciseDetailSheet.swift` | MODIFY | `claudeOrigin` (25) + Block 93–100 weg; `ClaudeOriginBadge`, `ClaudeOriginSection` (143–177) DELETE |
| `Meditationstimer iOS/Models/ClaudeStore.swift` | MODIFY | `storedExerciseOrigin` (106) und `badgeText` (120–124) DELETE |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY | nur Zeilen 37–44 (8 Schlüssel) löschen; Root-`Localizable.xcstrings` enthält keine |
| Tests | MODIFY | ClaudeKennzeichenTests, ClaudeKennzeichenUITests, ClaudeUebungsauswahlTests:119–131, ClaudeUebungsauswahlUITests:271–320 umdrehen („kein Hinweis“, Vorbild ClaudeGewohnheitUITests:105); ReminderListUITests:408 Ausnahme `atem.row.` entfernen |
| Specs | MODIFY | `DOCS/specs/features/feature-51-s3-kennzeichen.md`, `openspec/specs/features/claude-annahme.md`, `DOCS/specs/features/feature-141-claude-uebungen-auswahl.md` (Vermerk: aufgehoben durch #149) |

Nicht angefasst: Watch, Widget (keine Hinweise), `TranscriptBuilder.swift:143` (Abschrift an Claude liest why/packageName weiter), `ClaudeOrigin`, Apply/Revision/Rücknahme, `modifiedAt`. Tabu (andere Sitzungen): TrackerTab, SmartRemindersView, HabitStrip, pbxproj.

### Scope / Risk
~120 Zeilen gelöscht, ~10 neu/geändert, 5 App-Dateien. Risiko niedrig (nur Anzeige). Risiken: gelöschter Schlüssel noch in Verwendung (nach Edit greppen); xcstrings-Konflikt mit #155 (nur 37–44 anfassen); Übungsauswahl mit gleichnamigen Einträgen sieht gleich aus, Auswahl bleibt korrekt (Tags per Kennung).

### Technical Approach / Reihenfolge
Specs → RED-Tests („kein von Claude“, DE/EN; Info zeigt Claudes Text unter „Empfohlene Anwendung“) → Aufrufstellen entfernen → tote Typen, ClaudeStore-Funktionen, Schlüssel → Grep-Kontrolle.

### Varianten Info-Ansicht
| Variante | Anzeige bei Claude-Eintrag | Bewertung |
|---|---|---|
| a | „Empfohlene Anwendung“ mit Claudes Begründungstext | Inhalt bleibt, Herkunft weg; +6 Zeilen je Ansicht — **Empfehlung** |
| b | „Empfohlene Anwendung“ mit allgemeinem Standardsatz | einfachster Weg, Claudes Begründung geht in der App verloren, Satz passt nicht zum Eintrag |
| c | Abschnitt ganz weg | uneinheitlich zu eigenen Einträgen |

### Open Questions
- ENTSCHIEDEN (PO 2026-12-01): Variante a — Claudes Begründungstext unter „Empfohlene Anwendung“, ohne Hinweis auf Claude; leer → Standardsatz.
