# Context: feat-165-wiederholungen (#165, Epic #160 G5)

## Request Summary
Eine Workout-Übung kann statt einer Sekundendauer eine Wiederholungszahl haben („12×“). Im Abspieler läuft
kein Countdown; man tippt „Fertig“, dann geht es zur Pause/nächsten Übung. Die tatsächliche Dauer wird
gemessen und wie bisher an Apple Health übergeben. Zeitbasierte Schritte bleiben unverändert.
Nicht enthalten: Seitenwechsel (G6, #166). Entwurf: https://claude.ai/artifact/XA4djEpqDJ6SKCnNZ3NmDB
(liegt nicht im Repo; in /20-analyse prüfen und ggf. als Vorschau unter `DOCS/artifacts/feat-165-…` sichern).

## Related Files
| Datei | Rolle |
|---|---|
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:177` | `WorkoutSet` (phases, repetitions, totalSeconds Z.199) |
| `…/WorkoutProgramsView.swift:219` | `WorkoutPhase` (workDuration 1–600 s, restDuration 0–600 s, exerciseId, hint; eigenes Decoding ab Z.250) — **hier kommt das neue Feld hin** |
| `…/WorkoutProgramsView.swift:~453` | `WorkoutProgramSessionCard` = Abspieler: `startTimer` Z.1151 (0,05 s), `checkProgress` Z.1166 (Countdown-Ton bei ≤3 s, Ende bei elapsed ≥ phaseDuration), `advancePhase` Z.1241, `goToNextPhase` Z.1283, `togglePause` Z.825, Live Activity Z.543/743/772/847/890, `endSession` Z.752, `logSession` Z.792 |
| `…/WorkoutProgramsView.swift:1555 / 1726 / 1874` | Editor: `SetEditorView`, `PhaseEditorView` (Work-Wheel Z.1818 1…600, Rest-Wheel Z.1827), `WorkoutWheelPicker` |
| `Meditationstimer iOS/Tabs/WorkoutTab.swift` | Persistenz UserDefaults-JSON `workoutProgramSets` (Z.47/427/436), Defaults Z.875, Liste Z.107 |
| `Meditationstimer iOS/Models/FlowSpec.swift` | `FlowStep` (seconds, untilTap #163) Z.25; Brücke `FlowSpec(WorkoutSet)` Z.67 — ohne Aufrufer |
| `Meditationstimer iOS/Tabs/AtemView.swift:167–177, 761–772` | Vorbild „bis Tippen“: Fehltipp-Sperre 1 s, Schritt endet nie per Zeit |
| `Meditationstimer iOS/Services/HealthKitManager.swift:176` | `logWorkout(start:end:activity:pauses:)`; Dauer kommt aus `WorkoutSessionClock` (Uhrzeit), nicht aus dem Set |
| `Meditationstimer iOS/Models/ClaudeDelivery.swift:18–31`, `ClaudeApply.swift:165–185` | Claude-Lieferung: `workSeconds` Pflicht 1–600, kein Wiederholungsfeld |

## Existing Patterns
- Optionale neue Felder in gespeichertem JSON: `exerciseId`/`hint` (#48) mit `decodeIfPresent` → Altdaten bleiben gültig.
- #163 `untilTap`: optionales Bool, nil wird nicht kodiert; Golden-Test in `FlowSpecBridgeTests` Pflicht für neue Vorgaben.
- Health-Dauer misst bereits die Wanduhr (`WorkoutSessionClock` mit Pausen) → ein per Tipp beendeter Schritt
  braucht für Health voraussichtlich keine eigene Logik.

## Dependencies / Dependents
- Abhängig von #161 (erledigt). #166 (G6 Seitenwechsel) baut auf demselben Abspieler auf.
- Betroffen: `totalSeconds` (Anzeige Gesamtdauer, Live-Activity-Ende), Countdown-Ton/-Anzeige, Live Activity
  (Timer-Darstellung bei Schritt ohne Ende), Claude-Lieferformat (Erweiterung um Wiederholungen ist offene Frage
  → Scope-Entscheidung in /20-analyse), FlowSpec-Brücke (FlowStep kennt keine Wiederholungen).

## Existing Specs
`openspec/specs/features/workouts.md` (Programme Z.35ff, HealthKit Z.218ff), `workout-phase-timer-live-activity.md`,
`openspec/specs/integrations/claude-lieferformat.md` Z.80–94, `DOCS/adr/0001-inhaltsmodell-grundformen.md`.

## Tests
Unit: `FlowSpecBridgeTests`, `WorkoutPhaseMigrationTests`, `WorkoutSessionClockTests`, `ClaudeDeliveryDecodingTests`,
`ClaudeApplyTests`. UI: `WorkoutCountdownUITests`, `WorkoutHintUITests`, `ProgrammFreigabeUITests`, Vorbild `AtemSectionsUITests`.

## Risks
- Altdaten-Kompatibilität des UserDefaults-JSON (kein Schema-Versioning) → optional + Migrationstest.
- `totalSeconds`/Live Activity setzen feste Dauer voraus; Wiederholungs-Schritt zählt wie bei untilTap 0 s oder Schätzwert — zu entscheiden.
- Countdown-Ton bei ≤3 s darf für Wiederholungs-Schritte nicht feuern.
- Doppeltipp/Fehltipp auf „Fertig“ (Sperre wie Atem, 1 s).
- Pause während Wiederholungs-Schritt: gemessene Dauer muss Pausen ausklammern.
- Abspieler-Datei ist groß (~1900 Z.); Scoping-Limit 250 LoC App-Code im Auge behalten.

## Analysis

**Type:** Feature (Epic #160, G5). Design-Grundlage: ADR 0001 / #159, Entwurf A2 vom PO gewählt (Alternative A2-alt verworfen).
Detail-Entwurf für #165 (Abspieler + Editor) wird vor der Spec als eigene Seite vorgelegt (`DOCS/artifacts/feat-165-wiederholungen/`).

### Affected Files (Variante A, empfohlen)
| Datei | Change | Inhalt |
|---|---|---|
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` | MODIFY | `WorkoutPhase.reps: Int?` (decodeIfPresent/encodeIfPresent, Guard 1…99 sonst nil, reps hat Vorrang vor workDuration); Helper für Schrittdauer statt 5× `isWork ? workDuration : restDuration` (Z.540, 843, 886, 954, 1172; 0 bei reps); `checkProgress` Z.1166: bei reps-Arbeitsschritt kein Countdown-Ton, kein Auto-Ende; Knopf „Fertig“ neben Pause (Z.515) mit 1-s-Fehltipp-Sperre, in Pause gesperrt, löst `advancePhase` aus (Signal in `ProgressRingsView`); große „12×“ in der Ringmitte; Live Activity `phaseEndDate = nil` bei reps (Widget fällt auf endDate zurück, Widget unverändert); `totalSeconds` zählt reps-Schritt mit 0 s; Editor `PhaseEditorView` Z.1726ff: Umschalter „Zeit | Wiederholungen“, Rad 1…99; Zeilen-/Gesamttexte („12×“, „+ Wdh.“) |
| `Meditationstimer iOS/Models/FlowSpec.swift` | MODIFY | `FlowStep.reps: Int? = nil` (Muster untilTap); Brücke `FlowSpec(WorkoutSet)` setzt bei reps `seconds: 0, untilTap: true, reps: n` |
| `Meditationstimer iOS/Tabs/WorkoutTab.swift` | MODIFY (evtl.) | Listen-Gesamtdauer-Text |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY | neue Texte DE/EN |
| Tests | CREATE/MODIFY | `WorkoutPhaseMigrationTests` (Altdaten, Round-Trip, Guard), `FlowSpecBridgeTests` (Golden), Unit-Test Fehltipp-Sperre, UI-Test Wiederholungs-Ablauf (Vorbild `AtemSectionsUITests`) |

### Scope / Risk
| Variante | Dateien | LoC App | Bewertung |
|---|---|---|---|
| **A (empfohlen)** | 3–4 | ~120–160 | Modell, Abspieler, Editor, Brücke |
| B | 5–6 | ~200–240 | A + Claude-Lieferformat (`reps` in program_create) — Server-Vertrag außerhalb des Repos |
| C | 2 | ~80 | ohne Editor → für Henning nicht nutzbar |
Risiko: **mittel** — der Abspieler ist zentral und groß, Änderung aber lokal; Altdaten durch optionales Feld geschützt.

### Technical Approach
Reihenfolge: (1) Modell + Decoding + Migrationstests → (2) Schrittdauer-Helper → (3) Abspieler + Fertig-Knopf → (4) Editor + Texte → (5) FlowStep + Brücke + Golden-Test → (6) UI-Test.
Health: keine Änderung nötig — `WorkoutSessionClock` misst Start/Ende/Pausen nach Wanduhr.

### Nicht in diesem Schritt
Claude-Lieferformat mit Wiederholungen (eigenes Issue, Server-Seite abstimmen), Seitenwechsel (G6 #166), Schätzung der Wiederholungsdauer im Gesamtring, gesprochene Zahl, Widget-Umbau, Enum-Datenmodell.

### Open Questions (PO, über den Entwurf)
- Anzeige während der Wiederholungs-Übung: große „12×“ in den Ringen + „Fertig“ neben „Pause“ (Empfehlung) vs. Karte wie im Formenkatalog-Entwurf A2.
- Gesamtdauer-Text bei gemischten Programmen („6:00 min + Wdh.“).
- „Fertig“ während Pause gesperrt (Empfehlung).

### Stand Analyse (2026-12-02)
- Entwurfsseite geschrieben: `DOCS/artifacts/feat-165-wiederholungen/entwurf.html` (Empfehlung: 12× in den Ringen + „Fertig“ neben „Pause“; Alternative Karte ohne Ringe; Editor-Umschalter „Zeit | Wiederholungen“ vs. Schalter). Heute-Fotos `img/heute-{sitzung,editor}-{hell,dunkel}.png` macht ein Teilagent (wartet auf UI-Test-Sperre der #164-Sitzung).
- Offen: Fotos prüfen → Seite als Bild rendern (Chrome headless, hell/dunkel) → committen/pushen (`git add -f`) → Artefakt veröffentlichen → Issue-Kommentar mit Bildern → PO-Freigabe → `phase3_spec`.
- Folge-Issue Claude-Lieferformat mit Wiederholungen: #193 (ohne PO-Ja angelegt, dem PO nennen).
- **PO-Freigabe 2026-12-03:** Empfehlung (Ringe + „Fertig“ neben „Pause“; Umschalter „Zeit | Wiederholungen“). Wortlaut im Issue-Kommentar an #165. Spec stützt sich auf diesen Kommentar.
