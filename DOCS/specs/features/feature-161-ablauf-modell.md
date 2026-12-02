---
entity_id: feature-161-ablauf-modell
type: feature
created: 2026-12-02
updated: 2026-12-02
status: draft
workflow: feat-161-ablauf-modell
issue: 161
parent: epic-160-inhaltsmodell-umbau
---

# G1 Ablauf-Modell und Leser-Brücke (#161)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Atemübungen und Workout-Programme sind heute zwei getrennte Datentypen mit getrennter Abspiel-Logik. Für den Umbau nach ADR 0001 (Epic #160) braucht es ein gemeinsames Modell „Ablauf aus Schritten“ und eine reine Leser-Brücke, die die vorhandenen Vorgaben als Ablauf liest. G1 liefert nur Modell und Brücke samt Tests; kein Bildschirm, kein Abspieler und keine Speicherung ändern sich. Sichtbar für Henning: nichts.

## Source

- Kontext und Analyse (maßgeblich): `DOCS/context/feat-161-ablauf-modell.md`
- Entscheidung: `DOCS/adr/0001-inhaltsmodell-grundformen.md` (Grundform „Ablauf“, Regel „Leser-Brücke, je Vorgabe ein Test“)
- Vorbild: `DOCS/specs/features/feature-117-stabile-kennungen.md` (feste Kennungen, Golden-Werte)

## Affected Files

- `Meditationstimer iOS/Models/FlowSpec.swift` (neu, App-Code, unter `#if os(iOS)` wie die Quelltypen)
- `LeanHealthTimerTests/FlowSpecBridgeTests.swift` (neu, Testcode, zählt nicht zum Zeilenbudget)

Keine Bestandsdatei wird geändert. Kein neuer Speicher-Schlüssel, kein neues Feld in `AtemView.Preset`, `WorkoutSet` oder `WorkoutPhase`, keine Berechtigung, keine Lokalisierung. Der Projektordner ist synchronisiert: neue Dateien werden automatisch aufgenommen.

## Scope

- 1 neue App-Datei, 1 neue Testdatei, 0 geänderte Bestandsdateien.
- App-Code-Schätzung: höchstens 120 Zeilen (Grenze 250), jede Funktion unter 50 Zeilen.

## Dependencies

| Abhängigkeit | Art | Zweck |
|---|---|---|
| `AtemView.Preset` (`Meditationstimer iOS/Tabs/AtemView.swift`) | liest | Quelle der Atem-Brücke |
| `WorkoutSet`, `WorkoutPhase` (`Meditationstimer iOS/Tabs/WorkoutProgramsView.swift`) | liest | Quelle der Workout-Brücke |
| `MeditationTab.defaultPresets`, `defaultWorkoutSets` | liest (nur Tests) | eingebaute Vorgaben für die Golden-Tests |

Abhängige: keine (noch kein Abspieler nutzt das Modell; folgt ab G2).

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** ADR-0001 (`DOCS/adr/0001-inhaltsmodell-grundformen.md`) — Grundform „Ablauf“, Regel „Leser-Brücke, je Vorgabe ein Test gleiche UUID = gleicher Ablauf“.

## Modell (Entscheidung: reiner Leser, Variante b)

Alle Typen sind `Equatable` und `Codable` (synthetisiert).

- `FlowSpec`: `id: UUID` (= Kennung der Vorgabe), `name: String`, `look: FlowLook`, `sections: [FlowSection]`.
- `FlowSection`: `steps: [FlowStep]`, `rounds: Int`. Ein Abschnitt ist ein Muster, das `rounds`-mal läuft.
- `FlowStep`: `cue: StepCue`, `seconds: Int`, `text: String?`, `say: String?`. `text` und `say` sind optional.
- `StepCue` (Klang-Vorgabe, feste Liste, `String`-RawValue): `inhale`, `holdIn`, `exhale`, `holdOut`, `work`, `rest`. Das Klangthema bleibt Nutzereinstellung, kein Feld.
- `FlowLook` (Darstellungs-Vorgabe, feste Liste, `String`-RawValue): `breath`, `workout`.
- Schritte und Abschnitte haben keine eigene Kennung. Gleichheit hängt damit nie an der (je Start zufälligen) `WorkoutPhase.id`.
- Nicht in G1: Wiederholungen statt Zeit, „bis Tippen“, Seite, `totalSeconds`. Das Modell ist dafür später über optionale Felder erweiterbar.
- Die Schlusspause der letzten Runde ist nicht Teil des Modells. Sie bleibt Abspielregel (G2/G4). Die angezeigte Dauer von `WorkoutSet.totalSeconds` (zählt sie mit) bleibt davon unberührt.
- „Übung n von N“ und „Runde n von M“ erzeugt später der Abspieler aus der Position, es sind keine Felder.

## Leser-Brücke

- `FlowSpec.init(_ preset: AtemView.Preset)`: `id = preset.id`, `name = preset.name`, `look = .breath`, ein Abschnitt mit `rounds = repetitions`. Schritte in Reihenfolge: `inhale(inhale)`, `holdIn(holdIn)` nur wenn `holdIn > 0`, `exhale(exhale)`, `holdOut(holdOut)` nur wenn `holdOut > 0`. Dem Abspiel-Verhalten in `AtemView` entsprechend (Halten bei 0 wird übersprungen, Ein- und Ausatmen immer gespielt). `text` und `say` sind `nil`.
- `FlowSpec.init(_ set: WorkoutSet)`: `id = set.id`, `name = set.name`, `look = .workout`, ein Abschnitt mit `rounds = repetitions`. Je Phase ein Schritt `work(workDuration)` mit `text = phase.name` und `say = phase.hint`, danach ein Schritt `rest(restDuration)` nur wenn `restDuration > 0`. `exerciseId` und `emoji` gehen nicht ein.

## Golden-Werte (Atemübungen)

Quelle: `MeditationTab.defaultPresets`. Erwartung je Vorgabe: Kennung, Name, `look = .breath`, ein Abschnitt, Runden, Schritte (Cue = Sekunden).

| Name | Kennung | Runden | Schritte |
|---|---|---|---|
| Box Breathing | `e1d5a3c9-6f28-47b0-9d14-b5a07e8c2f65` | 10 | inhale 4, holdIn 4, exhale 4, holdOut 4 |
| Calming Breath | `73c9b0f4-8a2e-4e61-bf05-1d6c4a97e836` | 10 | inhale 4, exhale 6 |
| Coherent Breathing | `a8f24d61-3b97-4c0a-8e72-f40b6d1359c7` | 12 | inhale 5, exhale 5 |
| Deep Calm | `0d6e9b35-c7a1-4f83-a248-8b9e31f5d078` | 8 | inhale 7, exhale 5 |
| Relaxing Breath | `4f91c7e8-52d0-4b3a-9c86-a2e7d0481b59` | 10 | inhale 4, holdIn 7, exhale 8 |
| Rhythmic Breath | `b3a07f52-9e64-4d1c-85f9-3c5d82e6a41a` | 8 | inhale 6, holdIn 3, exhale 6, holdOut 3 |

Alle `text` und `say` sind `nil`.

## Golden-Werte (Workout-Programme)

Quelle: `defaultWorkoutSets` (`WorkoutTab.swift:875`). `look = .workout`, ein Abschnitt. Schritt `work(s) „Name“` mit `text = Name`, `say = nil` (keine eingebaute Phase trägt einen Hinweis); `rest(s)` mit `text = nil`.

**Tabata Classic** (`5a1e8c32-7b4d-4f19-9c60-2d3e8a41b701`), Runden 1, 15 Schritte:
7 mal [`work 20 „Burpees“`, `rest 10`], danach `work 20 „Burpees“` (letzte Phase hat Pause 0, kein `rest`).

**Core Circuit** (`9f3b72d4-1c85-4a6e-b2f7-6e0d54c8a912`), Runden 3, 12 Schritte:
`work 45 „Planke“`, `rest 15`, `work 30 „Seitliche Planke links“`, `rest 15`, `work 30 „Seitliche Planke rechts“`, `rest 15`, `work 40 „Fahrrad-Crunches“`, `rest 15`, `work 30 „Beinheben“`, `rest 15`, `work 40 „Russian Twists“`, `rest 10`.

**Full Body Burn** (`c47d09ab-e2f6-4358-8a1b-93b7f5d20c43`), Runden 3, 12 Schritte:
`work 30 „Burpees“`, `rest 20`, `work 40 „Kniebeugen“`, `rest 20`, `work 30 „Liegestütze“`, `rest 20`, `work 30 „Mountain Climbers“`, `rest 20`, `work 40 „Ausfallschritte“`, `rest 20`, `work 45 „Planke“`, `rest 10`.

**Quick Burn** (`2b86f1e7-04ca-4d92-a5e3-7c18d9b36f04`), Runden 3, 7 Schritte:
`work 30 „Burpees“`, `rest 15`, `work 30 „Mountain Climbers“`, `rest 15`, `work 30 „Hampelmänner“`, `rest 15`, `work 30 „Planke“` (Pause 0, kein `rest`).

Diese Werte sind als Literale im Test festzuschreiben, nie aus dem Code abgeleitet.

## Expected Behavior

- Input: eine Atem-Vorgabe oder ein Workout-Set (eingebaut, gespeichert oder aus altem JSON dekodiert).
- Output: ein `FlowSpec` mit gleicher Kennung und dem Ablauf, den die heutige Abspiel-Logik spielt (ohne Schlusspause der letzten Runde).
- Side effects: keine. Nichts im Bestand ruft das Modell auf; es wird nichts gespeichert.

## Acceptance Criteria

- **AC-1 (Golden Atem):** Given je eine der 6 Atem-Vorgaben aus `MeditationTab.defaultPresets`, When `FlowSpec(preset)` gebildet wird, Then entspricht der Ablauf genau der Golden-Tabelle (Kennung, Name, Look, Runden, Schritte inkl. Auslassen von Halten = 0). Je Vorgabe ein eigener Test. Zusätzlich: `defaultPresets.count == 6`.
- **AC-2 (Golden Workout):** Given je eines der 4 Sets aus `defaultWorkoutSets`, When `FlowSpec(set)` gebildet wird, Then entspricht der Ablauf genau der Golden-Beschreibung (Kennung, Name, Look, Runden, Schritte mit `text`, kein `rest` bei Pause 0). Je Programm ein eigener Test. Zusätzlich: `defaultWorkoutSets.count == 4`.
- **AC-3 (gleiche Kennung = gleicher Ablauf):** Given dieselbe Vorgabe zweimal gelesen, Then sind beide Abläufe gleich und tragen die feste Kennung der Vorgabe.
- **AC-4 (Phasen-IDs irrelevant):** Given zwei Sets mit gleichem Inhalt, aber verschiedenen `WorkoutPhase.id`, Then sind ihre Abläufe gleich.
- **AC-5 (Alt-JSON Atem):** Given JSON eines Atem-Presets ohne `description`, `claude`, `modifiedAt`, When es dekodiert und gelesen wird, Then entsteht der erwartete Ablauf.
- **AC-6 (Alt-JSON Workout):** Given JSON eines Sets mit Phasen ohne `exerciseId` und `hint` (und ohne `description`, `claude`, `modifiedAt`), When es dekodiert und gelesen wird, Then entsteht der erwartete Ablauf, `say = nil`.
- **AC-7 (Rundreise):** Given ein `FlowSpec`, When es kodiert und wieder dekodiert wird, Then ist das Ergebnis gleich. Der Nachweis läuft für einen Atem- und einen Workout-Ablauf.
- **AC-8 (neue Felder optional):** Given JSON eines `FlowStep` ohne `text` und `say`, Then dekodiert es mit beiden `nil`.
- **AC-9 (Regression):** Alle bestehenden Unit-Tests bleiben grün (u. a. `StableDefaultIdsTests`, `WorkoutPhaseMigrationTests`, `ClaudeStoreTests`).

## Test Plan

Datei `LeanHealthTimerTests/FlowSpecBridgeTests.swift`, XCTest, `@testable import Lean_Health_Timer`, deutsche `testXyz`-Namen.

- [ ] Unit Test AC-1: 6 Golden-Tests Atem (Literale, Zugriff über `MeditationTab.defaultPresets` per Kennung) plus Anzahl 6
- [ ] Unit Test AC-2: 4 Golden-Tests Workout (Literale, Zugriff über `defaultWorkoutSets` per Kennung) plus Anzahl 4
- [ ] Unit Test AC-3: zweimal lesen ergibt Gleiches, Kennung = Golden-UUID
- [ ] Unit Test AC-4: andere `WorkoutPhase.id` ergibt gleichen Ablauf
- [ ] Unit Test AC-5/AC-6: Alt-JSON Atem und Workout dekodieren und lesen
- [ ] Unit Test AC-7/AC-8: Rundreise, `FlowStep` ohne `text`/`say` dekodiert
- [ ] Bestehende Unit-Suite komplett grün (AC-9)
- UI-Test: kein neuer. Es gibt keine sichtbare Änderung und keinen Aufrufer. Als Nachweis „unverändert“ laufen die vorhandenen Tests in `LeanHealthTimerUITests/BackgroundMeditationUITests.swift`: `test_breathingExercise_backgroundForeground_sessionStillRunning` (Atemübung startet und läuft) und `test_backgroundForeground_sessionStillRunning` (Programm, dort Tabata Classic, startet und läuft). Aufruf nur über das Skript, z. B. `./Scripts/run-uitests.sh BackgroundMeditationUITests/test_backgroundForeground_sessionStillRunning`; gültig nur mit `Executed N tests`, N ≥ 1.

Zusätzlich nach der Umsetzung der übliche Durchlauf im Simulator: Atemübung Box Breathing und Programm Tabata Classic starten und laufen unverändert (Screenshot).

## Alternativen

- (a) Abspielen expandiert (jede Runde als eigene Schritte): Treue voll, aber Runden gehen verloren, passt schlecht zu G2 bis G5.
- (c) Variante b plus gespeichertes Ablauf-Feld in Preset und WorkoutSet: Doppelwahrheit und Migration in zwei Bestandsdateien, mittleres Risiko, ca. 150 Zeilen.
- Gewählt wird (b), weil nichts gespeichert wird und das Migrationsrisiko entfällt. Keine bestehende ADR wird gekippt; ADR 0001 wird umgesetzt.

## Risiken und Restpunkte

- Abspiel-Treue: Die Brücke bildet nur die Struktur ab. Dauer-Abweichung zu `WorkoutSet.totalSeconds` (Schlusspause) entscheidet G4.
- `BreathPreset.swift` (altes, ungenutztes Modell) bleibt unberührt.
- Keine offenen PO-Fragen.

## Definition of Done

- [ ] AC-1 bis AC-9 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1
- [ ] Vollständige Unit-Suite grün; die zwei benannten UI-Tests grün
- [ ] Build grün (Simulator `iPhone 17 Pro`, iOS 27.2)
- [ ] Produktiv-Diff nur `FlowSpec.swift`, ≤ 120 Zeilen
- [ ] Durchlauf im Simulator: Box Breathing und Tabata Classic starten unverändert
- [ ] Adversary-Prüfung: Verdict VERIFIED

## Changelog

- 2026-12-02: Initial spec created
